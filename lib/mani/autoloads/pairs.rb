# frozen_string_literal: true

# Mani namespace.
module Mani
  # Encodes and decodes fixed-width [input, output] float pairs.
  module PairCodec
    INPUT_SIZE   = 76
    OUTPUT_SIZE  = 2
    RECORD_BYTES = (INPUT_SIZE + OUTPUT_SIZE) * 8
    HASH_BYTES   = 32

    module_function

    def pack(input, output)
      validate_sizes(input.size, output.size)
      (input + output).map { finite_float(it) }.pack('E*')
    end

    def finite_float(val)
      num = Float(val)
      raise ArgumentError, "non-finite value: #{val}" unless num.finite?

      num.zero? ? 0.0 : num
    end

    def unpack(bytes)
      values = bytes.unpack('E*')
      [values[0, INPUT_SIZE], values[INPUT_SIZE, OUTPUT_SIZE]]
    end

    def digest(packed) = Digest::SHA256.digest(packed)

    def validate_sizes(in_sz, out_sz)
      return if in_sz == INPUT_SIZE && out_sz == OUTPUT_SIZE

      raise ArgumentError,
            "expected [#{INPUT_SIZE}, #{OUTPUT_SIZE}] floats, " \
            "got [#{in_sz}, #{out_sz}]"
    end

    def each_record(path, offset, limit)
      File.open(path, 'rb') do |file|
        file.seek(offset * RECORD_BYTES) if offset.positive?
        read_records(file, limit) { yield it }
      end
    end

    def read_records(file, limit)
      count = 0
      while (!limit || count < limit) && (bytes = file.read(RECORD_BYTES))
        yield unpack(bytes)
        count += 1
      end
    end
  end

  # Appends deduplicated packed records and SHA-256 keys to open file handles.
  class PairWriter
    def initialize(val_io, idx_io, seen)
      @val_io = val_io
      @idx_io = idx_io
      @seen   = seen
    end

    def write_all(pairs)
      added = pairs.count { |input, output| write_pair?(input, output) }
      @val_io.flush
      @idx_io.flush
      added
    end

    private

    def write_pair?(input, output)
      packed = PairCodec.pack(input, output)
      key = PairCodec.digest(packed)
      return false unless @seen.add?(key)

      write_record(packed, key)
      true
    end

    def write_record(packed, key)
      @val_io.write(packed)
      @idx_io.write(key)
    end
  end
  private_constant :PairCodec, :PairWriter

  # Disk-backed fixed-width store for deduplicated [input, output] pairs.
  class Pairs
    VALUES_PATH = File.join(ROOT, 'data', 'PAIRS.dat')
    INDEX_PATH  = File.join(ROOT, 'data', 'PAIRS.idx')

    def self.open(values_path: VALUES_PATH, index_path: INDEX_PATH)
      store = new(values_path:, index_path:)
      return store unless block_given?

      begin
        yield store
      ensure
        store.close
      end
    end

    def initialize(values_path: VALUES_PATH, index_path: INDEX_PATH)
      @values_path = values_path
      @index_path  = index_path
      @read_io     = nil
    end

    def size
      return 0 unless File.file?(@values_path)

      File.size(@values_path) / PairCodec::RECORD_BYTES
    end

    def [](index)
      count = size
      idx = index.negative? ? count + index : index
      raise IndexError, "index #{index} out of bounds (0...#{count})" unless
        idx.between?(0, count - 1)

      PairCodec.unpack(read_io.pread(PairCodec::RECORD_BYTES,
                                     idx * PairCodec::RECORD_BYTES))
    end

    def sample(count = nil, rng: Random)
      total = size
      return nil if total.zero?
      return self[rng.rand(total)] unless count

      sample_many(count, total, rng)
    end

    def each(offset: 0, limit: nil, &)
      return enum_for(:each, offset:, limit:) unless block_given?
      return unless File.file?(@values_path)

      PairCodec.each_record(@values_path, offset, limit, &)
    end

    def append(pairs)
      verify
      seen = load_index
      FileUtils.mkdir_p(File.dirname(@values_path))
      with_locked_writers(seen) { it.write_all(pairs) }
    end

    def verify
      v_bytes = file_size(@values_path)
      i_bytes = file_size(@index_path)
      check_alignment(v_bytes, i_bytes)
      return if (v_bytes / PairCodec::RECORD_BYTES) ==
                (i_bytes / PairCodec::HASH_BYTES)

      raise 'DATAERR: PAIRS values/index record count mismatch'
    end

    def close
      @read_io&.close
      @read_io = nil
    end

    private

    def read_io = @read_io ||= File.open(@values_path, 'rb')

    # :reek:UtilityFunction
    def file_size(path) = File.file?(path) ? File.size(path) : 0

    # :reek:UtilityFunction
    def check_alignment(v_bytes, i_bytes)
      return if (v_bytes % PairCodec::RECORD_BYTES).zero? &&
                (i_bytes % PairCodec::HASH_BYTES).zero?

      raise 'DATAERR: PAIRS store has truncated record'
    end

    def load_index
      seen = Set.new
      return seen unless File.file?(@index_path)

      File.open(@index_path, 'rb') do |file|
        while (key = file.read(PairCodec::HASH_BYTES))
          seen << key
        end
      end
      seen
    end

    def sample_many(count, total, rng)
      Array.new(count) { self[rng.rand(total)] }
    end

    def with_locked_writers(seen, &)
      File.open(@index_path, 'ab') do |idx_io|
        idx_io.flock(File::LOCK_EX)
        open_values_writer(idx_io, seen, &)
      end
    end

    def open_values_writer(idx_io, seen)
      File.open(@values_path, 'ab') do |val_io|
        yield PairWriter.new(val_io, idx_io, seen)
      end
    end
  end
end
