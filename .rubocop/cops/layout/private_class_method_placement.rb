# frozen_string_literal: true

module RuboCop
  module Cop
    module Layout
      # A private class method declaration belongs directly after the method
      # it hides, one name per call.
      #
      # @example
      #   # bad
      #   def self.alpha
      #   end
      #
      #   def self.beta
      #   end
      #
      #   private_class_method :alpha, :beta
      #
      #   # good
      #   def self.alpha
      #   end
      #   private_class_method :alpha
      #
      #   def self.beta
      #   end
      #   private_class_method :beta
      class PrivateClassMethodPlacement < Base
        MSG = 'Declare `private_class_method` for one method directly after its own `def self.<name>`.'
        RESTRICT_ON_SEND = %i[private_class_method].freeze

        def on_send(node)
          return if placed_for_own_method?(node)

          add_offense(node)
        end

        private

        def placed_for_own_method?(node)
          name = single_symbol_argument(node)
          return false unless name

          previous = node.left_sibling
          previous&.defs_type? && previous.method_name == name
        end

        def single_symbol_argument(node)
          arguments = node.arguments
          return unless arguments.size == 1 && arguments.first.sym_type?

          arguments.first.value
        end
      end
    end
  end
end
