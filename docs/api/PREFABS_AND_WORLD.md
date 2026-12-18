# Prefab Registry and Runtime World

**Scope:** Prefab_Registry, Game_World and entity state.  
**Status:** Implemented APIs; some prefab flags describe future behavior.  
**Index:** [Documentation map](../README.md)

---

## Prefab_Registry

**Source:** `game/src/prefabs/prefab_registry.ads`
**Status:** IMPLEMENTED

### Object Types

```ada
type Object_Type is
  (Empty,
   Brick_Wall,
   Ground,
   Player_Spawn,
   Key_Item,
   Start_Door,
   Exit_Door,
   Basic_Enemy,
   Water,
   Wooden_Crate,
   Spikes,
   Level_Goal,
   Switch,
   Gate_Door);
```

These identifiers represent registered kinds of objects.

Adding a new prefab type currently requires adding the enumeration value and implementing its definition in `Get_Prefab`.

It does not require changes to `Level_Data`, provided the new name can be resolved by `From_Name`.

### Collision Types

```ada
type Collision_Type is
  (None, Solid, Trigger, Hazard);
```

These classify collision behavior.

The simulation checks a player's occupied rows for keys, switches, water and spikes. A closed puzzle gate participates in solid collision checks.

### Interaction Types

```ada
type Interaction_Type is
  (No_Interaction,
   Collect,
   Start_Game,
   Exit_Game,
   Complete_Level,
   Environmental);
```

The simulation handles collection, switches and water. The start, exit and level-goal interaction tags are available for level progression.

### Prefab_Definition

```ada
type Prefab_Definition is record
   Kind          : Object_Type := Empty;
   Collision     : Collision_Type := None;
   Interaction   : Interaction_Type := No_Interaction;

   Sprite_Name   : String (1 .. 32) := (others => ' ');
   Sprite_Length : Natural range 0 .. 32 := 0;

   Placeholder   : Character := ' ';

   Movable       : Boolean := False;
   Pushable      : Boolean := False;
   Pullable      : Boolean := False;
   Gravity       : Boolean := False;
   Animated      : Boolean := False;
end record;
```

**Definition versus runtime state:**

`Prefab_Definition` stores shared default properties, not the unique position or mutable state of each spawned object.

Flags such as `Gravity`, `Pushable`, and `Animated` are metadata and do not imply those behaviors are implemented.

### Get_Prefab

```ada
function Get_Prefab
  (Kind : Object_Type) return Prefab_Definition;
```

Returns the definition associated with a registered object type.

Example:

```ada
Definition :=
  Prefab_Registry.Get_Prefab
    (Prefab_Registry.Wooden_Crate);
```

### From_Name

```ada
function From_Name
  (Name : String) return Object_Type;
```

Converts a prefab name into its corresponding `Object_Type`.

- Current implementation compares against the uppercase Ada enumeration image.
- Name comparison is case-sensitive.
- Unknown names raise `Constraint_Error`.

Example:

```ada
Kind := Prefab_Registry.From_Name ("WOODEN_CRATE");
```

### Get_Sprite_Name

```ada
function Get_Sprite_Name
  (Prefab : Prefab_Definition) return String;
```

Returns the prefab's sprite identifier without unused padding.

Examples of current sprite identifiers:

| Object | Sprite ID |
|---|---|
| Brick_Wall | `brick_wall` |
| Ground | `ground` |
| Player_Spawn | `player` |
| Key_Item | `key` |
| Start_Door | `start_door` |
| Exit_Door | `exit_door` |
| Basic_Enemy | `enemy` |
| Water | `water` |
| Wooden_Crate | `wooden_crate` |
| Spikes | `spikes` |
| Level_Goal | `goal` |
| Switch | `switch_off` initially by default, `switch_on` while on |
| Gate_Door | `exit_door` while closed, hidden while open |

These keys resolve under `game/assets/sprites/`. Multiple prefabs can share artwork while retaining distinct gameplay behavior.

---

## Game_World

**Source:** `game/src/world/game_world.ads`
**Owner:** Andres Reyes Fragoso
**Status:** IMPLEMENTED
**Verification:** 34 game-world checks passed in the December 9, 2026 Windows regression run.

The `Game_World` package manages individual objects created from a loaded level.

Each non-empty map cell becomes an entity with its own ID, prefab type, position, and state.

### Entity_Id and Entity_State

```ada
type Entity_Id is new Positive;

type Entity_State is record
   Id      : Entity_Id := Entity_Id'First;
   Kind    : Prefab_Registry.Object_Type := Prefab_Registry.Empty;
   X       : Positive := 1;
   Y       : Positive := 1;
   Active  : Boolean := True;
   Visible : Boolean := True;
   Sprite_Override : String (1 .. 32) := (others => ' ');
   Sprite_Override_Length : Natural range 0 .. 32 := 0;
end record;
```

Each entity has an independent runtime state, even when multiple entities share the same prefab type.

### Initialize

```ada
procedure Initialize
  (World : out World_State;
   Level : Level_Data.Level_Map);
```

Creates runtime entities from every non-empty map cell.

Entity IDs are assigned sequentially, starting at 1, in row-major map order.

The initial entity states are preserved for resetting.

### Reset

```ada
procedure Reset
  (World : in out World_State);
```

Restores the original entity positions, active states, visible states, and entity count.

This currently resets entity storage only. Player simulation state, gameplay events, and replay history have not yet been integrated.

### Entity_Count

```ada
function Entity_Count
  (World : World_State) return Natural;
```

Returns the number of stored entities, including inactive entities.

### Get_Entity

```ada
function Get_Entity
  (World : World_State;
   Id    : Entity_Id) return Entity_State;
```

Returns a copy of an entity's current state.

Raises `Constraint_Error` if the ID is outside the stored entity range.

### Set_Entity_Position

```ada
procedure Set_Entity_Position
  (World : in out World_State;
   Id    : Entity_Id;
   X, Y  : Positive);
```

Updates one entity's grid position.

Rejects invalid entity IDs and positions outside the level boundaries.

This is a low-level state operation. It does not enforce gameplay collision rules.

### Set_Entity_Active

```ada
procedure Set_Entity_Active
  (World  : in out World_State;
   Id     : Entity_Id;
   Active : Boolean);
```

Activates or deactivates an individual entity without modifying other entities.

Inactive entities remain stored and are included in `Entity_Count`.

`Active` and `Visible` are independent flags. `Game_Render_View` requires both to be true for a world entity to be drawable, while world collision checks use active solid entities regardless of visibility.

### Set_Entity_Visible

```ada
procedure Set_Entity_Visible
  (World   : in out World_State;
   Id      : Entity_Id;
   Visible : Boolean);
```

Sets the visibility of an individual entity. Visibility
affects rendering, while an active solid entity may still
block movement when hidden.

### Set_Entity_Sprite

```ada
procedure Set_Entity_Sprite
  (World      : in out World_State;
   Id         : Entity_Id;
   Sprite_Key : String);
```

Changes one entity's visual sprite without changing its
object type, ID, position, or collision behavior.

A valid nonempty sprite key selects an asset override.
An empty key restores the prefab's default sprite.
Invalid keys raise `Constraint_Error`.

### Width and Height

```ada
function Width (World : World_State) return Natural;
function Height (World : World_State) return Natural;
```

Return the dimensions of the loaded level.

### Current Limitations

- The runtime world, collision queries, object movement,
  visibility, and sprite overrides are implemented.
- `Game_Simulation` coordinates movement, interactions,
  collection, and player physics.
- `Game_World.Reset` restores entities and their initial
  sprite selections, but full game-session reset remains
  a separate integration concern.
- Static player spawn markers remain stored as entities;
  `Game_Render_View` excludes them from graphical drawing.
- Object gravity beyond player physics remains unfinished.
- The proposed high-level `Game_API` facade is not
  implemented.
- Entity storage has a fixed capacity of 8,192 entries.

---

## Related APIs

- [Sprite keys and per-entity artwork](SPRITE_ASSETS.md)
- [Gameplay actions and simulation](GAMEPLAY_AND_INPUT.md)
- [Short API reference](../API.md)
