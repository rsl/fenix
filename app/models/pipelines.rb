# The Pipeline namespace carries its table name prefix, so namespaced
# models infer their tables (Pipelines::Breaker → pipeline_breakers),
# same convention as the Comfy namespace.
module Pipelines
  def self.table_name_prefix
    'pipeline_'
  end
end
