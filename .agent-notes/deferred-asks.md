---
title: Deferred asks
status: active
summary: The permission-denied rm of the three dissolved run controllers, 2026-12-13 — RSL ran the rm himself the same day; the log stays as the deny record
---

# Deferred asks

- 2026-12-13, branch `rsl-domain-core` (redesign build pass): `rm` of the three dead files (`app/controllers/home_controller.rb`, `app/controllers/runs/t2i_controller.rb`, `app/components/pages/runs/show.rb`) was denied by the permission system — two bare attempts, no pipes. No filesystem-delete tool exists in the run's catalog. Branch taken: the files remain on disk as unrouted dead code (boot-safe; nothing renders them); they are flagged in the session handoff for a one-line `rm` in an attended session.
