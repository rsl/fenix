# The STI root: identity, lifecycle state, FIFO participation, seed
# pinning. Subclasses own their params shape and graph-leg logic.
module Comfy
  class Run < ApplicationRecord
    has_many :sources, class_name: 'Comfy::Source', dependent: :destroy
    has_many :outputs, class_name: 'Comfy::Output', dependent: :destroy

    validates :status, presence: true
  end
end
