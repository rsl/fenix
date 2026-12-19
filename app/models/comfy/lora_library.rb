# The box's Lora Manager plugin library, read-only. One cached fetch,
# two views: the scoped listing (the form's add-LoRA options for one
# diffusion model — its folder root) and the name → trained-words map
# the trigger chips join against. Everything is cached and failure is
# non-fatal — the box being down degrades the form to no add affordance
# and no trigger chips, never an error. Layout mirrors chimera's
# ComfyLoraLibrary, proven against this same box's plugin.
module Comfy
  class LoraLibrary
    CACHE_KEY = 'fenix/lora_manager/library/2'
    LAST_GOOD_KEY = 'fenix/lora_manager/library/last-good'
    CACHE_TTL = 15.minutes
    PAGE_GUARD = 50

    # The box's Lora Manager listing scoped to the model's library root —
    # the add-LoRA options for one diffusion model.
    # :reek:NilCheck -- nil is a real state here — a model with no root
    # takes no LoRAs; the check is the domain logic.
    def self.for_model(model, client=Comfy::Client)
      root = model.lora_folder_root
      return [] if root.nil?

      # The library nests by family subfolder (krea 2/style, krea
      # 2/character) — the model's scope is the root prefix, not equality.
      (library(client) || []).select do |item|
        item[:folder] == root || item[:folder].start_with?("#{ root }/")
      end
    end

    # The two views the form's LoRAs fold consumes, in one call — the
    # controllers pass this straight into the page as **props.
    def self.form_props(model, client=Comfy::Client)
      { lora_options: for_model(model, client), lora_words: trained_words_by_name(client) }
    end

    def self.trained_words_by_name(client=Comfy::Client)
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

    def initialize(client)
      @client = client
    end

    # One normalized hash per LoRA: name (folder/file WITH extension —
    # the LoraLoader widget value the box validates against its lora
    # list, verified live 2026-12-13: the box's list carries .safetensors
    # while the Lora Manager listing is bare), display (the human name),
    # folder, words (civitai trainedWords). Returns nil when the box is
    # unreachable — callers decide the degradation, and the last-good key
    # keeps the old copy.
    def fetch_library
      collect_pages
    rescue Comfy::Client::Unavailable, Comfy::Client::Error, JSON::ParserError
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
        words: Array(item.dig('civitai', 'trainedWords')).map(&:to_s).compact_blank,
      }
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
