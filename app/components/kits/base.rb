# frozen_string_literal: true

module Components
  module Kits
    class Base < Components::Base
      include Phlex::Rails::Helpers::FormAuthenticityToken

      # The kit's shared seam: helpers and behavior shared by kit components land here.

      private

      # A live form carries its CSRF token — the raw form tag gets no token
      # for free, unlike form_with. Standalone renders (the specs) have no
      # view context and no session, so the guard reads as no token there;
      # every real render has both.
      # :reek:NilCheck
      def render_csrf_token
        return if view_context.nil?

        input(type: 'hidden', name: 'authenticity_token', value: form_authenticity_token, autocomplete: 'off')
      end

      # Numbers render bare: 1.0 is "1", 1.73 stays "1.73".
      def trim_number(value)
        number = Float(value)
        (number % 1).zero? ? number.to_i.to_s : number.to_s
      rescue ArgumentError, TypeError
        value.to_s
      end
    end
  end
end
