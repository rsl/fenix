---
status: active
summary: Fenix's open items registry — punted rail elements with prerequisites, review findings, plus parked work; fold at triage
---

# Open items

## The rail's punted elements (2026-12-13, port discussion)

Chimera's output rail carries furniture fenix never built — punted, not rejected; each waits on a prerequisite, listed so the reintroduction is a checklist, not an archaeology dig. The per-status tile faces and the active slot ARE porting (see the 2026-12-13 session); fenix's reload-the-whole-frame refresh strategy is the keeper, per-cell stream replaces are not porting.

- Clear Queued / Cleanup Failed header counts — waits on delete/cleanup verbs (same dependency as footer chips; chimera ref `runs/_clear_queued.html.erb`, `runs/_clear_failed.html.erb`).
- Delete gestures on done/failed cells (swipe + hover ✕) — waits on the same verbs (chimera ref `runs/_strip_item.html.erb`, swipe-delete controller).
- Mode chip with CSS-context visibility — waits on a second mode (chimera ref `runs/_strip_item.html.erb`, `[data-show-mode]`).
- History page reusing the strip cells + trash/restore view — waits on the history surface (deferred triage; chimera ref `runs/_history_cells.html.erb`, `runs/restore.turbo_stream.erb`).
- `data-resume-refresh` wake refetch on the rail frame — waits on the wake-refetch problem existing here (chimera ref `runs/_recent_strip_frame.html.erb`).

## Deferred lint decisions (2026-12-16, PR #4 review)

Review comments asked for rules stock RuboCop can't express. The custom cops now live locally in `/Users/rsl/dev/fenix/.rubocop/cops/` (loaded via `require:` in `.rubocop.yml`) and the flagged sites are fixed; migrating them into the linters-as-a-gem restructure is the remaining step.

- `Style/InlineWhenThen` — bans `when condition then body`; stock `Style/WhenThen` pushes the opposite and is disabled. Cleaned: all inline `when` forms in `app/`.
- `Layout/ModuleConstantsAtTop` — constants before methods in modules (`Layout/ClassStructure` has no `on_module`). Cleaned: `PREVIEW_GAP` moved to the top of `/Users/rsl/dev/fenix/app/models/comfy/box_listener.rb`.
- `Layout/PrivateClassMethodPlacement` — one `private_class_method :name` directly after its own `def self.name`. Cleaned across `app/models/`.
- Long-line brace blocks → `do ... end` — developer preference; no stock cop enforces a length threshold (`Style/BlockDelimiters` is `line_count_based`). Manual; `form_error_messages` in `/Users/rsl/dev/fenix/app/models/comfy/run/t2i.rb` converted to `do ... end`.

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

## Review findings (2026-12-20, uncommitted work on rsl-domain-core)

Uncommitted-work review; every chunk verdict was needs-changes (fix outcomes in the working tree, scratch ledger `tmp/review-findings.md`). One defer:

- `/Users/rsl/dev/fenix/app/models/comfy/lora_library.rb:175` — `favorite` (the Lora Manager star flag) added to normalized library items with no consumer reading it — defer: add back when a surface sorts or marks favorites.

Re-review after the fixes landed: chunks 1, 3, 4 ship it; chunks 2 and 5 were needs-changes on comment/doc drift only — fixed in the working tree (fix outcomes, same ledger):

- `/Users/rsl/dev/fenix/app/models/comfy/lora_library.rb:97` — `normalize_item`'s comment calls `display` the cleaned human name; it stores the raw `model_name`, cleaned per model in `for_model` — fix: comment matches the raw display.
- `/Users/rsl/dev/fenix/.agent-notes/design/kit-binding.md:20` — the labels law ("a spec never stores presentation strings") contradicts the `Select` `labels:` map — fix: amend the law.
- `/Users/rsl/dev/fenix/.agent-notes/design/kit-binding.md:57,61` — the LoraList/LoraPicker contract still describes the all-cell snapshot and `{ name }` detail — fix: active-only mix, off-cell restore, `restore` detail.

## Review findings (2026-12-23, branch rsl-domain-core — extraction pass)

Whole-branch extraction-focused review; every chunk verdict was needs-changes, all outcomes fix (no defers). Scratch ledger: `/Users/rsl/dev/fenix/tmp/review-findings.md`.

- `/Users/rsl/dev/fenix/app/components/kit/form.rb:97` — `render_csrf_token` + `FormAuthenticityToken` include duplicated verbatim in Form, PausedNotice, ClearControl — fix: lift into `Kit::Base`.
- `/Users/rsl/dev/fenix/app/components/kit/paused_notice.rb:22` — escaping POST-form scaffold (raw form, `turbo_frame: '_top'`, token, submit button) duplicated in PausedNotice and ClearControl — fix: extract `Kit::PostForm`.
- `/Users/rsl/dev/fenix/app/components/kit/form.rb:254` — bare-number trim duplicated in `Form#trim_number` and `LoraChipCell#trim_strength` — fix: shared helper in `Kit::Base`.
- `/Users/rsl/dev/fenix/app/components/kit/knob.rb:104` — seed action button/icon skeleton repeated three times — fix: `action_button` + `action_icon` helpers.
- `/Users/rsl/dev/fenix/app/components/pages/run_rail_entries.rb:77` — attached-output lookup duplicated three times (RunRailEntries, ActiveSlot, Lightbox); ActiveSlot/Lightbox `image_url` verbatim duplicates — fix: `Comfy::Run#final_output` + one shared `image_url` helper.
- `/Users/rsl/dev/fenix/app/components/pages/runs/active_slot.rb:64` — status badge construction repeated in ActiveSlot and Lightbox — fix: badge factory on `RunStatusTone`.
- `/Users/rsl/dev/fenix/app/components/pages/runs/lightbox.rb:57` — `newer_neighbor`/`older_neighbor` same query with bound flipped — fix: one direction-parameterized helper.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/lightbox_controller.js:175` — ActionCable consumer/subscription lifecycle repeated in lightbox, run_rail, active_slot — fix: shared subscription base/mixin.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/lora_list_controller.js:47` — cell lookup and checkbox flip repeated in `add`/`remove` — fix: `cellFor` + `setCellActive`.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/lightbox_controller.js:146` — fetch/split/swap repeated in `show`/`refresh`; `previous`/`next` same shape — fix: `loadFragment` + `step`.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/lora_picker_controller.js:122` — `mixNames`/`existingNames` repeat the list-cell query — fix: `listCells`.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/fold_controller.js:31` — cookie write/read shape duplicated in fold and lora_picker — fix: shared cookie helper module.
- `/Users/rsl/dev/fenix/app/components/kit/knob.rb:190` — blank-falls-to-default rule copied five times (Knob, Form summary, t2i `form_value`/validation) — fix: `Knob#resolve(value)`.
- `/Users/rsl/dev/fenix/app/models/comfy/run/t2i.rb:251` — posted LoRA active-flag check copied three times — fix: `Parameters.lora_active?(state)`.
- `/Users/rsl/dev/fenix/app/models/comfy/form_spec/knob.rb:25` — humanize expression copied four times across model/kit/pages — fix: one shared helper.
- `/Users/rsl/dev/fenix/app/models/comfy/run/t2i.rb:292` — knob-kind validation dispatch mirrors `Kit::Knob::KIND_RENDERERS` — fix: each knob kind owns its value validation.
- `/Users/rsl/dev/fenix/app/models/comfy/component/sharpening.rb:26` — four post-stage components share identical `nodes_for`/toggle shape — fix: shared `PostStage` base/DSL.
- `/Users/rsl/dev/fenix/app/models/comfy/client.rb:13` — Net::HTTP transport setup duplicated in `Comfy::Client` and `LLMExpansion::Base` — fix: shared transport helper.
- `/Users/rsl/dev/fenix/app/models/pipeline/breakers.rb:21` — per-endpoint breaker wrappers repeated — fix: endpoint-parameterized helpers.
- `/Users/rsl/dev/fenix/app/models/comfy/form_spec/t2i.rb:24` — model keys/labels written twice (REGISTRY + labels map) — fix: label declaration on DiffusionModel, spec derives from registry.
- `/Users/rsl/dev/fenix/app/controllers/t2i/runs_controller.rb:142` — model resolve-with-fallback duplicated in t2i runs/loras controllers and `apply_model_switch` — fix: `DiffusionModel.resolve_or_default(name)`.
- `/Users/rsl/dev/fenix/app/controllers/t2i/loras_controller.rb:79` — folder-scope prefix filter duplicated with `LoraLibrary.for_model` — fix: shared filter on `LoraLibrary`.
- `/Users/rsl/dev/fenix/app/models/comfy/form_spec/t2i.rb:52` — preset-key → form-key mapping written three times (spec defaults, `form_scalar_parameters`, `model_switch_tail`) — fix: one mapping constant.
- `/Users/rsl/dev/fenix/app/jobs/comfy/run_job.rb:80` — completion ritual (`await_completion` → store → `complete!` → `record_success`) duplicated in `resume_rendering` and `dispatch_walk` — fix: `await_and_complete(run)`.
- `/Users/rsl/dev/fenix/spec/jobs/comfy/run_job_spec.rb:7` — run-creation setup repeated across twelve spec files; full `submit_from_form!` bag repeated in `t2i_spec` — fix: spec support run helpers.

## Parked (from earlier sessions)

- Footer chips — when run actions exist.
- Stranded-run mechanic — a worker restart mid-await holds the gate forever.
- Workspace outputs region — subsumed in part by the active-slot port now under way.
- Deferred triage: i2i, datasets, ostracons, embeddings, agent LLM; sampler/scheduler casing; breaker exercise.

## Review findings (2026-12-26, branch rsl-domain-core — full branch + uncommitted work)

Whole-branch review including uncommitted work; six lenses (security, accuracy, design, reuse, performance, tests). Every chunk verdict was needs-changes; 51 fix outcomes signed off, 3 dropped (GoodJob mount, cookie secure flag, 0.0.0.0 bind — not real issues), no defers. Nothing acted on — the diffusion-model redesign below may supersede several. Scratch ledger: `/Users/rsl/dev/fenix/tmp/review-findings.md`.

- `/Users/rsl/dev/fenix/app/models/comfy/mirror.rb:15` — box-supplied filename path traversal in Mirror.store — fix: sanitize filename, confine under storage/outputs.
- `/Users/rsl/dev/fenix/app/models/comfy/run/t2i.rb:275-299` — posted LoRA names not validated against the model's library — fix.
- `/Users/rsl/dev/fenix/bin/dev:87,155` — Dir.pwd and dev_port interpolated into shell commands — fix: argv-array process calls.
- `/Users/rsl/dev/fenix/app/models/comfy/client.rb:102` — box error body stored on the run as status_reason — fix: generic reason stored, body logged server-side.
- `/Users/rsl/dev/fenix/app/models/llm_expansion/base.rb:115` — bearer key over http with no scheme check — fix: loopback exemption (http only on loopback, https required elsewhere).
- `/Users/rsl/dev/fenix/app/models/comfy/run/t2i.rb:200-231` — sampler tail defaults resolve from Krea2 spec, not the submitted model's preset — fix.
- `/Users/rsl/dev/fenix/app/components/kit/form.rb:198-199` — non-hash lora state raises 500 and poisons the draft — fix.
- `/Users/rsl/dev/fenix/app/controllers/t2i/runs_controller.rb:113-119` — apply_model_switch re-applies preset tail on every GET and wipes edits — fix.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/model_controller.js:27` — model switch drops pending draft edits and races an in-flight PATCH — fix.
- `/Users/rsl/dev/fenix/app/models/comfy/form_spec/knob.rb:37-39` — a boolean false toggle resolves to the knob default — fix.
- `/Users/rsl/dev/fenix/app/models/concerns/comfy/run/deletion.rb:18-20,27-33` — discard!/discard_waiting! not idempotent — fix.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/lora_cell_controller.js:24-30` — client paints LoRA meter segments without checking the active box — fix.
- `/Users/rsl/dev/fenix/app/components/kit/toggle_cell.rb:24-32` — toggle cell checkbox doesn't trigger paint — fix.
- `/Users/rsl/dev/fenix/app/controllers/t2i/runs_controller.rb:62-65` — jsonb key sorting drops LoRA chain order across draft reloads — fix.
- `/Users/rsl/dev/fenix/app/controllers/t2i/loras_controller.rb:95` — preview URLs omit the model param, 404ing non-default model previews — fix.
- `/Users/rsl/dev/fenix/app/models/comfy/box_listener.rb:102-109` — stale pinged_at can close a healthy socket at the next render — fix.
- `/Users/rsl/dev/fenix/app/components/pages/runs/active_slot.rb:17-50` — pages hand-write kit-* markup and an inline style — fix: promote to kit components.
- `/Users/rsl/dev/fenix/.agent-notes/design/kit-binding.md` — kit inventory drifted from shipped contracts — fix.
- `/Users/rsl/dev/fenix/app/components/pages/run_rail_entries.rb:49,52,55` — shared Pages::Runs modules hardcode t2i routes, spec, and prompt logic — fix.
- `/Users/rsl/dev/fenix/app/models/comfy/run/t2i.rb:11-36` — FORM_KEYS, PRESET_KEYS, and default model duplicate their single sources — superseded by the diffusion-model redesign (default model part).
- `/Users/rsl/dev/fenix/app/models/comfy/form_spec/knob.rb:11-13` — Knob.registry and LoraChipCell removable: are dead API — fix.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/lora_list_controller.js:146-163` — JS hand-builds LoRA cell and trigger-chip markup owned by Ruby components — fix.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/lightbox_controller.js:333-339` — lightbox splits fragments on a literal HTML comment and ignores its target attributes — fix.
- `/Users/rsl/dev/fenix/app/controllers/application_controller.rb:14-46` — base controller carries t2i workspace lookups — fix.
- `/Users/rsl/dev/fenix/app/models/comfy/lora_library.rb:38-40` — form_props returns view-layer prop names — fix.
- `/Users/rsl/dev/fenix/.agent-notes/chimera-t2i-gaps.md:25` — stale claim that the model switch waits on a second model — fix.
- `/Users/rsl/dev/fenix/app/components/pages/runs/facts.rb:13` — hardcoded Eastern time zone and developer handle in tracked files — fix (both).
- `/Users/rsl/dev/fenix/app/components/pages/run_rail_entries.rb:18` — RUNNING_STATUSES/QUEUED_STATUSES duplicate lifecycle/deletion constants — fix.
- `/Users/rsl/dev/fenix/app/controllers/application_controller.rb:42` — kit_folds cookie contract duplicated across server, JS, and Form — fix.
- `/Users/rsl/dev/fenix/app/components/kit/form.rb:208` — LoRA strength parsing and default duplicated between form and validation — fix.
- `/Users/rsl/dev/fenix/app/jobs/comfy/run_job.rb:82,137` — resume_rendering and resume_expanding repeat the gate/failure wrapper — fix.
- `/Users/rsl/dev/fenix/spec/requests/run_lightbox_spec.rb:42` — spec fixtures and the LoraLibrary stub duplicate RunHelpers — fix.
- `/Users/rsl/dev/fenix/app/models/comfy/run.rb:18-20` — final_output re-queries outputs and N+1s on attachment checks — fix.
- `/Users/rsl/dev/fenix/app/models/comfy/lora_library.rb:51-59` — LAST_GOOD_KEY written on every cache read — fix.
- `/Users/rsl/dev/fenix/app/models/fenix/signals.rb:23-25` — base64 preview frames persist to solid_cable_messages at 2/sec — fix.
- `/Users/rsl/dev/fenix/app/models/comfy/box_listener.rb:171-174` — relay_preview queries Postgres before the throttle check — fix.
- `/Users/rsl/dev/fenix/app/controllers/t2i/runs_controller.rb:69-71` — draft_values runs 3-4 t2i_drafts SELECTs per workspace GET — fix.
- `/Users/rsl/dev/fenix/app/javascript/controllers/kit/lora_list_controller.js:102-121` — syncTriggers rebuilds the whole trigger list and drops focus — fix.
- `/Users/rsl/dev/fenix/app/controllers/t2i/loras_controller.rb:19-33` — each preview tile does a library scan and an uncached box fetch — fix.
- `/Users/rsl/dev/fenix/app/components/pages/runs/rail.rb:31-53` — rail frame reload issues 5+ queries including breaker writes on GET — fix.
- `/Users/rsl/dev/fenix/app/controllers/application_controller.rb:21-23` — last_seed runs a separate comfy_runs query per workspace render — fix.
- `/Users/rsl/dev/fenix/db/schema.rb:216-222` — draft sweep job scans t2i_drafts on updated_at without an index — fix: add index.
- `/Users/rsl/dev/fenix/app/models/pipeline/breakers.rb:17` — Breakers, LoraLibrary, and HttpTransport have no specs — fix.
- `/Users/rsl/dev/fenix/app/components/kit/base.rb:17` — render_csrf_token has no assertion; tests disable forgery protection — fix.
- `/Users/rsl/dev/fenix/spec/models/comfy/box_listener_spec.rb:58` — a box_listener example can't fail, and watchdog/store are untested — fix.
- `/Users/rsl/dev/fenix/spec/models/comfy/diffusion_model_spec.rb:33` — six new diffusion model siblings unspecced; voice assertion restates implementation — superseded by the diffusion-model redesign.
- `/Users/rsl/dev/fenix/spec/features/model_switch_spec.rb:40` — the unknown-model feature example can't fail — fix.
- `/Users/rsl/dev/fenix/spec/features/lora_picker_spec.rb:43` — picker cookie claim unasserted; LorasController has no request spec — fix.
- `/Users/rsl/dev/fenix/app/models/comfy/run.rb:18` — final_output's attachment-less-row edge case has no spec — fix.
- `/Users/rsl/dev/fenix/app/javascript/controllers/run_subscription.js:7` — run_subscription.js and the live-refresh paths have no coverage — fix.
- `/Users/rsl/dev/fenix/spec/models/comfy/run/deletion_spec.rb:9` — deletion_spec claims four statuses but only discards a queued run — fix.

## Diffusion model redesign (2026-12-26, discussion on rsl-domain-core)

Settled in the 2026-12-26 planning session; contract in `/Users/rsl/dev/fenix/.agent-notes/plans/diffusion-families.md`. Not started — waits on explicit permission. Supersedes the registry findings on the six sibling classes and the hardcoded default model.

- Families and models are rows: `Comfy::Family` (recipe of code pieces, voice knob declarations) and `Comfy::Model` (file identity, slug, name, piece selection, tweaks); pieces stay code under a `Comfy::Piece` registry; `Comfy::Metacomponent` composes a recipe into a stage.
- The workflow metacomponent keeps roles (load, sample) filled by family metacomponents plus fixed generic stages; the sampler is a family-supplied role.
- The form spec is built per model; the params bag is vocabulary-driven; the closed `Parameters.members` list, `FORM_KEYS`, and `SAMPLER_TAIL` go away.
- Surfaces `/families` and `/models`; discovery from `/object_info` loader lists, Solid Cache last-good fallback.
- Open: checkpoint family assignment for the seven existing models (tbd); second Krea 2 model file/name; piece class names pending sign-off.
