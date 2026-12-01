# frozen_string_literal: true

module Mani
  # Loads trained Neuronet feed-forward networks from `data/FFN/`.
  module Network
    DIR      = File.join(ROOT, 'data', 'FFN')
    FILENAME = /\A(\d+)-([0-9a-f]{16})\.ffn(?:\.gz)?\z/

    module_function

    def paths
      return [] unless Dir.exist?(DIR)

      Dir.children(DIR).grep(FILENAME)
         .sort_by { it[/\A\d+/].to_i }
         .map { File.join(DIR, it) }
    end

    def path_for(number)
      paths.find { File.basename(it)[/\A\d+/].to_i == number }
    end

    def load_all(limit: nil)
      load_numbered(limit:).map(&:last)
    end

    def load_numbered(limit: nil)
      files = paths
      raise "NOINPUT: No .ffn files in #{DIR}" if files.empty?

      files = files.first(limit) if limit
      files.map { [File.basename(it)[/\A\d+/].to_i, load(it)] }
    end

    def open_reader(path, &)
      if path.end_with?('.gz')
        Zlib::GzipReader.open(path, &)
      else
        File.open(path, 'r', &)
      end
    end

    def write_gz(src, dest)
      return FileUtils.cp(src, dest) if src.end_with?('.gz')

      Zlib::GzipWriter.open(dest) { IO.copy_stream(src, it) }
    end

    def digest(path)
      sha = Digest::SHA256.new
      open_reader(path) do |io|
        while (chunk = io.read(65_536))
          sha << chunk
        end
      end
      sha.hexdigest[0, 16]
    end

    def verify(path)
      name  = File.basename(path)
      match = FILENAME.match(name)
      return true if !match || digest(path) == match[2]

      raise "DATAERR: Checksum mismatch for #{name}"
    end

    def load(path)
      verify(path)
      open_reader(path) { import_network(it) }
    end

    def import_network(reader)
      ffn = Neuronet::MLP.new(*read_sizes(reader),
                              middle_neuron: Neuronet::NoisyMiddleNeuron)
      reader.rewind
      ffn.import(reader)
      ffn
    end

    def read_sizes(reader)
      line = reader.find { !it.start_with?('#') }
      _, *sizes = line.to_s.strip.split.map(&:to_i)
      return sizes if !sizes.empty? && sizes.all?(&:positive?)

      raise 'DATAERR: Invalid network layer sizes header'
    end
  end
end
