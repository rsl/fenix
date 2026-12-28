module Pipelines
  module Breakers
    # A tripped endpoint breaker stopped dispatch — the job parks the
    # run into real pending (paused) state until a manual resume.
    class Tripped < StandardError
    end
  end
end
