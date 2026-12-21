---
status: active
summary: Chimera t2i features missing from fenix — working list, triaged item by item into goal, mistake, or extra
---

# Chimera t2i gaps

Comparison of chimera's t2i run surface against fenix's, 2026-12-21. Working list for triage: each item carries a `Triage:` field, unset until reviewed. Values: `goal` (port it), `mistake` (chimera got it wrong — fenix's current shape is the fix), `extra` (not needed), or left `untriaged`. The registry's punted rail elements are tracked in `open-items.md`, not here; verified still punting (clear queued/failed counts, delete gestures, mode chip, history page, resume-refresh) — the history punt additionally covers session-gap grouping, time-range rail, client-side search, delete-before popover, and trash/restore.

## Prompt / idea

- **Autogrow prompt textarea** — idea field auto-grows to a cap (chimera `components/_prompt_field.html.erb:20–23`). Fenix: fixed `rows: 4` (`app/models/comfy/form_spec/t2i.rb:23`). — Triage: untriaged
- **Negative prompt field** — second textarea for negatives (chimera `components/_prompt_field.html.erb:38–48`). Fenix: `negative_prompt: ''` hardcoded (`app/jobs/comfy/run_job.rb:216`). — Triage: untriaged
- **Style Prefix** — raw lead text joined before the LLM, never expanded (chimera `runs/_style_prefix.html.erb:12–14`). — Triage: untriaged
- **"# lines skip expansion"** — prompt lines starting with `#` bypass the LLM (chimera `components/_prompt_field.html.erb:16`). — Triage: untriaged

## Knobs / settings

- **Meter controls on generic 0–1 knobs** — −/+/segment-strip/typable value for denoise, trim etc. (chimera `runs/_meter_controls.html.erb`, `runs/_knob_field.html.erb:24–28`). Fenix: meters only on LoRA cells; number knobs are native inputs. — Triage: untriaged
- **Stepper for bare number knobs in inline chips** (chimera `runs/_stepper.html.erb`). — Triage: untriaged
- **Preset chips on the collapsed Settings fold** — server-declared knob bundles applied via `applyBundle`, highlight follows live values (chimera `components/_settings.html.erb:36–42`, `runs_helper.rb:1030`). — Triage: untriaged
- **Draft modifier chip** — resolution-driven speed toggle composing with presets (chimera `components/_settings.html.erb:43–61`). — Triage: untriaged
- **Grain auto-snap to resolution** — grain follows resolution until hand-set (chimera `run_form_controller.js:169–194`). Fenix has the grain knob, no snap. — Triage: untriaged
- **Live fold-summary repaint** — summary lines recompute client-side on every change (chimera `data-summary-spec`, `refreshSectionSummaries`). Fenix's summary is server-rendered only, stale until reload. — Triage: untriaged
- **Model/shape switching** — model select swaps the whole form server-side with carry/reset rules (chimera `components/_model_select.html.erb:13–28`, `run_form_controller.js switchShape`). Fenix: one-option select; the second-model moment is the designated revisit. — Triage: untriaged

## LoRAs / mix

- **Saved mixes** — mix select with sticky binding, mix load carrying loose entries, mix Gain meter, whole-mix Trim meter, non-removable members, mix trigger phrases (chimera `runs/_loras_section.html.erb:23–143`). Fenix: loose-only. — Triage: untriaged
- **"Remove all" loose cells** (chimera `runs/_loras_section.html.erb:163–166`). Fenix removes per-cell only. — Triage: untriaged
- **Trigger chips grouped by owning LoRA** — faint owner labels (chimera `runs/_loras_section.html.erb:112–137`, `runs_helper.rb:1594`). Fenix: flat phrase checkboxes. — Triage: untriaged
- **Live LoRA summary on collapsed fold** — "N active · Σ strength" (chimera `runs/_loras_section.html.erb:9–11`). Fenix declares no summary. — Triage: untriaged

## Rail / output

- **Card footer actions: TWEAK / COPY SETTINGS / OPEN, and Stop** — Stop confirms then destroys the record (chimera `runs/_card.html.erb:133–166`). — Triage: untriaged
- **Tweak flow + lineage** — `?tweak=` prefill, parent banner, lineage block with before→after diff and inline Rename (chimera `runs/_form.html.erb:51–59`, `runs/_lineage.html.erb`). — Triage: untriaged
- **Copy Settings** — `?from=` pours a run's settings into the form without lineage (chimera `runs/_card.html.erb:155–162`). — Triage: untriaged
- **Progress bar** — thin fill driven by box step events while running (chimera `runs/_card.html.erb:21–28`). — Triage: untriaged
- **Queued wait reason** — honest wait label on the queued card (chimera `queued_wait_text`, `runs_helper.rb:810`). Fenix: dashed tile + badge only. — Triage: untriaged
- **Re-run Same Knobs on failed card** — reposts the run's full recorded state (chimera `runs/_card.html.erb:88–125`). — Triage: untriaged
- **Star/Love per output + library** (chimera `runs/_star.html.erb`). — Triage: untriaged
- **Full detail show page** — every output at original size, pass grouping, negatives section, compare inset (chimera `runs/show.html.erb:14–103`). Fenix's lightbox shows the first attached final output only. — Triage: untriaged
- **Inputs fact table on show** — Prompt/Expand/Final Prompt/Seed/Size/Triggers/Mix/LoRAs with copy chips (chimera `runs/_inputs.html.erb`). Fenix's Facts lacks Final Prompt and copy chips. — Triage: untriaged
- **Pin as Defaults** — writes a run's knob values as the template's defaults (chimera `runs/show.html.erb:113–117`). — Triage: untriaged
- **Mechanics** — per-run node wiring page + workspace Mechanics link (chimera `runs/mechanics.html.erb`, `runs/_mechanics_node.html.erb`). — Triage: untriaged
- **Use-as chips** — USE AS INIT/INPAINT/REF/FINISH/UPSCALE/SWEEP/CHAT on outputs, plus lightbox "Use as Prompt" (chimera `runs/_card.html.erb`, `run_form_controller.js:215–224`). — Triage: untriaged
- **Run-id chip on every tile** — chimera stamps ids on queued/running/failed tiles too (chimera `runs/_strip_item.html.erb:39,59`); fenix shows ids only on done tiles. — Triage: untriaged

## Out of t2i scope (noted for completeness)

Image picker (preview box + radio pool + upload + paging/search), denoise relocation beside the image, source raw/processed toggle, mask editor, and the i2i/inpaint/edit/upscale/sweep workspaces with their delete controllers. i2i sits in the registry's deferred triage.

## At parity (reference)

Seed die/clear plus fenix's reuse-last, batch selector, enter guard, fold persistence, draft persistence (server-side draft — deliberate), LoRA picker (fenix's server-rendered tree is richer than chimera's client-built one), full-history lightbox walk (fenix spans all runs).