# The rail's stream: every message is one fact — a run changed — and the
# client answers by reloading the rail frame, so the server render from
# the record is always the truth.
class RunRailChannel < ApplicationCable::Channel
  def subscribed
    stream_from Fenix::Signals::RAIL_STREAM
  end
end
