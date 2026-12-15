# pocketlog_core

Shared logic and data for the PocketLog hobby suite: PocketLog (the hub) and the standalone apps
(PocketLog Fit first). One copy of the fitness rules, so a fix lands everywhere.
Design and phases: `docs/DESIGN.md` in the PocketLog Fit project.

## Contents

| Area | Files |
|---|---|
| Sync contract | `scripts/activity_pack.gd` (PocketLog activity pack v1), `scripts/record_id.gd` (UUID ids) |
| Logging + XP | `workout_journal.gd`, `progression_service.gd` |
| Exercises | `exercise_catalog_service.gd`, `exercise_catalog_expansion.gd`, `exercise_id_redirects.gd`, `rings_anatomy_profiles.gd`, `barbell_anatomy_profiles.gd`, `data/exercise_catalog.json` |
| Skill trees | `skill_tree_catalog.gd`, `data/hobby_skill_trees.json` |
| Training numbers | `strength_tier_service.gd`, `training_load_service.gd`, `training_analysis_service.gd`, `workout_block_service.gd`, `workout_calculators.gd`, `cardio_session_service.gd`, `cardio_insights_service.gd` |
| Look | `design_tokens.gd` |
| Tests | `tests/*_smoke_test.gd` (run by the host project's `tools/run_smoke_tests.*`) |

## Rules

- Logic only: no scenes, no UI, no autoloads. Everything is `static` or a plain `RefCounted`.
- Reference files as `res://addons/pocketlog_core/...`; never reach back into the host project.
- Sessions that can sync get `PocketRecordId.new_id()` and an `updated_at_unix` on every change.
- Apps sync logs, not XP: `PocketActivityPack.import_pack` rescores every set with
  `progression_service.gd`, then the host calls `rebuild_derived_progress`.
- Changing a formula changes XP in every app: add a test next to the change.

## Status

Phase 1: lives inside the PocketLog repo at `addons/pocketlog_core/`. It moves to its own repo
(used as a git submodule by PocketLog and PocketLog Fit) when Fit's project is created (phase 2).
