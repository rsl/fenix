# A t2i run: owns the idea (base prompt), expansion toggles, and its
# params shape. Lifecycle and shared columns live on Comfy::Run.
module Comfy
  class Run
    class T2I < ::Comfy::Run
      serialize :params, coder: Comfy::Run::T2I::ParametersCoder

      validates :base_prompt, presence: true, on: :submit
    end
  end
end
