# The storage mirror: run outputs land at
# storage/outputs/<started-date>/<subfolder>/<filename> — a layout shared
# with the prior app, so one importer reads both sides with one parser.
# Bytes are copied here alongside the Active Storage attachment; the
# attachment is the app's truth, the mirror is the importer's.
module Comfy
  class Mirror
    ROOT = Rails.root.join('storage/outputs')

    # The box's save node dates its own subfolder (path: '%date'), so a
    # date-shaped subfolder IS the date shard — deferring to it keeps
    # the mirror at outputs/<date>/<filename>, the prior app's shape.
    # Any other subfolder rides under the run's started date.
    def self.store(run, image, bytes)
      path = ROOT.join(date_shard(run, image), image['filename'])
      FileUtils.mkdir_p(path.dirname)
      File.binwrite(path, bytes)
      path
    end

    def self.date_shard(run, image)
      subfolder = image['subfolder'].to_s
      return subfolder if subfolder.match?(/\A\d{4}-\d{2}-\d{2}\z/)

      (run.started_at || run.created_at).to_date.iso8601
    end
    private_class_method :date_shard
  end
end
