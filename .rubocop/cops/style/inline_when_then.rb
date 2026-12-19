# frozen_string_literal: true

module RuboCop
  module Cop
    module Style
      # Bans the inline `when condition then body` form: the condition and
      # body belong on separate lines. Stock Style/WhenThen pushes the
      # opposite (adding `then` to a semicolon form) and is disabled in the
      # project config.
      #
      # @example
      #   # bad
      #   case kind
      #   when :text then render_text
      #   end
      #
      #   # good
      #   case kind
      #   when :text
      #     render_text
      #   end
      class InlineWhenThen < Base
        MSG = 'Write `when` bodies on the next line instead of after `then`.'

        def on_when(node)
          return unless node.then?

          add_offense(node.loc.begin)
        end
      end
    end
  end
end
