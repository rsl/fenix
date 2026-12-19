---
status: active
summary: The binding styleguide for fenix's page layer — the kit inventory with props and kinds, and the laws every page composes under.
---

# Kit binding styleguide

The law before the inventory: **every surface renders kit components and nothing else.** Pages (`Components::Pages::*` under `app/components/pages/`) compose `Components::Kit::*` (the kit — `app/components/kit/`) and never hand-write structural markup, never reach for helpers that return HTML, never inline styles. If the kit can't express something, that is a kit-extension event — the need is proposed into this document before a component exists, never special-cased around. Any PR that touches a page and needed a new kit piece updates this doc in the same PR.

Naming note: the build plan says `Kit::`; the constants spell `Components::Kit::` because the kit lives under phlex-rails' standard `app/components/` root. The concept and the law are unchanged — "the kit" always means `Components::Kit::*`.

## Laws

- **Closed contracts.** Explicit keyword props only — no `**args`, no raw HTML slots, no `render` of anything outside the kit. Unknown prop or unknown kind raises `ArgumentError` at render time.
- **Zero Tailwind utilities anywhere**, kit internals included. All styling is component classes named for their kit component (`.kit-knob`, `.kit-fold`…) defined once in `app/assets/stylesheets/kit.css` under `@layer components`. Design tokens are CSS custom properties in `:root`. Phlex markup carries class names only.
- **Stimulus toggles, never styles.** Controllers toggle component classes or `hidden`, set `aria-*`, and otherwise never invent styles inline. Controllers are co-located with their component under `app/javascript/controllers/kit/` and are part of the component's definition.
- **A live form carries its CSRF token.** The kit renders the raw form tag, which gets no token for free — when `url:` is present, `Form` emits the hidden `authenticity_token` input itself.
- **One component, one name, one behavior.** Differences between renderers are sibling files (kind classes), never parts or variants.
- **Specs name kinds, never components.** `Comfy::FormSpec` declares knobs as kinds (text/number/select/seed) from a closed vocabulary; `Components::Kit::Knob` owns the per-kind rendering. Pages never map spec to components by hand — `Components::Kit::Form` is the only spec consumer.
- **Labels are derived.** Knob and option labels humanize the key (`underscored_key` → "Underscored key"); a spec never stores presentation strings for them.
- **A form without `url:` is display-only** — it renders no submit affordance. Submission wiring arrives with the controller that owns it; the kit renders no dead buttons.
- **The layout is a component.** Controllers render Phlex directly with `layout: false`; `Components::Kit::PageShell` owns the document (doctype, head assets, body chrome). There is no separate ERB layout layer.

## Inventory — v1

### `Components::Kit::PageShell`
The whole document and the app's layout. Props: `title:` (default `"Fenix"`). Owns doctype, head (metas, csrf/csp, favicons, the `tailwind` stylesheet with turbo tracking, importmap tags; the PWA manifest link stays disabled until the manifest ships), body chrome (`kit-shell`, brand header `kit-brand`), and yields content into `kit-shell-main`.

### `Components::Kit::Fold`
Collapsible section. Props: `label:`, `open:` (default false). Renders `kit-fold` with a `kit-fold-trigger` button and `kit-fold-content` region. Stimulus controller `kit--fold` (files: `fold.rb`, `controllers/kit/fold_controller.js`) toggles `hidden` on the content target and `aria-expanded` on the trigger. Form groups render as Folds, open state from the spec.

### `Components::Kit::Knob`
One labeled field. Props: `knob:` (a `Comfy::FormSpec::Knob` kind instance), `value:` (may be nil), `name:` (flat field name — the spec guarantees key uniqueness). Dispatches per kind: `:text` → textarea (`rows:`, default 2 when the spec gives none) or text input; `:number` → number input from `knob.bounds` and `knob.step`; `:select` → select from `knob.options`, options humanized. Blank values fall back to the knob's default (number/select); an optional knob is marked in the label (`kit-knob-optional`). Unknown kind → `ArgumentError`.

### `Components::Kit::Form`
The only consumer of a form spec. Props: `spec:` (a frozen `Comfy::FormSpec`), `values:` (Hash, default `{}`), `url:` (String or nil, default nil), `errors:` (Hash keyed by knob key, default `{}`), plus the pass-throughs `last_seed:` and `fold_states:`. Each spec group renders as a Fold; each knob as a Knob with `name` = the knob key. Submit button renders only when `url:` is present; an entry in `errors:` renders the error note under that knob.

### `Components::Kit::Knob` (error note)
Added with the submission seam: prop `error:` (String or nil) — when present, renders `kit-knob-error` (small mono, deep clay) under the control. The form feeds it from its `errors:` prop; the bounced-submit re-render is the consumer.

### `Components::Kit::Badge`
A status chip. Props: `label:`, `tone:` (`:neutral` default; `:active`, `:done`, `:failed`) — unknown tone raises. Renders `kit-badge` with the tone modifier class. Mapping a domain state onto a tone is the page's job, never the kit's.

### `Components::Kit::Details`
The read-side companion to the form — a label/value list for a record's facts. Props: `entries:` (array of `{ label:, value: }` hashes). Renders `kit-details` rows collapsing their borders.

### `Components::Kit::PausedNotice`
The breaker pause banner. Props: `reason:` (String, the tripped endpoint's reason — the page reads it from `Pipeline::Breakers.pause_reason`), `resume_url:` (String, the manual resume route). Renders `kit-paused-notice` (a quiet flex row, hairline border) with `kit-paused-notice-reason` (`"Queue paused — #{ reason }"`, small sans in `--kit-accent-deep`) and a raw `form` (`method: post`, `kit-paused-notice-form`, `data-turbo-frame="_top"`) holding a hidden `authenticity_token` input and a `kit-paused-notice-resume` submit button labeled `Resume`. The form carries its own CSRF token because a raw form tag gets none for free (same guard as `Kit::Form#render_csrf_token`: standalone spec renders have no view context); `data-turbo-frame="_top"` makes the resume submit escape the rail's turbo-frame so the redirect renders the full page rather than a frame fragment.

### `Components::Kit::RunRail`
The run rail: recent runs as live tiles inside one self-refreshing `turbo-frame` (`id="run-rail"`, `kit-run-rail`) driven by the `kit--run-rail` controller. Props: `entries:` (plain data hashes mapped by the page), `url:` (frame src, nil on frame-reload responses), `slot:` (optional component rendered above the grid — the active slot), `notice:` (optional component rendered above the slot — `Kit::PausedNotice`). Renders `kit-run-rail-grid` of `kit-run-tile` tiles or `kit-run-rail-empty` when the window is empty. Both `notice:` and `slot:` live inside the frame so they appear and clear live with the run signals.

## Future components (proposed, not built)

### Fold summary (proposed contract, phase 5)
The Settings mega fold's collapsed face carries a live summary line (chimera's merged "4:5 · 2048 · 20 steps" voice): `Fold` gains an optional `summary:` prop rendered as a muted meta line on the trigger, after the label. The page computes the summary from its own state; the kit renders it verbatim.

### LoRA chip cell (landed, phase 7)
`Components::Kit::LoraChipCell` — one user LoRA: active checkbox (`kit-lora-cell-active`), display name, inline strength field (`kit-lora-cell-strength`) with a −/step/+ ten-segment meter strip (`kit-meter-strip`/`kit-meter-seg`, lit = round(strength × 10) clamped 0..10, saturating at 1.0), confirm-gated × removal (`kit-lora-cell-remove`, armed state `is-armed`). Inactive rows dim via the `is-off` class the controller toggles. Not a Knob kind — a sibling kit component rendered by `Components::Kit::LoraList` (`kit-lora-list`, rows + add row `kit-lora-add-*` + trigger chips `kit-lora-trigger`). Controllers: `kit--lora-cell` (meter paint, row toggle, gated remove; dispatches `kit--lora-cell:removed`) and `kit--lora-list` (add from the options JSON value, duplicate rejection, trigger-chip re-sync from the words JSON value on active-set change). Server and client share the meter mapping so a connect-time repaint never shifts a server-rendered strip. The picker modal (folder tree + preview wall, chimera's shape) replaces the add row later — see the plan's cleanup note.

### Toggle cell (landed, phase 9)
`Components::Kit::ToggleCell` — one print-finishing stage: the stage's on/off switch (hidden off field + checkbox, so an unchecked submit still posts 'false'), a clickable title that flips it (`kit--toggle-cell` controller: title click, `is-off` dim painted identically server- and client-side), and the stage's knobs inline beneath (`kit-toggle-cell-knobs`, two-column grid). The switch is the cell's own markup, never `Kit::Knob` — the knob's blank-falls-back-to-default rule would force an off toggle back on. `FormSpec::Knob::Toggle` (kind `:toggle`, required boolean default) declares the switch; `Kit::Form` chunks a group's knobs at each toggle — the toggle plus its followers render inside one cell until the next toggle, groups without toggles unchanged. Dither nests into the post fold's body ("one print-finishing zone").

### Lightbox (proposed contract, phase 9)

Opening an image — lightbox or a fresh window — serves the **original stored bytes at natural size**. The browser displays them 1:1; the app never substitutes a scaled or fit-to-viewport render for the full image. Fit-to-box, aspect-true variants are for cards, rails, and grids — previews, never the destination. A run's outputs always have an exact full-size URL.

None proposed yet beyond the above. Phase 9 (workspace, lightbox) will need the run-shaped pieces — run card, rail — and probably stack/container primitives; each gets proposed here with its contract when its first real consumer exists, per the no-premature-generalization law.
