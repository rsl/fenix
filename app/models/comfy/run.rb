# The STI root: identity, lifecycle state, FIFO participation, seed
# pinning. Subclasses own their params shape and graph-leg logic.
module Comfy
  class Run < ApplicationRecord
    include Lifecycle
    include Deletion

    # Destroyed only through purge (Deletion); a discard tombstones the
    # run and leaves children untouched.
    has_many :sources, class_name: 'Comfy::Source', dependent: :destroy
    has_many :outputs, class_name: 'Comfy::Output', dependent: :destroy

    validates :status, presence: true
  end
end
