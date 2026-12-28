module Comfy
  module Gates
    # The claim did not earn the box — another run holds it, an older
    # run is still queued, or the advisory lock is busy.
    class Held < StandardError
    end
  end
end
