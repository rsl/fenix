# The seeded families and model rows live in a data migration, and the
# test database is built from schema.rb — so the rows are loaded once
# here, before any spec file resolves the default model.
require Rails.root.join('db/migrate/20261227000300_seed_diffusion_families')

module DiffusionSeed
  def self.load!
    SeedDiffusionFamilies.new.up if Comfy::Family.count.zero?
  end
end
