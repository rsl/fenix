# A circuit breaker on an endpoint — LLM endpoints and the box are rows,
# not code paths. Three consecutive failures trip it; resume is manual.
module Pipelines
  class Breaker < ApplicationRecord
    validates :endpoint, presence: true, uniqueness: true
    validates :consecutive_failures, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

    def tripped?
      tripped_at.present?
    end
  end
end
