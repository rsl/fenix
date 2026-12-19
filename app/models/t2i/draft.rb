# One visitor's t2i form draft: the posted form hash in form_values,
# keyed by the random token the cookie session carries. Server-side
# because the cookie session is capped at 4KB — a long idea overflowed it.
module T2I
  class Draft < ApplicationRecord
    validates :token, presence: true
  end
end
