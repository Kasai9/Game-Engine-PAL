# Gameplay, Input and Simulation

**Scope:** Current input commands, movement/action helpers, physics, and the authoritative simulation tick.  
**Status:** Implemented and unit-tested; used by the graphical frontend (verified December 13, 2026).  
**Index:** [Documentation map](../README.md)

---

## Current Integration Interfaces — December 9, 2026

The following packages exist in the local development working tree.
The gameplay and rendering-view changes have compiled and passed
their respective regression tests. The PNG asset manager has created
real 128x128 PNG files. Ada runtime tests and independent PNG decoding,
CRC, pixel, and artwork-preservation checks have passed on Windows.
Graphical PNG display through the renderer was integrated on December 13, 2026 (see [RENDERING.md](RENDERING.md)).

This section describes functioning interfaces. The proposed
`Game_API` facade in Part II is still a future design and must
not be mistaken for an implemented Ada package.

**Document location:** The original "Part II" is now [Proposed Game_API Facade](../integration/PROPOSED_GAME_API.md).

### Current gameplay integration

| Package | Location | Role |
|---|---|---|
| `Level_Data` | `game/src/levels/` | Load external ASCII maps and resolve level symbols |
| `Prefab_Registry` | `game/src/prefabs/` | Define reusable object types and default properties |
| `Game_World` | `game/src/world/` | Store independent runtime entities, collisions, visibility, and sprite overrides |
| `Player_Logic` | `game/src/player/` | Spawn and move the player |
| `Game_Actions` | `game/src/world/` | Apply player movement, crate pushing, and pulling |
| `Game_Interactions` | `game/src/world/` | Handle collectible interactions |
| `Player_Physics` | `game/src/player/` | Apply player jumping, gravity, and vertical collision |
| `Game_Commands` | `game/src/player/` | Represent input independently of a keyboard or controller |
| `Game_Simulation` | `game/src/loop/` | Advance gameplay by one simulation tick |
| `Game_Render_View` | `game/src/loop/` | Expose renderable objects and resolve their visual assets |

`Game_Commands.Input_State` contains `Left_Held`,
`Right_Held`, `Jump_Pressed`, and `Action_Held`.

The existing simulation interface is:

```ada
Game_Simulation.Initialize (State, World, Player);

Collected := Game_Simulation.Tick
  (State, World, Player, Input);
```

`Game_Simulation.Tick` is the gameplay update entrypoint for
the graphical integration. The frame loop must call it at
scheduled fixed simulation steps.

## Additional implemented public calls

These declarations are from the current public Ada package specifications, and complement the older detailed contract's `Player_Logic` and `Game_World` sections. Exact parameter modes and types are in the linked source files.

### Input — `game/src/player/game_commands.ads`

- `Game_Commands.Input_State` holds `Left_Held`, `Right_Held`, `Jump_Pressed`, and `Action_Held`.
- `Build_Command(Input) return Game_Command` derives movement (-1, 0, +1), one-shot jump, and held action.
- `Consume_Jump(Input)` clears a jump request while retaining held controls.
- `Clear(Input)` releases all controls and pending requests.

### Player state — `game/src/player/player_logic.ads`

- `Spawn(Player, World)` initializes the player at the level's spawn location.
- `Move(Player, Delta_X, World)` uses current runtime collisions.
- `Move(Player, Delta_X, Level)` uses the original static map (compatibility).
- `Move(Player, Delta_X)` is the old fixed-boundary prototype (do not use for new levels).

### Interactions — `game/src/world/game_actions.ads` and `game_interactions.ads`

- `Game_Actions.Move_Player(World, Player, Delta_X) return Natural`: moves and returns count of collected items.
- `Game_Actions.Push_Object(World, Player, Direction) return Boolean`: pushes a movable/pushable adjacent object left or right.
- `Game_Actions.Pull_Object(World, Player, Direction) return Boolean`: pulls a movable/pullable adjacent object; `Direction` is the player's movement direction.
- `Game_Interactions.Collect_At(World, X, Y) return Natural`: deactivates and hides collected items at a position.

### Physics — `game/src/player/player_physics.ads`

- `Physics_State` stores `Vertical_Velocity` and `Grounded`.
- `Initialize(Physics, Player, World)`: resets physics for a starting position.
- `Jump(Physics, Player, World) return Boolean`: begins a jump only when grounded.
- `Step(Physics, Player, World)`: advances vertical physics by one simulation tick, checking solid collisions.
- Current constants are `Gravity_Acceleration = 1`, `Maximum_Fall_Speed = 3`, `Jump_Impulse = -4` (grid cells per tick).

### Simulation — `game/src/loop/game_simulation.ads`

- `Simulation_State` contains `Physics`, `Collected_Total`, and `Tick_Count`.
- `Initialize(State, World, Player)` resets simulation counters and initializes physics.
- `Tick(State, World, Player, Input) return Natural` executes exactly one movement/action/physics/collection update, returns pickups for that tick, and consumes `Input.Jump_Pressed`.

**Integration rule:** Build one input state, advance `Game_Simulation.Tick` on each scheduled fixed step, then query `Game_Render_View`. `game/demos/window_demo.adb` does exactly this: `Game_Controls.Fill` builds the input state and `Game_Simulation.Tick` runs every fifth step of the 60-step loop (12 ticks per second). See [rendering details](RENDERING.md) and the existing [team integration handoff](../../game/docs/GAMEPLAY_INTEGRATION_HANDOFF.md).

## Related documentation

- [Player and level file contract](PLAYER_AND_LEVELS.md)
- [Runtime entity state](PREFABS_AND_WORLD.md)
- [Integration sequence](../integration/ARCHITECTURE.md)
- [Short API reference](../API.md)
