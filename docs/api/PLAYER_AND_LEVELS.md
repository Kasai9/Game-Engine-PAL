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
- All rows must have equal width.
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
