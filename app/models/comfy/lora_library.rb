# The box's Lora Manager plugin library, read-only. One cached fetch,
# two views: the scoped listing (the form's add-LoRA options for one
# diffusion model — its folder root) and the name → trained-words map
# the trigger chips join against. Everything is cached and failure is
# non-fatal — the box being down degrades the form to no add affordance
# and no trigger chips, never an error. Layout mirrors chimera's
# ComfyLoraLibrary, proven against this same box's plugin.
module Comfy
  class LoRALibrary
    CACHE_KEY = 'fenix/lora_manager/library/4'
    LAST_GOOD_KEY = 'fenix/lora_manager/library/last-good'
    CACHE_TTL = 15.minutes
    PAGE_GUARD = 50

    # The box's Lora Manager listing scoped to the model's library root —
    # the add-LoRA options for one diffusion model.
    # :reek:NilCheck -- nil is a real state here — a model with no root
    # takes no LoRAs; the check is the domain logic.
    def self.for_model(model, client=Comfy::Clients)
      root = model.lora_folder_root
      return [] if root.nil?

      # Display names are cleaned per model — the training marker is the
      # model definition's fact, not the shared library's.
      scoped = in_folder(library(client) || [], root)
      scoped.map { |item| with_display(item, model) }
    end

    # The folder scope: the folder itself and everything nested under it —
    # the library nests by family subfolder (krea 2/style, krea
    # 2/character), so a scope is a prefix, not equality.
    def self.in_folder(items, folder)
      items.select { |item| item[:folder] == folder || item[:folder].start_with?("#{ folder }/") }
    end

    # The two views the form's LoRAs fold consumes, in one call — the
    # controllers pass this straight into the page as **props.
    def self.form_props(model, client=Comfy::Clients)
      { lora_options: for_model(model, client), lora_words: trained_words_by_name(client) }
    end

    def self.trained_words_by_name(client=Comfy::Clients)
      (library(client) || []).each_with_object({}) do |item, words|
        words[item[:name]] = item[:words] if item[:words].present?
      end
    end

    # Fetched only when the cache is cold; a failed fetch degrades to the
    # last good copy, held under a never-expiring separate key (the TTL'd
    # entry cannot serve as its own fallback — once expired it reads nil).
    def self.library(client)
      fresh = Rails.cache.fetch(CACHE_KEY, expires_in: CACHE_TTL) { new(client).fetch_library }
      if fresh
        Rails.cache.write(LAST_GOOD_KEY, fresh)
        fresh
      else
        Rails.cache.read(LAST_GOOD_KEY)
      end
    end

    # The declared civitai name when it's a real name (not echoing the
    # file name, not carrying the model's training marker), the
    # file-name-derived human name otherwise — the LM echoes raw file
    # names for self-trained files (chimera's cleanup, ported). Display
    # is cleaned per model: the marker rule is the model definition's.
    def self.with_display(item, model)
      item.merge(display: display_for(item, model))
    end
    private_class_method :with_display

    def self.display_for(item, model)
      declared = item[:display]
      file = File.basename(item[:name])
      marker = model.lora_training_marker
      return derive_display(file, marker) if echo_name?(declared, file, marker)

      declared.presence || derive_display(file, marker)
    end
    private_class_method :display_for

    def self.echo_name?(display, file, marker)
      stem = file.sub(/\.[a-z0-9]+\z/i, '')
      [file, stem].include?(display) || (marker && display.match?(/#{ Regexp.escape(marker) }/i))
    end
    private_class_method :echo_name?

    def self.derive_display(file, marker)
      stem = file.sub(/\.[a-z0-9]+\z/i, '')
      stem = stem.sub(/#{ Regexp.escape(marker) }.*$/i, '') if marker
      stem.tr('_-', ' ').split.map(&:capitalize).join(' ')
    end
    private_class_method :derive_display

    def initialize(client)
      @client = client
    end

    # One normalized hash per LoRA: name (folder/file WITH extension —
    # the LoraLoader widget value the box validates against its lora
    # list, verified live 2026-12-13: the box's list carries .safetensors
    # while the Lora Manager listing is bare), display (the declared
    # model_name — cleaned per model in for_model), folder, words
    # (civitai trainedWords), version (civitai
    # release name, nil for self-trained files), favorite (the Lora
    # Manager's star flag), preview_path (the box-relative preview URL,
    # nil without a preview file). Returns nil when the box is
    # unreachable — callers decide the degradation, and the last-good key
    # keeps the old copy.
    def fetch_library
      collect_pages
    rescue Comfy::Clients::Unavailable, Comfy::Clients::Error, JSON::ParserError
      nil
    end

    private

    # Pages through the box's listing — up to PAGE_GUARD calls, stopping
    # on a blank page, a page with no new names (a shape that ignores
    # `page` repeats its list; the seen set stops the walk), or when the
    # reported total is hit.
    # :reek:TooManyStatements — one walk: page, dedupe, stop; splitting it
    # hides the loop contract.
    def collect_pages
      items = []
      seen = {}
      1.upto(PAGE_GUARD) do |page|
        body = @client.lm_loras_page(page)
        fresh = fresh_items(body, seen)
        break if fresh.empty?

        items.concat(fresh)
        break if last_page?(body, items.size)
      end
      items
    end

    # The page's unseen items, recording their names as seen.
    def fresh_items(body, seen)
      page_items(body).reject { |item| seen[item[:name]] }.each { |item| seen[item[:name]] = true }
    end

    def page_items(body)
      items = items_from(body)
      return [] if items.blank?

      items.map { |item| normalize_item(item) }.compact
    end

    # :reek:NilCheck — nil is a real state here — an unreported total means
    # the walk ends on a blank page or a repeat; the check is the domain logic
    def last_page?(body, item_count)
      total = total_of(body)
      return false if total.nil?

      item_count >= total
    end

    def items_from(body)
      return body if body.is_a?(Array)

      body.is_a?(Hash) ? (body['items'] || body['loras']) : []
    end

    def total_of(body)
      return unless body.is_a?(Hash)

      body['total'] || body['total_count']
    end

    def normalize_item(item)
      name = normalize_name(item)
      return if name.blank?

      {
        name: name,
        display: item['model_name'].to_s,
        folder: item['folder'].to_s.sub(%r{/+\z}, ''),
        words: trained_words(item),
        version: version_of(item),
        favorite: item['favorite'].present?,
        preview_path: item['preview_url'].presence,
      }
    end

    def trained_words(item)
      Array(item.dig('civitai', 'trainedWords')).map(&:to_s).compact_blank
    end

    def version_of(item)
      item.dig('civitai', 'name').to_s.presence
    end

    def normalize_name(item)
      folder = item['folder'].to_s.sub(%r{/+\z}, '')
      file = item['file_name'].to_s
      return if file.blank?

      file = "#{ file }.safetensors" unless file.match?(/\.[a-z0-9]+\z/i)
      folder.present? ? "#{ folder }/#{ file }" : file
    end
  end
end
