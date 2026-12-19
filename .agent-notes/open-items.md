---
status: active
summary: Fenix's open items registry — punted rail elements with prerequisites, review findings, plus parked work; fold at triage
---

# Open items

## The rail's punted elements (2026-12-13, port discussion)

Chimera's output rail carries furniture fenix never built — punted, not rejected; each waits on a prerequisite, listed so the reintroduction is a checklist, not an archaeology dig. The per-status tile faces and the active slot ARE porting (see the 2026-12-13 session); fenix's reload-the-whole-frame refresh strategy is the keeper, per-cell stream replaces are not porting.

- Clear Queued / Cleanup Failed header counts — waits on delete/cleanup verbs (same dependency as footer chips; chimera ref `runs/_clear_queued.html.erb`, `runs/_clear_failed.html.erb`).
- Delete gestures on done/failed cells (swipe + hover ✕) — waits on the same verbs (chimera ref `runs/_strip_item.html.erb`, swipe-delete controller).
- Caption line with copy-chip (90-char clamp, full prompt to clipboard) — a genuine either/or vs fenix's truncate-into-label; lean chimera's way when reintroduced (chimera ref `runs/_strip_item.html.erb`).
- Mode chip with CSS-context visibility — waits on a second mode (chimera ref `runs/_strip_item.html.erb`, `[data-show-mode]`).
- History page reusing the strip cells + trash/restore view — waits on the history surface (deferred triage; chimera ref `runs/_history_cells.html.erb`, `runs/restore.turbo_stream.erb`).
- `data-resume-refresh` wake refetch on the rail frame — waits on the wake-refetch problem existing here (chimera ref `runs/_recent_strip_frame.html.erb`).

## Deferred lint decisions (2026-12-16, PR #4 review)

Review comments asked for two rules stock RuboCop can't express: banning `when ... then`, and constants-at-top in modules. Parked until the custom-cop approach and shared placement are figured out; cleanup (fix the flagged sites and close this section) when they are.

- `when ... then` ban — needs a custom RuboCop cop flagging `then?` on `on_when`; `Style/WhenThen` pushes the opposite (it enforces `when x then`) and `Style/MultilineWhenThen` only catches `then` before a next-line body, so single-line `when x then y` passes. Planned home: a custom cop in the shared linter extension, enabled in the shared linter config; fenix consumption (local cop copy vs gem dependency) undecided. Cleanup targets once settled: inline `when` forms in `/Users/rsl/dev/fenix/app/models/comfy/box_listener.rb` and `/Users/rsl/dev/fenix/app/models/llm_expansion/base.rb`.
- Constants-at-top for modules — `Layout/ClassStructure` implements only `on_class`/`on_sclass` (no `on_module`), so modules like `Comfy::BoxListener` escape it; classes (`Comfy::DiffusionModel`) do trip it. Either extend it to modules via custom cop in the shared config or keep the convention manual. Cleanup target: move `PREVIEW_GAP` to the top of `/Users/rsl/dev/fenix/app/models/comfy/box_listener.rb` either way.
- Long-line brace blocks → `do ... end` — developer preference; no stock cop enforces a length threshold (`Style/BlockDelimiters` is `line_count_based`). Manual for now. Cleanup candidate: `form_error_messages` in `/Users/rsl/dev/fenix/app/models/comfy/run/t2i.rb`.
- `private_class_method` placement — every `private_class_method :name` sits immediately after its own method, one name per call; no stock RuboCop cop covers it (`Style/AccessModifierDeclarations` only handles `private`/`protected`/`public`/`module_function`, and the vendored config's `AllowModifiersOnSymbols: true` passes grouped symbol calls) — needs a custom cop alongside the two above. The sweep landed 2026-12-19 across `app/models/` (`t2i.rb`, `gate.rb`, `dimensions.rb` fixed; the rest already conformed).

## Review findings (2026-12-18, branch rsl-domain-core)

Signed off from the whole-branch review; every chunk verdict was needs-changes. All are fix outcomes (no defers) — the scratch ledger is `tmp/review-findings.md`.

- `/Users/rsl/dev/fenix/app/models/comfy/run.rb:21-45` — terminal durations read `updated_at`, so any later write (discard!) rewrites them — fix: stamp a `finished_at` on the done/failed transition.
- `/Users/rsl/dev/fenix/app/models/comfy/lora_library.rb:97-100` — `last_page?` treats an unreported total as the last page, stopping pagination at page 1 for the bare-array plugin shape — fix: keep paging until the blank page.
- `/Users/rsl/dev/fenix/app/models/comfy/box_listener.rb:171-176` — `attach_output` partial failure leaves an attachment-less output row that the `exists?` dedupe blocks from retrying — fix: wrap create + attach + mirror in a transaction.
- `/Users/rsl/dev/fenix/app/models/comfy/linker.rb:70-79` — malformed placeholders fall through as literal strings; the malformed-placeholder raise is unreachable — fix: reject brace-bearing literals that aren't valid placeholders.
- `/Users/rsl/dev/fenix/app/models/comfy/client.rb:75` and `/Users/rsl/dev/fenix/app/models/llm_expansion/base.rb:74` — EOFError, Net::HTTPBadResponse, and OpenSSL::SSL::SSLError escape the typed failure boundary (no strike, no retry) — fix: add them to both rescue lists.
- `/Users/rsl/dev/fenix/app/models/llm_expansion/base.rb:118-123` — `extract` assumes the parsed body is a Hash; non-object JSON escapes as an untyped crash with no strike or retry — fix: guard the parsed body type.
- `/Users/rsl/dev/fenix/app/components/kit/form.rb:190-201` — `lora_entries` rescues the whole map; one bad strength drops every chip on bounce — fix: rescue per entry.
- `/Users/rsl/dev/fenix/app/controllers/t2i/runs_controller.rb:51-53` — full draft stored in the 4KB cookie session; a long idea raises CookieOverflow — fix: bound idea length or move the draft server-side.
- `/Users/rsl/dev/fenix/app/components/kit/knob.rb:81-98` — seed wrapper lacks `data-controller="kit--seed"`; random/clear/reuse actions are inert — fix: attach the controller.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/lora_cell_controller.js:62-64` — `removed` dispatched after `element.remove()`, so the list never hears it (stale trigger chips, no draft PATCH) — fix: dispatch before removing.
- `/Users/rsl/dev/fenix/lib/tasks/comfy_bindings.rake:15` — `Comfy::Node.descendants` without eager loading reports a clean drift file in development — fix: eager-load before collecting descendants.
- `/Users/rsl/dev/fenix/spec/components/pages/runs/rail_spec.rb:26-35` — the expanding/rendering priority assertions can't fail (the promoted run is also the oldest) — fix: promote a newer run so only priority selects it.

## Parked (from earlier sessions)

- LoRA picker rebuild — server-rendered Phlex fragment, one stroke with its row-overflow bug.
- Live lightbox/preview signals — designed 2026-12-13: relay broadcasts `{run_id:, preview: data-url}`, lightbox re-fetches the fragment on change (chimera refs `comfy_preview_watcher.rb`, `runs/_card.html.erb`).
- Footer chips — when run actions exist.
- Stranded-run mechanic — a worker restart mid-await holds the gate forever.
- Workspace outputs region — subsumed in part by the active-slot port now under way.
- Deferred triage: i2i, datasets, ostracons, embeddings, agent LLM; sampler/scheduler casing; breaker exercise.
