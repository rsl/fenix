# The text knob: free-form input with an optional row count.
module Comfy
  class FormSpec
    class Knob
      class Text < Knob
        attr_reader :rows

        def self.kind = :text

        def initialize(key:, rows: nil, optional: false, half: false)
          super(key: key, optional: optional, half: half)
          @rows = rows
          fail_with 'rows must be a positive integer' if rows && (!rows.is_a?(Integer) || rows < 1)
          freeze
        end
      end
    end
  end
end
