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

## Parked (from earlier sessions)

- LoRA picker rebuild — server-rendered Phlex fragment, one stroke with its row-overflow bug.
- Live lightbox/preview signals — designed 2026-12-13: relay broadcasts `{run_id:, preview: data-url}`, lightbox re-fetches the fragment on change (chimera refs `comfy_preview_watcher.rb`, `runs/_card.html.erb`).
- Footer chips — when run actions exist.
- Stranded-run mechanic — a worker restart mid-await holds the gate forever.
- Workspace outputs region — subsumed in part by the active-slot port now under way.
- Deferred triage: i2i, datasets, ostracons, embeddings, agent LLM; sampler/scheduler casing; breaker exercise; `.DS_Store` in storage/outputs.
