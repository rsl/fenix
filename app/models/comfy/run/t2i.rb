# A t2i run: owns the idea (base prompt), expansion toggles, and its
# params shape. Lifecycle and shared columns live on Comfy::Run.
module Comfy
  class Run
    class T2I < ::Comfy::Run
      serialize :params, coder: Comfy::Run::T2I::ParametersCoder

      validates :base_prompt, presence: true, on: :submit

      # The entry point: an idea becomes a queued run. A blank idea
      # bounces; the seed is generated at submit and stored on the
      # record — the record always knows what it used — unless the
      # caller pins one.
      def self.submit!(idea:, seed: nil, params: ParametersCoder.default, expander_class: nil, expander_depth: nil)
        seed ||= generate_seed
        new(
          base_prompt: idea,
          params: params,
          seed: seed,
          expander_class: expander_class,
          expander_depth: expander_depth,
        ).tap { |run| run.save!(context: :submit) }
      end

      def self.generate_seed
        SecureRandom.random_number(2**64).to_s
      end
    end
  end
end
