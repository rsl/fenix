# frozen_string_literal: true

module Components
  module Pages
    # Run duration labels, shared by every surface that reads a run —
    # the rail's rows and the facts' timing entries. m:ss to the hour,
    # h:mm:ss beyond; an em dash when the leg never opened (nil).
    module RunDuration
      module_function

      def label(run)
        seconds_label(run.duration)
      end

      def expansion_label(run)
        seconds_label(run.expansion_duration)
      end

      def render_label(run)
        seconds_label(run.render_duration)
      end

      def seconds_label(seconds)
        return '—' unless seconds

        hours, rest = seconds.round.divmod(3600)
        minutes, remaining = rest.divmod(60)
        if hours.positive?
          format('%d:%02d:%02d', hours, minutes, remaining)
        else
          format('%d:%02d', minutes, remaining)
        end
      end
    end
  end
end
