# The Pipeline namespace carries its table name prefix, so namespaced
# models infer their tables (Pipeline::Breaker → pipeline_breakers),
# same convention as the Comfy namespace.
module Pipeline
  def self.table_name_prefix
    'pipeline_'
  end
end
