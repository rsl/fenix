class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # The visitor's fold preferences, from the cookie the fold controller
  # writes — so the form renders in their collapsed state and reloads
  # don't flash the server default before JS corrects it. Shared by every
  # controller that renders the form, including failure re-renders.
  def fold_states
    @fold_states ||= parse_fold_cookie(cookies[:kit_folds])
  end

  # The most recent run's seed, for the form's "reuse last" affordance —
  # a read-only lookup, not submit wiring. Shared by every controller
  # that renders the form.
  def last_seed
    @last_seed ||= Comfy::Run.order(id: :desc).pick(:seed)
  end

  # The rail's runs, newest first — eager-loading each run's outputs so
  # the thumbnail mapping stays one query per table. Failed runs stay out
  # of the history (rsl, 2026-12-13): the rail browses images, and a
  # failure's dashed tile was noise; the record keeps them for the
  # diagnostics the run view shows. Shared by every surface that shows
  # the rail.
  # :reek:UtilityFunction -- a shared lookup, deliberately on the base
  # controller so every surface reaches it as plain `rail_runs`.
  def rail_runs
    Comfy::Run.where(discarded_at: nil).where.not(status: 'failed').order(id: :desc).limit(10).includes(:outputs)
  end

  private

  # Tolerates raw and percent-encoded cookie values — the JS writer
  # encodes; cookie decoding differs across the stack. Values normalize to
  # booleans here: the cookie's open/closed vocabulary stays wire-format,
  # and the kit's fold contract deals in booleans only. Anything malformed
  # or non-map reads as no overrides.
  def parse_fold_cookie(raw)
    parsed = JSON.parse(URI.decode_www_form_component(raw.to_s))
    parsed.is_a?(Hash) ? parsed.transform_values { it == 'open' } : {}
  rescue JSON::ParserError, ArgumentError
    {}
  end
end
