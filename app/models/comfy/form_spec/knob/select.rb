# The select knob: one choice from a closed option list, with a default.
module Comfy
  class FormSpec
    class Knob
      class Select < Knob
        attr_reader :options, :default

        def self.kind = :select

        def initialize(key:, options:, default:, optional: false, half: false)
          super(key: key, optional: optional, half: half)
          @options = options
          @default = default
          fail_with 'options must be a non-empty array' if options.blank?
          fail_with 'default must be one of the options' if options.exclude?(default)
          freeze
        end
      end
    end
  end
end
