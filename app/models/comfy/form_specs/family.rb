# The family row's wizard form spec: the name — the minimal edit surface.
# Recipe and voice declarations stay seed data until a real onboarding
# needs a structured editor.
module Comfy
  module FormSpecs
    module Family
      def self.build
        FormSpec.define do
          group :identity, label: 'Family', open: true do
            text :name
          end
        end
      end
    end
  end
end
