# Game Engine PAL — Gameplay Validation Checklist

Project: Game Engine PAL
Team: M13

## Test environment

Development testing has been performed on Windows using
PowerShell, Ada, Alire, and the PAL project commands.

These results do not establish successful execution on
a Raspberry Pi.

## Test commands

Open PowerShell at the repository root.

Build the game project:

    pal build game

Run the game executables individually from the repository root:

    .\game\bin\test_player_logic.exe
    .\game\bin\test_prefabs.exe
    .\game\bin\test_level_data.exe
    .\game\bin\frame_loop_test.exe
    .\game\bin\test_game_world.exe
    .\game\bin\test_game_interactions.exe
    .\game\bin\test_game_actions.exe
    .\game\bin\test_player_physics.exe
    .\game\bin\test_game_commands.exe
    .\game\bin\test_game_simulation.exe
    .\game\bin\test_game_render_view.exe
    .\game\bin\test_sprite_assets.exe
    .\game\bin\test_screen_layout.exe
    .\game\bin\test_sprite_images.exe

Check the graphical demo end to end (opens a window for each scenario):

    .\tests\game\scripts\check_window_demo.ps1

Validate the generated PNG test fixtures:

    py -3 -B .\tests\game\scripts\verify_sprite_pngs.py

Regenerate only missing production asset files from the repository root:

    .\game\bin\generate_default_sprites.exe

The generator preserves existing production artwork during ordinary sequential use.
The separate automated PNG fixtures live under tests/output/game/sprite_assets/.

Run the complete first-party test command:

    pal test all

pal test all builds and runs all 14 noninteractive PAL Ada tests, then the
Python 3 PNG verifier, followed by the library and engine test crates. The
sprite Ada test creates fixtures before Python reads them. Windows uses
py -3 with a Python 3 fallback; macOS/Linux uses python3. Missing Python,
missing executables, nonzero exits, or reported failures fail the command.
No interactive demo or production asset generator is executed.

Sources: tests/game/unit/, tests/game/scripts/, tests/library/src/, and
tests/engine/src/. Game executables remain in game/bin/. The sprite sandbox
is tests/output/game/sprite_assets/, containing nested game/assets/sprites/.
Library and engine replay/scene fixtures use tests/output/library/ and
tests/output/engine/. All tests/output/ contents are generated and ignored.

The following results predate this reorganization. Rebuild and rerun the
complete suite before claiming validation of the consolidated layout.

## Most recent validated results

The latest supplied Windows build and test results
confirmed the following:

| Verification | Latest observed outcome |
| --- | --- |
| Full game project build | PASS — no compilation errors |
| Render-view regression | PASS — 31 checks |
| Game-world regression | PASS — 34 checks |
| Sprite asset Ada runtime test | PASS — 20 checks |
| PNG decoder and pixel verification (Python) | PASS — 9 checks |
| PNG format, border, label, and wrapped names | PASS |
| Existing custom PNG preservation and shared reuse | PASS |
| Permanent default sprites | PASS — 13 generated in game/assets/sprites/ |
| Repeated production generator run | PASS — 13 existing, 0 overwritten, 0 failed |
| `git diff --check` | PASS — no whitespace errors reported |
| Graphical texture loading and PNG rendering | PASS — see the December 13 result in docs/TESTING.md |
| Raspberry Pi execution | NOT YET VERIFIED |

Earlier development logs also recorded passing tests
for game commands, actions, interactions, simulation,
and player physics. The full suite must be rerun
before the final source commit.

Compilation does not establish that PNG files are
correctly generated, decoded, or drawn.

## Final regression checklist

- [ ] Game project builds without compilation errors.
- [ ] Player logic tests pass.
- [ ] Game world tests pass.
- [ ] Interaction tests pass.
- [ ] Game action tests pass.
- [ ] Player physics tests pass.
- [ ] Game command tests pass.
- [ ] Game simulation tests pass.
- [ ] Game render-view tests pass.
- [ ] Complete first-party pal test all suite passes.
- [ ] Results are retained for team review.
- [ ] No unexpected changes to teammate-owned files.
- [ ] Relevant changes are reviewed before merging.

## Gameplay-specific validation

- [ ] Player spawn comes from the loaded map.
- [ ] Movement respects solid world objects.
- [ ] Opposing horizontal commands cancel.
- [ ] Jump starts from grounded state.
- [ ] A second midair jump is rejected.
- [ ] Gravity returns the player to supported ground.
- [ ] Pushing updates player and object positions.
- [ ] Pulling updates player and object positions.
- [ ] Collected items do not count twice.
- [ ] World reset restores entity state.
- [ ] Simulation tick counter updates correctly.
- [ ] Simulation initialization resets counters.
- [ ] Hidden entities are excluded from drawing.
- [ ] Inactive entities are excluded from drawing.
- [ ] The static player spawn marker is not drawn
      as a second player.
- [ ] Moving entities appear at their current positions
      in the rendering view.

## Sprite asset validation — verified / outstanding

- [x] Valid sprite keys resolve to correct file paths.
- [x] Invalid or empty keys are rejected safely.
- [x] Missing PNGs are created successfully.
- [x] Generated PNGs have 128x128 dimensions.
- [x] Generated PNGs have an opaque magenta background.
- [x] Generated PNGs have the required black border.
- [x] Generated PNGs show centered missing-sprite text.
- [x] Long valid sprite names generate additional label rows (verified).
- [ ] Long sprite-name legibility manually approved at intended display size.
- [x] Existing PNGs are not overwritten.
- [x] Repeated requests reuse the same file.
- [x] Different entities sharing one sprite reuse one asset.
- [x] Different entity sprite states resolve independently.
- [x] Non-drawable objects do not request assets.
- [x] PNG files can be opened in an ordinary image editor.
- [x] Generated PNGs decode using the independent verification script.
- [x] PNG decoding and texture rendering are verified
      in the graphical backend.

## Permanent asset generation — verified

- [x] All 11 nonempty registered prefab default sprite PNGs were generated.
- [x] Two additional visual-state PNGs, switch_on and switch_off, were generated.
- [x] Generated files are under game/assets/sprites/, not game/obj/.
- [x] A repeated generation run preserved all 13 files.
- [ ] The final Git commit includes all 13 production PNGs and the generator.

## Integration validation (December 13, 2026)

- [x] The graphical frontend loads the actual level
      rather than its own hardcoded rectangles.
- [x] The graphical frontend uses Game_Simulation.Tick
      as its authoritative gameplay update.
- [x] Graphical movement and collision follow the same
      world-state rules as the gameplay implementation.
- [x] No duplicate collision or movement logic exists
      in the renderer.
- [x] Updating gameplay logic changes graphical behavior
      without corresponding gameplay rewrites in
      Chase's rendering layer.

- [x] Chase's renderer reads Game_Render_View correctly.
- [x] Grid coordinates map correctly to screen positions.
- [x] Sprite names resolve to actual graphics assets.
- [x] The graphical frame loop calls Game_Simulation.Tick
      at the intended fixed simulation frequency.
- [x] Input press and release events update Input_State.
- [x] Jump events are generated once per intended press.
- [x] Movement behaves correctly under real-time input.
- [x] Player motion is visible in the graphical window.
- [x] Object movement is visible in the graphical window.
- [x] Collectibles disappear after collection.
- [x] Rendering does not modify gameplay state.
- [ ] Raspberry Pi build is validated.
- [ ] Raspberry Pi runtime input is validated.
- [ ] Raspberry Pi display output is validated.
- [ ] Physical controller mapping is validated.

Verified on Windows by the scripted scenarios in `tests/game/scripts/check_window_demo.ps1` and a real-time run with real key presses. Unchecked items remain unverified and are not evidence of failure.
They indicate work that has not yet been verified.

## Compiler warnings

Development builds reported nonfatal Ada warnings,
including unused values, redundant imports, and
older aggregate syntax.

These warnings did not prevent the most recent successful
build. They should be reviewed separately before final
delivery rather than silently changing working code.

## Test evidence

For each final validation run, record:

Date:
Machine/platform:
Git branch:
Git commit:
Build result:
Unit-test results:
Regression-test results:
Known warnings:
Issues discovered:
Person performing validation:

## Acceptance criteria

The gameplay subsystem can be accepted for integration
when its current test suite passes and the public
interfaces are available to the integration owners.

The overall project requires separate rendering,
hardware, and complete-game acceptance testing.
