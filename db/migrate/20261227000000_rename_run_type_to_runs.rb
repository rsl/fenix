class RenameRunTypeToRuns < ActiveRecord::Migration[8.1]
  def up
    execute "UPDATE comfy_runs SET type = 'Comfy::Runs::T2I' WHERE type = 'Comfy::Run::T2I'"
  end

  def down
    execute "UPDATE comfy_runs SET type = 'Comfy::Run::T2I' WHERE type = 'Comfy::Runs::T2I'"
  end
end
