# frozen_string_literal: true

module Views
  class Hello < Views::Base
    def view_template
      doctype
      html do
        head do
          title { 'fenix' }
        end
        body do
          h1 { 'Fenix is up' }
        end
      end
    end
  end
end
