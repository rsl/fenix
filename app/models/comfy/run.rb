# The STI root: identity, lifecycle state, FIFO participation, seed
# pinning. Subclasses own their params shape and graph-leg logic.
module Comfy
  class Run < ApplicationRecord
    include Runs::Lifecycle
    include Runs::Deletion

    # Destroyed only through purge (Deletion); a discard tombstones the
    # run and leaves children untouched.
    has_many :sources, class_name: 'Comfy::Source', dependent: :destroy
    has_many :outputs, class_name: 'Comfy::Output', dependent: :destroy

    validates :status, presence: true

    # The first output that actually carries its image — a listener killed
    # between create and attach strands a row with no blob (the run-38
    # corruption class), and it must not shadow a later good output.
    def final_output
      outputs.order(:id).detect { |candidate| candidate.image.attached? }
    end

    # The work durations — queue time never counts. `duration` spans the
    # whole claimed leg; the split: the LLM owns claim → rendering begins,
    # the box owns rendering → terminal. A run with no expander has both
    # stamps at the same instant — an empty LLM leg. Failed before the
    # box ever took the prompt: the whole claimed leg is LLM time and the
    # render leg reads nil.
    def duration
      return unless started_at

      finish = working? ? Time.current : finished_at
      finish - started_at if finish
    end

    def expansion_duration
      return unless started_at

      if rendering_started_at
        rendering_started_at - started_at
      elsif status == 'expanding'
        Time.current - started_at
      elsif failed?
        finished_at - started_at if finished_at
      end
    end

    def render_duration
      return unless rendering_started_at

      finish = status == 'rendering' ? Time.current : finished_at
      finish - rendering_started_at if finish
    end
  end
end
