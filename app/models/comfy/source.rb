# An input reference on a run: a GlobalID pointing at the source record,
# resolved at resolution time — never parsed for labels. T2I has none;
# the table is shared below the mode split.
module Comfy
  class Source < ApplicationRecord
    belongs_to :run, class_name: 'Comfy::Run'

    validates :ref_gid, presence: true
    validates :variant, presence: true

    # Refs resolve by the locator, opaque. A discarded target still
    # resolves — callers ask discarded? rather than getting nil.
    def resolved_ref
      GlobalID::Locator.locate(ref_gid)
    end
  end
end
