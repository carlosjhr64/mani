# frozen_string_literal: true

# Mani namespace.
module Mani
  # Runs a block concurrently over items using a bounded pool of threads.
  class ThreadPool
    def self.default_workers = [1, (Etc.nprocessors * 0.75).round].max

    def initialize(workers: ThreadPool.default_workers)
      @workers = [1, workers].max
      @mutex = Mutex.new
    end

    def self.build_queue(items)
      Thread::Queue.new.tap do |queue|
        items.each { queue << it }
        queue.close
      end
    end

    # :reek:NilCheck
    def self.drain_queue(queue)
      until (item = queue.pop).nil?
        yield item
      end
    end

    def reject(items, &)
      queue = ThreadPool.build_queue(items)
      [].tap { |failed| spawn_workers(queue, failed, &) }
    end

    def stream(worker)
      queue = Thread::Queue.new
      threads = start_workers(queue, worker)
      yield queue
    ensure
      queue.close
      threads&.each(&:join)
    end

    private

    def start_workers(queue, worker)
      Array.new(@workers) do
        Thread.new { ThreadPool.drain_queue(queue) { worker.call(it) } }
      end
    end

    def spawn_workers(queue, failed, &)
      Array.new(@workers) do
        Thread.new { drain(queue, failed, &) }
      end.each(&:join)
    end

    def drain(queue, failed)
      ThreadPool.drain_queue(queue) do |item|
        @mutex.synchronize { failed << item } unless yield(item)
      end
    end
  end
end
