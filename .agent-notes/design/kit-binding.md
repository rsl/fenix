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
The only consumer of a form spec. Props: `spec:` (a frozen `Comfy::FormSpec`), `values:` (Hash, default `{}`), `url:` (String or nil, default nil). Each spec group renders as a Fold; each knob as a Knob with `name` = the knob key. Submit button renders only when `url:` is present.

## Future components (proposed, not built)

### Lightbox (proposed contract, phase 4)

Opening an image — lightbox or a fresh window — serves the **original stored bytes at natural size**. The browser displays them 1:1; the app never substitutes a scaled or fit-to-viewport render for the full image. Fit-to-box, aspect-true variants are for cards, rails, and grids — previews, never the destination. A run's outputs always have an exact full-size URL.

None proposed yet beyond the lightbox. Phase 4 will need the run-shaped pieces — run card, rail — and probably stack/container primitives; each gets proposed here with its contract when its first real consumer exists, per the no-premature-generalization law.
