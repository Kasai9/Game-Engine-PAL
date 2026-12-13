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

## Latest observed local result — December 13, 2026 (graphical integration)

Run on Windows 11 with Alire 2.1.1, GNAT 16.1.0 and SDL3 3.4.16, from the
repository root, after the graphical frontend, the PNG decoder, and the
sprite loading were added.

| Verification | Observed outcome |
|---|---|
| Game project build (18 programs) | PASS |
| 14 game test programs (the 12 existing plus `test_screen_layout` and `test_sprite_images`) | PASS, no failures: `test_player_logic` 17, `test_level_data` 18, `frame_loop_test` 7, `test_game_world` 34, `test_game_interactions` 16, `test_game_actions` 47, `test_player_physics` 18, `test_game_commands` 18, `test_game_simulation` 29, `test_game_render_view` 31, `test_sprite_assets` 20, `test_screen_layout` 18, `test_sprite_images` 27 checks; `test_prefabs` prints a listing |
| `test_screen_layout` | PASS — 18 checks: tile size, camera, gliding |
| `test_sprite_images` | PASS — 27 checks: averaging, transparency, small artwork, and all 13 production PNGs decode |
| Library tests (`tests/library`) | PASS — 121 checks, 0 failures. 67 are new: the PNG decoder |
| PNG decoder fixtures | 24 files from an independent encoder (Windows WPF) covering every colour type and bit depth, interlacing, colour keys, palette alpha, and all five filters; 4 corrupt files are rejected. Breaking one expected value makes 4 decode tests fail, so the comparison is real. |
| Engine tests (`tests/engine`) | PASS; 8 items remain `TODO` (escape milestone 1), as before |
| Graphical demo, 7 scripted scenarios (`tests/game/scripts/check_window_demo.ps1`) | PASS |
| Graphical demo, real-time run with real key presses | PASS — 12 gameplay ticks per second, about 140 frames per second, clean exit |
| Replacing placeholders with 1024², 512², 256², 200² and 16² artwork of different PNG types | PASS — drawn correctly, transparency kept, pixel art sharp |
| Raspberry Pi, macOS | NOT VERIFIED |

The seven scripted scenarios run the real simulation on `menu.txt` and
check the player's final cell and the collected count:

| Scenario | Script | Expected and observed |
|---|---|---|
| Walk right six ticks | `d+1,d-31` | (9,5) |
| Walk left into the wall | `a+1,a-40` | (2,5) |
| The crate blocks the player | `d+1,d-200` | (10,5) |
| Push the crate to the wall | `e+1,d+1,d-250,e-250` | (18,5), crate at column 19 |
| Jump rises to the ceiling | `space+1` | (3,2) after two ticks |
| Jump lands back on the floor | `space+1` | (3,5) |
| Jump under the key collects it | `d+1,d-31,space+36,space-37` | (9,5), 1 item collected |

Not run as part of this result: `pal test all` itself (it needs Python 3 for
the PNG verifier, which this machine does not have), so each executable was
run directly instead, and no claim is made about the Python verifier; and
GNATprove on the new code, which is not SPARK.

**Found while testing:** `Bedrock.Buffers.Width` and `Height` raise
`Constraint_Error` for an image exactly one pixel wide or tall, because the
function converts a discriminant of 0 to `Positive`. The new code reads the
discriminants directly and never fails on such an image; the library
function itself is unchanged.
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
- PNG display and texture decoding in Chase's graphical renderer: NOT YET INTEGRATED at the time of that run (integrated December 13, 2026, see above).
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
