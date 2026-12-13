# Future Work, Priorities and Decisions

**Scope:** Unfinished gameplay, replay shadows, sequencing, API change control, and outstanding team decisions.  
**Status:** Mixed PARTIAL / DEFERRED / PROPOSED as labeled below.  
**Index:** [Documentation map](../README.md)

---

## Object Interactions

**Status:** PARTIAL — key collection and crate pushing/pulling are implemented; door activation, hazards, environmental effects, and full level progression remain future work.

Planned behaviors:

- Collect keys.
- Activate doors.
- Complete levels.
- Push or pull movable crates.
- Apply hazards and environmental effects.

These behaviors belong to the gameplay subsystem.

Chase should receive the resulting state or event, not independently decide whether an interaction succeeds.

## Gravity and Jumping

**Status:** PARTIAL — player gravity, jumping, and vertical collision are implemented; generalized movable-object gravity remains unfinished.

The current player physics package handles vertical movement during simulation ticks. Future physics work may extend runtime entities with object-specific velocities and other state.

The interface must support:

- Positions and velocities.
- Grounded state.
- Gravity and acceleration.
- Vertical collision.
- Jump commands.

Physics must operate on simulation ticks rather than graphical frame rate.

## Replay Shadows

**Status:** DEFERRED — architecture must support this feature now.

**Goal:** When the player restarts a level, a shadow may replay the player's previous actions alongside the new attempt.

### Required Architecture

- Record normalized gameplay commands associated with simulation ticks.
- Reset the entire runtime world to a known initial state.
- Recreate prior entities deterministically.
- Allow a shadow to follow recorded input on the same simulation timeline.
- Assign each shadow its own stable entity identity and state.
- Render shadows using the same render-object interface as other entities.
- Define how shadows interact with objects and the player.
- Support multiple replay tracks without requiring changes to renderer architecture.

### Important Constraint

Recording player inputs alone is only sufficient for deterministic replay when the simulation's initial state and all relevant external inputs and randomness are controlled.

A full replay design must define its treatment of randomness, entity updates, and simultaneous interactions.

---

## Development Sequence

The priorities below originate from the initial API plan.
Several gameplay components are now implemented, as
documented in Section 4A. Remaining work focuses on
integration, graphical PNG loading, platform verification,
and unfinished gameplay features.

**Document location:** Original "Section 4A" has moved to [Gameplay and Input](../api/GAMEPLAY_AND_INPUT.md), [Sprite Assets](../api/SPRITE_ASSETS.md), and [Rendering](../api/RENDERING.md).

### Priority 1 — Gameplay Runtime Foundation

**Owner:** Andres

- Define `Game_World` ownership and initialization.
- Separate static map data from mutable object state.
- Define entity identifiers and runtime instances.
- Expose complete read-only object snapshots.

### Priority 2 — Public Gameplay Facade

**Owner:** Andres

- Implement level loading through `Game_API`.
- Implement reset behavior.
- Implement shared commands and fixed-tick updates.
- Expose player, world, and status queries.

### Priority 3 — Rendering Asset Adapter

**Owner:** Chase  
**Status:** Done on December 13, 2026 (`Yarlib.PNG.Load`, `Sprite_Images`, `Sprite_Textures`, `Game_Renderer`; see [RENDERING.md](../api/RENDERING.md)).

- Establish file-based sprite loading.
- Implement name-based texture lookup.
- Define missing-asset fallback behavior.
- Draw renderer-neutral object snapshots.

### Priority 4 — Cross-Platform Verification

**Owner:** Jacob, coordinated with Chase and Andres

- Validate project configuration.
- Verify level/asset paths.
- Test the agreed API on Windows and macOS.

### Priority 5 — Gameplay Expansion

**Owner:** Andres

- Add gameplay interactions.
- Implement movable entities.
- Add gravity and jumping.
- Implement deterministic replay and shadows.

Priorities may overlap between team members. No change in ownership is implied without team agreement.

---

## Stability and Versioning

Version `0.1.0` is a draft integration contract.

Before an API is marked stable:

1. Confirm the exact Ada package and declaration.
2. Confirm ownership.
3. Confirm dependencies and error behavior.
4. Implement the API.
5. Add automated tests.
6. Verify integration with the consuming subsystem.
7. Record the version in which the API became available.

Changes to public package declarations must be communicated before either subsystem begins relying on the updated contract.

## Outstanding Decisions

The following require resolution before implementation:

1. Where shared input commands and rendering snapshots should be declared.
2. Whether `Game_API` owns one world or supports multiple independent worlds.
3. Entity collection capacity, allocation strategy, and object lifetime.
4. Coordinate units for future sub-tile movement.
5. Whether events are consumed or persist in a read-only event history.
6. Input command ordering and handling when multiple commands occur in one tick.
7. Runtime behavior of overlapping entities and moving solid objects.
8. Renderer texture cache ownership and replacement rules. **Decided December 13, 2026:** `Sprite_Textures` owns the cache. A sprite is loaded once per run, so replaced artwork appears at the next start.
9. Portable asset-root and path-resolution conventions. **Decided December 13, 2026:** the demo finds the repository root from any starting folder (`Game_Paths`); level and sprite paths stay relative to that root.
10. Shadow interactions and deterministic replay semantics.

## Next Review

The next version of this document should replace the proposed gameplay type placeholders with compilable Ada package declarations.

**Clarification:** In the original consolidated contract, "this document" meant the proposed API contract; future revisions belong in [Proposed Game_API Facade](PROPOSED_GAME_API.md).

Before implementing the rendering integration, Chase and Andres should agree on the minimum shared interface needed to:

- Load a game world.
- Supply normalized inputs.
- Advance gameplay.
- Retrieve renderable objects.
- Register and draw assets.

This will minimize duplicated logic, integration conflicts, and unnecessary changes to the renderer.

---

[Integration architecture](ARCHITECTURE.md) · [Testing and acceptance](../TESTING.md)
