# Stage-boundary signals: workers publish facts, never markup — the
# channel layer reloads surfaces from the record, which is the truth.
# Two streams: one per run (the run's own surfaces) and the rail stream
# (the workspace's run rail — any stage change of any run is one fact).
module Fenix
  module Signals
    RAIL_STREAM = 'runs:rail'

    class << self
      def broadcast_stage(run)
        broadcast_stream(stream_for(run), stage: run.status)
        broadcast_stream(RAIL_STREAM, changed: run.id)
      end

      # A run entering the world — the rail learns a new row exists.
      # Not a stage transition, so it rides its own entry point.
      def broadcast_rail(run)
        broadcast_stream(RAIL_STREAM, changed: run.id)
      end

      # A preview frame for the in-flight run — ephemeral pixels, never
      # record state, so the broadcast carries the image itself and the
      # slot paints it as decoration. The record still rules on reload.
      def broadcast_preview(run, data_url)
        broadcast_stream(stream_for(run), run_id: run.id, preview: data_url)
      end

      private

      def broadcast_stream(stream, payload)
        ActionCable.server.broadcast(stream, payload)
      end

      def stream_for(run)
        "runs:#{ run.id }"
      end
    end
  end
end
