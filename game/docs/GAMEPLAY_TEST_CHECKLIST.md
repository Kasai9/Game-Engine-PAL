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

Run all additional gameplay executables:

    .\game\bin\test_player_logic.exe
    .\game\bin\test_game_world.exe
    .\game\bin\test_game_interactions.exe
    .\game\bin\test_game_actions.exe
    .\game\bin\test_player_physics.exe
    .\game\bin\test_game_commands.exe
    .\game\bin\test_game_simulation.exe
    .\game\bin\test_game_render_view.exe

Run the original project test command:

    pal test all

The original pal test all command runs the existing
baseline suite. Do not assume it automatically executes
every newer gameplay test.

## Most recent validated results

The development terminal output supplied during Steps
43 through 45 confirmed the following:

| Test | Latest observed outcome |
| --- | --- |
| Game project build | PASS |
| Game commands | 18 checks passed |
| Player physics | 18 checks passed |
| Game actions | 45 checks passed |
| Game interactions | 16 checks passed |
| Game simulation | 29 checks passed |
| Game render view | 24 checks passed |
| Original pal test all suite | PASS |

These are historical observations from development logs.
They should be rerun against the final repository state
before integration or submission.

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
- [ ] Original pal test all suite passes.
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

## Integration validation still required

- [ ] Chase's renderer reads Game_Render_View correctly.
- [ ] Grid coordinates map correctly to screen positions.
- [ ] Sprite names resolve to actual graphics assets.
- [ ] The graphical frame loop calls Game_Simulation.Tick
      at the intended fixed simulation frequency.
- [ ] Input press and release events update Input_State.
- [ ] Jump events are generated once per intended press.
- [ ] Movement behaves correctly under real-time input.
- [ ] Player motion is visible in the graphical window.
- [ ] Object movement is visible in the graphical window.
- [ ] Collectibles disappear after collection.
- [ ] Rendering does not modify gameplay state.
- [ ] Raspberry Pi build is validated.
- [ ] Raspberry Pi runtime input is validated.
- [ ] Raspberry Pi display output is validated.
- [ ] Physical controller mapping is validated.

Unchecked integration items are not evidence of failure.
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
