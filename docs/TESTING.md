# Game Engine PAL — Error Handling and Testing

**Scope:** Technical error policy, acceptance targets, and observed test evidence.  
**Index:** [Documentation map](README.md)

## Latest observed local result — December 10, 2026

The user ran `.\scripts\pal.ps1 test all` after consolidating test sources under top-level `tests/`. The supplied terminal output reported:

- **PASS:** all 12 PAL game and frame-loop executables.
- **PASS:** independent PNG file decoding/pixel validator (9 checks).
- **PASS:** YARLib library build and active tests.
- **PASS:** YARLib engine build and active tests.
- **NOT EXECUTED:** 8 engine suite items explicitly reported `TODO` (Escape milestone 1); no claim of completeness is made for these features.
- **Still pending:** Graphical rendering integration of the game's PNG assets and Raspberry Pi runtime verification.

This does not establish that the graphical frontend implements the game simulation; the current graphical demo remains a separate prototype. See [rendering limitations](api/RENDERING.md).

## Regression command (repository root)

```powershell
.\scripts\pal.ps1 test all
```

Tests are in `tests/game/unit/`, `tests/game/scripts/`, `tests/library/`, and `tests/engine/`. Generated PNG fixtures live under Git-ignored `tests/output/game/sprite_assets/`. Permanent production sprite PNGs are in `game/assets/sprites/`.

## Historical pre-consolidation verification

The following original source section is retained for traceability. Its status statement refers to the December 9 run, prior to the December 10 consolidated runner verification above.

### Verification status

Recorded results below predate test-directory consolidation. The moved
layout and expanded PAL runner have not yet been rebuilt or tested.

- Game project build: PASS on Windows (including the default asset generator).
- `test_game_render_view.exe`: 31 checks passed.
- `test_game_world.exe`: 34 checks passed.
- `test_sprite_assets.exe`: 20 runtime checks passed.
- `verify_sprite_pngs.py`: 9 PNG/pixel checks passed, including file decoding and integrity checks.
- Permanent sprite generation: 13 files created; second run reused all 13 without overwriting.
- `git diff --check`: No whitespace errors reported.
- PNG display and texture decoding in Chase's graphical renderer: NOT YET INTEGRATED.
- Raspberry Pi runtime: NOT YET VERIFIED.

---

## Error-Handling Policy

All new public APIs must specify:

- Valid parameter ranges.
- Whether failure is reported by a return value, output parameter, or exception.
- Whether a failed operation changes state.
- How missing files are reported.
- How invalid entity IDs are handled.
- Whether failures are recoverable.

Do not use silent exception handling that hides invalid game state.

## Acceptance Tests

### Existing Gameplay

- Load valid `menu.txt`.
- Reject malformed maps and legends.
- Confirm map dimensions.
- Resolve prefab names.
- Block player movement at solid tiles.
- Prevent movement beyond map boundaries.
- Preserve the original prototype tests.

### Rendering Integration

- Open and close a window successfully.
- Draw the full data-driven level.
- Render every visible entity in the correct grid cell.
- Move the player using the gameplay API.
- Confirm movement is blocked by solid obstacles.
- Display a fallback for unavailable sprites.
- Render a newly added prefab without object-specific renderer changes.

### Runtime Architecture

- Create multiple independent instances of the same prefab.
- Update one entity without modifying other instances.
- Remove or modify runtime entities without changing the static map.
- Reset all runtime entities and player state.
- Preserve stable state across rendering-frame differences.

### Replay Preparation

- Run the same initial state and input sequence twice.
- Confirm both executions produce the same world state.
- Reset and replay without retaining unintended mutable state.

### Cross-Platform

- Build on Windows.
- Build on macOS.
- Load level and sprite assets on both platforms.
- Confirm the same game commands produce equivalent gameplay outcomes.

Tests listed here are acceptance targets, not claims that all tests currently pass.

---

## Related documents

- [Short API reference](API.md)
- [Game tests checklist](../game/docs/GAMEPLAY_TEST_CHECKLIST.md)
- [Integration plan](integration/ARCHITECTURE.md)
