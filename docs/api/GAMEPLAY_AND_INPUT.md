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
`Right_Held`, `Action_Held`, `Jump_Pressed`, `Shadow_Pressed`, `Restart_Pressed` and `Interact_Pressed`.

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

- `Game_Controls.Fill` delivers held movement/action and latched action edges. `Input_Bindings` supplies the gameplay and settings maps.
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

- `Physics_State.Vertical_Velocity` is signed integer subcells per tick. Negative values rise. The top of the one-tile player is `Vertical_Offset` subcells below the top of grid row `Player.Y`.
- `Initialize(Physics, Player, World)`: resets physics for a starting position.
- `Jump(Physics, Player, World) return Boolean`: begins a jump only when grounded.
- `Step(Physics, Player, World)`: advances vertical physics by one simulation tick, checking solid collisions.
- Each tile contains 256 subcells. A jump sets velocity to −258 subcells/tick. Each tick adds 52 subcells/tick² of gravity, caps the fall at 384 subcells/tick, then applies the resulting velocity.
- From level ground, the player rises 206, 360, 462, then 512 subcells above the starting position in the first four ticks. The player lands on tick 9, or 0.75 seconds at 12 Hz. Solid contacts align the player to a tile edge and clear vertical velocity.
- The graphical snapshot reads `Physics.Vertical_Offset` directly from the simulation alongside the tile coordinates. The renderer interpolates that position for both the actor and camera.

### Simulation — `game/src/loop/game_simulation.ads`

- `Initialize(State, World, Player)` resets counters, physics and held-direction timing and reads the walking intervals from the loaded world.
- Set `State.Walk_Ticks_Per_Cell := 2` after initialization for a slower cadence. A new direction moves immediately, then attempts a walk, push or pull every second tick while held. Opposing directions cancel. Jump and gravity advance on every tick at either cadence.
- `Tick(State, World, Player, Input) return Natural` executes exactly one movement/action/physics/collection update, returns pickups for that tick, and consumes `Input.Jump_Pressed`.
- Each tick checks the player's full one-tile body at the start, after a horizontal step, and as its top or bottom edge crosses a new row. Switches, crate occupancy, gates and pickups update in travel order. A closing gate waits for its doorway to clear.
- Spikes end the tick, rewind every saved shadow and start a fresh live attempt. Space seals the live recording and rewinds while slots are available. R resets the world and discards all recordings.
- `Shadow_Replay` records tick zero and up to 3,600 subsequent poses per attempt. All tracks together use at most 65,536 samples. Completed or truncated tracks hold their last pose. Shadows operate switches and provide one-way platforms. Their recorded positions remain authoritative through changed gates. The live player controls crates and collects keys.
- Contacts with optional message regions use the live player's swept footprint. Message fades advance once per gameplay tick. The settings overlay freezes physics, recording, replay and message fades.

**Integration rule:** Build one input state, advance `Game_Simulation.Tick` on each scheduled fixed step, then query `Game_Render_View`. `game/demos/window_demo.adb` does exactly this: `Game_Controls.Fill` builds the input state and `Game_Simulation.Tick` runs every fifth step of the 60-step loop (12 ticks per second). See [rendering details](RENDERING.md) and the existing [team integration handoff](../../game/docs/GAMEPLAY_INTEGRATION_HANDOFF.md).

## Related documentation

- [Player and level file contract](PLAYER_AND_LEVELS.md)
- [Runtime entity state](PREFABS_AND_WORLD.md)
- [Integration sequence](../integration/ARCHITECTURE.md)
- [Short API reference](../API.md)
