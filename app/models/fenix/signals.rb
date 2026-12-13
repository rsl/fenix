# Stage-boundary signals: workers publish facts, never markup — the
# channel layer reloads surfaces from the record, which is the truth.
# One stream per run; the message carries only the stage name.
module Fenix
  module Signals
    class << self
      def broadcast_stage(run)
        broadcast_stream(run, stage: run.status)
      end

      private

      def broadcast_stream(run, payload)
        ActionCable.server.broadcast(stream_for(run), payload)
      end

      def stream_for(run)
        "runs:#{ run.id }"
      end
    end
  end
end
