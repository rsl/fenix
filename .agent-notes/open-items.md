---
status: active
summary: Fenix's open items registry — punted rail elements with prerequisites, plus parked work; fold at triage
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

## Parked (from earlier sessions)

- LoRA picker rebuild — server-rendered Phlex fragment, one stroke with its row-overflow bug.
- Live lightbox/preview signals — designed 2026-12-13: relay broadcasts `{run_id:, preview: data-url}`, lightbox re-fetches the fragment on change (chimera refs `comfy_preview_watcher.rb`, `runs/_card.html.erb`).
- Footer chips — when run actions exist.
- Stranded-run mechanic — a worker restart mid-await holds the gate forever.
- Workspace outputs region — subsumed in part by the active-slot port now under way.
- Deferred triage: i2i, datasets, ostracons, embeddings, agent LLM; sampler/scheduler casing; breaker exercise.
