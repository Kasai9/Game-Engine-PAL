# Player Logic and Level Files

**Scope:** Player_Logic, Level_Data, map format and validation.  
**Status:** Implemented APIs (with compatibility limitations).  
**Index:** [Documentation map](../README.md)

---

## Player_Logic

**Source:** `game/src/player/player_logic.ads`
**Status:** IMPLEMENTED

### Player_State

```ada
type Player_State is record
   X : Integer := 0;
   Y : Integer := 0;
end record;
```

Represents a player's position on the map.

- `X`: Horizontal grid coordinate.
- `Y`: Vertical grid coordinate.
- The level-aware movement procedure expects one-based coordinates.
- This record does not yet include velocity, health, animation, or entity identity.

### Move — Original Prototype

```ada
procedure Move
  (Player  : in out Player_State;
   Delta_X : Integer);
```

**Status:** IMPLEMENTED — compatibility API.

Moves a player within the original hardcoded horizontal boundaries:

```ada
Left_Wall  : constant Integer := 0;
Right_Wall : constant Integer := 10;
```

The move is applied only when the destination lies strictly between these boundaries.

This overload does not inspect level files or prefabs.

**Use:** Existing prototype and Chase's `window_demo.adb`.

**Do not use for new data-driven levels.**

### Move — Level-Aware

```ada
procedure Move
  (Player  : in out Player_State;
   Delta_X : Integer;
   Level   : Level_Data.Level_Map);
```

**Status:** IMPLEMENTED.

**Parameters:**

| Parameter | Direction | Meaning |
|---|---|---|
| `Player` | in out | Current player position; updated after successful movement |
| `Delta_X` | in | Signed horizontal movement in grid cells |
| `Level` | in | Loaded map used for collision checks |

**Behavior:**

- A positive `Delta_X` moves right.
- A negative `Delta_X` moves left.
- Zero produces no movement.
- Movement checks one cell at a time.
- `Solid` prefabs block movement.
- Map boundaries block movement.
- Movement stops at the first blocked cell.
- `None`, `Trigger`, and `Hazard` do not currently block movement.
- Invalid level dimensions or invalid starting player coordinates cause an early return without movement.

**Current limitations:**

- Horizontal movement only.
- Collision uses static level cells.
- Object pushing is not implemented.
- Trigger effects are not implemented.
- Gravity and jumping are not implemented.
- No collision-result or gameplay-event value is returned.

**Example:**

```ada
Player_Logic.Move (Player, 1, Level);
```

---

## Level_Data

**Source:** `game/src/levels/level_data.ads`
**Status:** IMPLEMENTED

### Load

```ada
procedure Load
  (File_Name : String;
   Level     : out Level_Map;
   Success   : out Boolean;
   Error     : out Ada.Strings.Unbounded.Unbounded_String);
```

Loads and validates an ASCII level file.

**Parameters:**

| Parameter | Direction | Meaning |
|---|---|---|
| `File_Name` | in | Path to level text file |
| `Level` | out | Loaded map or reset map on failure |
| `Success` | out | True when the load succeeds |
| `Error` | out | Diagnostic description when loading fails |

**Required file structure:**

```text
[MAP]
#####
# S #
=====
[/MAP]

[LEGEND]
# = BRICK_WALL
S = PLAYER_SPAWN
= = GROUND
[/LEGEND]
```

**Validation:**

- Maximum width: 128 columns.
- Maximum height: 64 rows.
- Width is the length of the longest map row, including leading and trailing spaces.
- Every line between the map markers counts as a row. Short rows are padded on the right with spaces, and blank rows stay in place.
- A map must contain at least one non-space character.
- Every non-space map symbol must be declared in the legend.
- Duplicate legend symbols are rejected.
- Unknown prefab names are rejected.
- Exactly one player spawn is required.
- Required sections and closing markers must be present.

**Failure behavior:**

- `Success` becomes `False`.
- The output `Level` resets to its default empty state.
- `Error` receives a diagnostic string.

Level file paths are currently relative to the process's working directory when a relative path is supplied. A cross-platform resource-location policy is still required.

`game/levels/menu.txt` is the editable playground. The historical 20×6 level and its legend are in `tests/game/fixtures/reference_menu.txt` for coordinate-based tests.

### Optional puzzle sections

After `[/LEGEND]`, each of the following sections can appear once, in any order. Coordinates are one-based and must contain the matching prefab. A switch or gate needs a legend entry but can omit its configuration entry entirely.

```text
[SWITCHES]
1 = (3,5), TOGGLE, 0
2 = (12,5), HOLD, 0
[/SWITCHES]
[DOORS]
10 = (7,5), OR(1)
11 = (14,5), AND(1,2)
[/DOORS]
[SETTINGS]
WALK_TICKS_PER_CELL = 1
WATER_WALK_TICKS_PER_CELL = 2
SHADOW_LIMIT = 2
[/SETTINGS]
```

Use uppercase keywords and decimal integers. Switch and door IDs are positive and unique within their respective sections. Each configuration coordinate may appear once. A door requires one or more distinct switch IDs in `AND(...)`, `OR(...)`, or `NOR(...)`. Forward references are valid. Unknown IDs, names, duplicate assignments, and malformed values produce loader errors with a line number.

- `TOGGLE` flips on entry, `HOLD` follows occupancy, and `ONCE` stays on after its first contact. The final switch value is 0 (off) or 1 (on) at load and reset. A HOLD switch samples its current occupants on the first tick. The player and active wooden crates can occupy switches.
- An unconfigured `SWITCH` is an initially off toggle. An unconfigured `GATE_DOOR` opens while any unconfigured switch in this world is on. A configured gate reads only its listed inputs.
- The two walking settings specify positive repeat intervals in simulation ticks. The defaults above give half-speed walking in water. `SHADOW_LIMIT` defaults to two. An explicit zero disables recording.

A playable example with a toggle gate, crate-operated HOLD gate, water, key, and both spike placements is in [configured_puzzle.txt](../../tests/game/fixtures/configured_puzzle.txt).

### Settings terminals and message regions

Map any unused legend character to `SETTINGS_TERMINAL`. It occupies a passable cell and responds to the interaction key on that cell or one cell orthogonally adjacent. The settings fixture uses `@`. The menu shows the level's remaining shadow slots. Interactive sessions store bindings and the theme in `GameEnginePAL/controls.cfg` under the user's configuration directory. Scripted frame-limited runs use defaults.

The optional `[MESSAGES]` section defines invisible rectangles using inclusive one-based coordinates. Each entry gives the two corners, a fade duration of 0 to 120 simulation ticks, and a caption up to 60 characters.

```text
[MESSAGES]
(3,2,4,3), 2 = FIND THE SWITCH
(5,3,5,3), 0 = GATE OPEN
(6,3,6,3), 3 =
[/MESSAGES]
```

Entering a region replaces the caption. An empty caption fades the previous text out. Leaving a region keeps the caption on screen. Later entries take precedence where rectangles overlap. Any attempt restart clears the caption. The keyboard and message examples are playable in `tests/game/fixtures/settings_terminal.txt` and `message_regions.txt`.

### Width and Height

```ada
function Width (Level : Level_Map) return Natural;
function Height (Level : Level_Map) return Natural;
```

Return the dimensions of the loaded level.

A default or failed-to-load level has dimensions zero.

### Symbol_At

```ada
function Symbol_At
  (Level : Level_Map;
   X, Y  : Positive) return Character;
```

Returns the raw ASCII character at a map location.

- Coordinates are one-based.
- `X` is the column.
- `Y` is the row.
- Out-of-bounds coordinates raise `Constraint_Error`.

### Prefab_At

```ada
function Prefab_At
  (Level : Level_Map;
   X, Y  : Positive) return Prefab_Registry.Object_Type;
```

Resolves the symbol at a map location using the level's legend.

This returns a prefab **type**, not a mutable runtime entity.

Coordinates must be within the loaded map. Out-of-bounds access raises `Constraint_Error` through `Symbol_At`.

---

## Related APIs

- [Prefab definitions and runtime world](PREFABS_AND_WORLD.md)
- [Gameplay actions, physics, and simulation](GAMEPLAY_AND_INPUT.md)
- [Short API reference](../API.md)
