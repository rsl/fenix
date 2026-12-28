# Fenix

Greenfield Rails app driving image generation through ComfyUI. Ideas
port from the prior app; code does not.

## Stack

Rails 8.1 · Ruby 4.0 (pinned in `.ruby-version`, chruby) · PostgreSQL ·
GoodJob (external execution — jobs run only in the dedicated
`bin/good_job` process; the web process only enqueues) · Solid Cache +
Solid Cable, each on its own database · Tailwind (no Node) · Hotwire ·
importmap · Phlex. No Redis anywhere, ever.

## Running it

```
bin/dev          # foreground server (respects FENIX_PORT/PORT)
bin/dev start    # daemon: web + GoodJob worker (runs) + Tailwind watcher
bin/dev restart  # the habit, not kill
bin/dev status|stop|logs
```

The daemon logs to `log/dev-server.log`, pids in `tmp/pids/`. The jobs
process boots with reloading off (`FENIX_JOBS` marker in
`config/environments/development.rb`) — the reloader under a long-lived
job process wedges on reload checks mid-run.

## Configuration

Endpoints come from the environment, never the repo — values never
appear in code, docs, or the log:

- `FENIX_COMFY_BASE_URL` — ComfyUI API base
- `FENIX_PIPELINE_LLM_BASE_URL` / `_API_KEY` / `_MODEL` — batch/vision
  endpoint (captioning, prompt expansion)
- `FENIX_AGENT_LLM_BASE_URL` / `_API_KEY` / `_MODEL` — interactive
  in-app assistance (text-only)
- `FENIX_PORT` — the port `bin/dev` serves on

## Laws

- **Restart what the reloader can't reach** — `config/initializers/**`
  and boot-time config boot once and never reload, and the jobs process
  runs with reloading off by design (`FENIX_JOBS` marker in
  `config/environments/development.rb`), so changes to code it executes
  need a worker restart (jsonb-shape changes break long-lived workers
  even without a migration). App-code changes under `app/**` are the web
  reloader's job — no restart ritual. Prefer rail-empty moments for
  worker restarts.
- **Migrate immediately.** After creating or editing a migration, run
  `bin/rails db:migrate` right away — the dev server raises
  `PendingMigrationError` on every page load while a migration is
  pending, blocking the developer's use of the app.
- **Debugging posture.** When the app shows something wrong, the first
  hypothesis is our code — never stale-cache, never "the framework
  changed," never "perhaps the browser." Restart to rule staleness out
  honestly, not to blame it. External-blame theories are last resorts
  with evidence, not opening moves.
- **Deletion is a lifecycle operation.** `discard` classifies by state
  and satisfies box obligations first, then soft-deletes with a
  tombstone. Purge is separate, manual, zero-inbound-refs-only. Never a
  bare `destroy`.
- **Breakers are rows, not code paths.** Per-endpoint; failure pauses
  dispatch into a real pending state; resume is manual.
- **The record is the truth; broadcasts are deltas.** Workers publish
  stage signals, never markup; workers never render views. No
  client-side truth, no localStorage as a second source.
- **Refs are GlobalIDs, full stop.** Stored opaque, resolved by the
  locator — no shorthand layer, no parsing the string for labels.
- **One component, one name, one behavior.** Model differences are
  sibling files, never parts/variants.
- **Classes singular, namespaces plural.** A leaf class is singular;
  any constant that holds other constants is a namespace and takes a
  plural name — modules and classes that own nested classes. Base
  classes whose subclasses live in a sibling plural namespace stay
  singular (`Comfy::Node` base, `Comfy::Nodes::KSampler < Comfy::Node`).
  Names with no plural — `Comfy`, `Fenix`, `T2I` — stay as written.
  `LoRA` is an inflector acronym.
- **No abbreviations in names** — classes, methods, modules, files,
  env vars, anything that lands as a name. `DiffusionModel`, never
  `ModelDef`; `configuration`, never `config`. Spell it out.
- **No premature generalization.** The first real second consumer
  designs the abstraction — never the anticipation of one. i2i's
  arrival is the designated moment to revisit shared shapes (prompt
  columns, source semantics); until then MVP code doesn't pre-build
  for it. Duplicating today beats abstracting early.
- **Specs test our implementation, never the framework.** If a spec
  would still pass against stock Rails with our code deleted, it tests
  Rails, not us — it doesn't get written. The test: change our line,
  watch the spec fail; change Rails, and our spec's failure is a bug
  report only if our contract broke. Rails' own behavior (STI
  stamping, GlobalID round-trips, table-name inference) is verified by
  Rails' suite, not ours.
- **Pages render kit components and nothing else** — pages are
  `Components::Pages::*` under `app/components/pages/`, composing the kit
  (`Components::Kits::*` under `app/components/kits/`; binding styleguide
  in `.agent-notes/design/kit-binding.md`). Fail fast: an inexpressible
  need is a kit-extension event, never an inline workaround.

## Toolchain gotchas

- Tailwind builds need `BUNDLE_FORCE_RUBY_PLATFORM=false` for
  `tailwindcss:build` only.
- Multipart forms declare `html: { multipart: true }`.
- Scratch files go in `tmp/`, never a system temp dir.
- No trailing comments.
- RuboCop disable/enable are standalone comment pairs.
- New models go through `rails g model`. Namespaced models: give the
  namespace a `table_name_prefix` (see `app/models/comfy.rb`) so tables
  infer; a namespaced model on a non-prefixed table sets
  `self.table_name` explicitly.

## Storage mirror

Run outputs mirror to `storage/outputs/<started-date>/<subfolder>/<filename>`
— a layout shared with the prior app so one importer reads both.

## Quality gates

lefthook gates staged files at every commit — rubocop + reek. `bin/quality`
runs the same set on demand. CI (GitHub Actions) runs rubocop + reek +
RSpec on every PR; merge on green. Specs are written when asked for, not
automatically.
