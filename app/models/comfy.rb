# The Comfy namespace carries its table name prefix, so namespaced
# models infer their tables (Comfy::Run → comfy_runs) instead of each
# model setting table_name by hand. A Comfy model on a non-prefixed
# table (Comfy::Breaker → pipeline_breakers) overrides explicitly.
module Comfy
  def self.table_name_prefix
    'comfy_'
  end
end
