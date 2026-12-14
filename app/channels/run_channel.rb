# One run's stream: stage facts and preview frames for a single run —
# the surfaces pinned to that run (the active slot) subscribe here. The
# channel streams whatever the relay and the lifecycle publish on
# runs:<id>; the client decides what each payload means.
class RunChannel < ApplicationCable::Channel
  def subscribed
    stream_from "runs:#{ params[:run_id] }"
  end
end
