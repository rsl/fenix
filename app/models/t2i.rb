# The T2I namespace carries its table name prefix, so namespaced models
# infer their tables (T2I::Draft → t2i_drafts).
module T2I
  def self.table_name_prefix
    't2i_'
  end
end
