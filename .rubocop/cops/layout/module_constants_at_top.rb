# frozen_string_literal: true

module RuboCop
  module Cop
    module Layout
      # Constants at the top of a module body: a constant assignment after a
      # method definition is misplaced. Layout/ClassStructure covers classes
      # only (it has no on_module hook); this is the module counterpart.
      #
      # @example
      #   # bad
      #   module Relay
      #     def self.connect
      #     end
      #
      #     GAP = 0.5
      #   end
      #
      #   # good
      #   module Relay
      #     GAP = 0.5
      #
      #     def self.connect
      #     end
      #   end
      class ModuleConstantsAtTop < Base
        MSG = 'Declare constants at the top of the module, before its methods.'

        def on_module(node)
          statements = module_statements(node)
          first_method = statements.index { |statement| method_definition?(statement) }
          return unless first_method

          statements[first_method..].each do |statement|
            add_offense(statement.loc.name) if statement.casgn_type?
          end
        end

        private

        def module_statements(node)
          body = node.body
          return [] unless body
          return body.children if body.begin_type?

          [body]
        end

        def method_definition?(node)
          node.def_type? || node.defs_type?
        end
      end
    end
  end
end
