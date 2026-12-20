# frozen_string_literal: true

module Components
  module Pages
    # The run rail's entries, built once for every surface that shows the
    # rail: the record mapped to plain data — status to kit tone, the
    # run's full prompt text (the caption clamps it, the copy chip hands
    # it whole), the final output to a small variant URL — so the kit
    # renders structure only. The face is the row's anatomy selector
    # (chimera's per-status tiles): done keeps its thumbnail, the other
    # faces render their own quiet cell.
    module RunRailEntries
      # The tile renders the square at ~9rem; 2x that keeps the variant
      # crisp on retina displays.
      THUMB_SIZE = [288, 288].freeze

      # The lifecycle states that read as "in flight" — the hold face.
      RUNNING_STATUSES = %w[expanding rendering].freeze
      # The states that read as "waiting" — the dashed-quiet face. Pending
      # (pre-dispatch, e.g. an open breaker) waits like queued does.
      QUEUED_STATUSES = %w[pending queued].freeze
      # Not yet final — the states the active slot pins.
      LIVE_STATUSES = (RUNNING_STATUSES + QUEUED_STATUSES).freeze

      # The slot's pin preference (rsl, 2026-12-13): the most in-flight
      # run wins the big slot — a rendering run over an expanding one over
      # a queued one over a paused one, since only the working statuses
      # produce pixels worth showing. Ties break oldest-first, which for
      # queued runs is the gate's own FIFO order.
      PIN_PRIORITY = %w[pending queued expanding rendering].freeze

      module_function

      # The pin as SQL, ranked descending — the CASE arms are the spec's
      # own literal statuses, never user input, and rendering's high arm
      # must sort first the way the Ruby min_by's negated index did. The
      # slot picker runs this over every live run, so the window a
      # surface passes never shapes the pick.
      def pin_order
        arms = PIN_PRIORITY.map.with_index { |status, index| "WHEN '#{ status }' THEN #{ index }" }
        "CASE status #{ arms.join(' ') } ELSE #{ PIN_PRIORITY.length } END DESC"
      end

      def for(runs)
        runs.map do |run|
          {
            id: run.id,
            face: face_for(run),
            prompt: run.expanded_prompt.presence || run.base_prompt,
            status: run.status,
            tone: RunStatusTone.tone_for(run),
            href: "/t2i/runs/#{ run.id }",
            duration: RunDuration.label(run),
            thumb: thumb_url(run),
            lightbox_url: "/t2i/runs/#{ run.id }.lightbox",
          }
        end
      end

      # Done is done — a done run without a delivered image renders the
      # done face with its empty thumb slot, badge telling the truth.
      def face_for(run)
        return :done if run.status == 'done'
        return :running if RUNNING_STATUSES.include?(run.status)
        return :queued if QUEUED_STATUSES.include?(run.status)

        :failed
      end

      # The first final output that actually carries its image, downsized
      # by Active Storage — nil until the box has delivered something, so
      # queued and failed rows carry no image. The attachment check walks
      # past empty output rows: a listener killed between create and
      # attach strands a row with no blob (the run-38 corruption class),
      # and it must not shadow a later good output.
      def thumb_url(run)
        output = run.outputs.order(:id).detect { |candidate| candidate.image.attached? }
        return unless output

        variant = output.image.variant(resize_to_limit: THUMB_SIZE)
        Rails.application.routes.url_helpers.rails_representation_url(variant, only_path: true)
      end
    end
  end
end
