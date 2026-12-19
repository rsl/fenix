module ApplicationCable
  # Single-visitor app — no identification to gate on yet; every
  # connection is welcome. Authentication arrives with a real need.
  class Connection < ActionCable::Connection::Base
  end
end
