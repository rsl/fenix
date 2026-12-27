# frozen_string_literal: true

module T2I
  # The LoRA library's read surfaces: the picker's panel fragment and the
  # preview proxy. All box access stays server-side — the browser names a
  # LoRA, never a box path. The picker is scoped to the model's library
  # root (the same scope as the form's options); a folder param narrows
  # the wall to one subfolder.
  class LorasController < ApplicationController
    HOT_FOLDERS = ['krea 2/character', 'krea 2/style'].freeze

    def picker
      render Components::Kit::LoraPickerPanel.new(**panel_props)
    end

    # A tile's preview image, proxied from the box. The preview path comes
    # only from the cached library — the browser names a LoRA, never a
    # filesystem path. Previews are static; the browser may hold them.
    def preview
      item = library_items.detect { |candidate| candidate[:name] == params[:name].to_s }
      return head :not_found if item.blank? || item[:preview_path].blank?

      send_preview(item[:preview_path])
    rescue Comfy::Client::Unavailable, Comfy::Client::Error
      head :not_found
    end

    private

    def send_preview(preview_path)
      expires_in 1.day, public: true
      send_data Comfy::Client.fetch_preview(preview_path),
        type: content_type_for(preview_path), disposition: 'inline'
    end

    # The picker's model — the request names it (the picker fragment
    # carries the form's current model); an absent or unknown name falls
    # back to the default model.
    def model
      Comfy::DiffusionModel.resolve_or_default(params[:model])
    end

    def library_items
      Comfy::LoraLibrary.for_model(model)
    end

    def panel_props
      items = library_items
      folders = folder_tree(items)
      requested = requested_folder
      active = folders.any? { |folder| folder[:name] == requested } ? requested : nil
      {
        folders: folders,
        items: visible_items(items, active).map { |item| tile_entry(item) },
        active_folder: active,
        total: items.size,
        available: Comfy::LoraLibrary.library(Comfy::Client).present?,
      }
    end

    # The remembered folder — the picker's folder cookie, written by the
    # kit--lora-picker controller on every folder pick (the same cookie
    # idiom as kit_folds). An explicit folder param wins; a stale or
    # malformed remembered folder falls back to all loras.
    def requested_folder
      return params[:folder] if params[:folder].present?

      raw = cookies[:kit_lora_folder].to_s
      raw.present? ? URI.decode_www_form_component(raw) : nil
    rescue ArgumentError
      nil
    end

    def visible_items(items, folder)
      return items if folder.blank?

      Comfy::LoraLibrary.in_folder(items, folder)
    end

    def folder_tree(items)
      root = model.lora_folder_root
      items.map { |item| item[:folder] }.compact_blank.tally.sort.map do |name, count|
        { name: name, label: folder_label(name, root), count: count, hot: HOT_FOLDERS.include?(name) }
      end
    end

    def folder_label(name, root)
      name == root ? name : name.delete_prefix("#{ root }/")
    end

    def tile_entry(item)
      {
        name: item[:name],
        display: item[:display],
        preview_url: (t2i_loras_preview_path(name: item[:name]) if item[:preview_path].present?),
        words: item[:words].present?,
        version: item[:version],
      }
    end

    # :reek:ControlParameter -- the argument picks the variant — the caller owns the decision
    def content_type_for(path)
      case path
      when /\.jpe?g\z/i
        'image/jpeg'
      when /\.png\z/i
        'image/png'
      when /\.gif\z/i
        'image/gif'
      else
        'image/webp'
      end
    end
  end
end
