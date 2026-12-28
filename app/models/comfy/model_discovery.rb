# The box's /object_info lists, read per family: each family's base
# loader input names the files the box offers (checkpoints, diffusion
# models). One cached fetch — TTL plus a never-expiring last-good key,
# the LoRALibrary.library shape — so the box being down degrades to the
# last good copy, never an error.
module Comfy
  class ModelDiscovery
    CACHE_KEY = 'fenix/model_discovery/object_info/1'
    LAST_GOOD_KEY = 'fenix/model_discovery/object_info/last-good'
    CACHE_TTL = 15.minutes

    # Files the box lists for one family's base loader input, in box
    # order. A family whose recipe names no discovery input reads as none.
    def self.files_for(family, client=Comfy::Clients)
      input = family.discovery_inputs
      list = object_info(client)&.dig(input[:class_type].to_s, 'input', 'required', input[:input], 0)
      Array(list).map(&:to_s)
    rescue ArgumentError
      []
    end

    # Scanned files with no non-discarded model row, paired with the
    # family whose loader input listed them — the wizard's register
    # candidates. Retired rows stay tombstones: their file is offered
    # again (a fresh registration takes a new slug).
    def self.unregistered(client=Comfy::Clients, families=Comfy::Family.where(discarded_at: nil))
      registered = Comfy::Model.active.pluck(:loader_file)
      families.flat_map do |family|
        files_for(family, client).reject { |file| registered.include?(file) }
          .map { |file| { family: family, file: file } }
      end
    end

    # The cached /object_info payload: fetched only when the cache is cold;
    # a failed fetch degrades to the last good copy under its own key (the
    # TTL'd entry cannot serve as its own fallback — once expired it reads
    # nil). nil when nothing has ever landed.
    def self.object_info(client=Comfy::Clients)
      fresh = Rails.cache.fetch(CACHE_KEY, expires_in: CACHE_TTL) { new(client).fetch_object_info }
      if fresh
        Rails.cache.write(LAST_GOOD_KEY, fresh)
        fresh
      else
        Rails.cache.read(LAST_GOOD_KEY)
      end
    end

    # A manual scan drops the TTL'd entry so the next read refetches; the
    # last-good copy survives a failed scan.
    def self.refresh!
      Rails.cache.delete(CACHE_KEY)
    end

    def initialize(client)
      @client = client
    end

    def fetch_object_info
      @client.object_info
    rescue Comfy::Clients::Unavailable, Comfy::Clients::Error, JSON::ParserError
      nil
    end
  end
end
