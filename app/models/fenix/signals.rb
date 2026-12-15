# Stage-boundary signals: workers publish facts, never markup — the
# channel layer reloads surfaces from the record, which is the truth.
# Two streams: one per run (the run's own surfaces) and the rail stream
# (the workspace's run rail — any stage change of any run is one fact).
module Fenix
  module Signals
    RAIL_STREAM = 'runs:rail'

    def self.broadcast_stage(run)
      broadcast_stream(stream_for(run), stage: run.status)
      broadcast_stream(RAIL_STREAM, changed: run.id)
    end

    # A run entering the world — the rail learns a new row exists.
    # Not a stage transition, so it rides its own entry point.
    def self.broadcast_rail(run)
      broadcast_stream(RAIL_STREAM, changed: run.id)
    end

    # A preview frame for the in-flight run — ephemeral pixels, never
    # record state, so the broadcast carries the image itself and the
    # slot paints it as decoration. The record still rules on reload.
    def self.broadcast_preview(run, data_url)
      broadcast_stream(stream_for(run), run_id: run.id, preview: data_url)
    end

    def self.broadcast_stream(stream, payload)
      ActionCable.server.broadcast(stream, payload)
    end
    private_class_method :broadcast_stream

    def self.stream_for(run)
      "runs:#{ run.id }"
    end
    private_class_method :stream_for
  end
end
