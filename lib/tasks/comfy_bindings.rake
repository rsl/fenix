# Manual cadence, never in bin/ci: diffs the bindings against the box and
# writes tmp/bindings-drift.md. The box's ComfyUI version heads the report
# so cassette staleness and drift are visible in the same place.
require 'net/http'
require 'json'

namespace :comfy do
  namespace :bindings do
    desc 'Diff Comfy::Node bindings against the box /object_info into tmp/bindings-drift.md'
    task drift: :environment do
      base = ENV.fetch('FENIX_COMFY_BASE_URL')
      object_info = JSON.parse(Net::HTTP.get(URI.join(base, 'object_info')))
      version = JSON.parse(Net::HTTP.get(URI.join(base, 'system_stats'))).dig('system', 'comfyui_version')

      Rails.application.eager_load!
      findings = Comfy::Bindings::Drift.call(Comfy::Node.descendants, object_info)
      report = "# Bindings drift — ComfyUI #{ version }\n\n#{ Comfy::Bindings::Drift.report(findings) }"

      File.write(Rails.root.join('tmp/bindings-drift.md'), report)
      puts "Wrote tmp/bindings-drift.md — #{ findings.size } finding(s), ComfyUI #{ version }"
    end
  end
end
