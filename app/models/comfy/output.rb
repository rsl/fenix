# A rendered output on a run: variant (negative/final), the graph node
# that produced it, and the attached bytes (Active Storage). The storage
# mirror lives alongside, not inside, this table.
module Comfy
  class Output < ApplicationRecord
    belongs_to :run, class_name: 'Comfy::Run'
    has_one_attached :image

    validates :variant, presence: true
    validates :node_id, presence: true
  end
end
