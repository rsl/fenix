---
title: Deferred asks
status: active
summary: Two permission-denied rm entries — the three dissolved run controllers (2026-12-13, resolved by RSL) and storage/outputs/.DS_Store (2026-12-14, still on disk)
---

# Deferred asks

- 2026-12-13, branch `rsl-domain-core` (redesign build pass): `rm` of the three dead files (`app/controllers/home_controller.rb`, `app/controllers/runs/t2i_controller.rb`, `app/components/pages/runs/show.rb`) was denied by the permission system — two bare attempts, no pipes. No filesystem-delete tool exists in the run's catalog. Branch taken: the files remain on disk as unrouted dead code (boot-safe; nothing renders them); they are flagged in the session handoff for a one-line `rm` in an attended session. RSL ran the rm himself the same day.
- 2026-12-14, branch `rsl-domain-core` (cleanup pass): bare `rm storage/outputs/.DS_Store` was denied (deletes under `tmp/` pass, deletes elsewhere in the repo don't). Branch taken: the file stays on disk; harmless — `storage/outputs` is gitignored via `/storage/*` (`.gitignore:32`), so it can never be committed. Deletion is purely cosmetic; one manual `rm storage/outputs/.DS_Store` closes it.
