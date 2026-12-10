# Rendering and Platform Adapter Requests

**Scope:** Planned renderer-side sprite loading, drawing, input translation, text, camera and paths.  
**Status:** REQUESTED / PARTIAL — do not mistake names below for current functions.  
**Index:** [Documentation map](../README.md)

---

**Warning:** These are requests for team agreement, not proof of implemented renderer procedures. The [existing renderer API reference](../api/RENDERING.md) lists currently available YARLib operations.

## Integration Requests for Chase

**Owner:** Chase
**Status:** REQUESTED

The following are proposed adapter-level interfaces. The exact Ada package and parameter types require agreement with Chase.

These names do not imply that the functions already exist.

### R-001 — Load_Sprite

```ada
procedure Load_Sprite
  (Sprite_Id : String;
   File_Name : String;
   Success   : out Boolean);
```

**Purpose:** Load a PNG file and register it under a stable logical sprite identifier.

**Inputs:**

- `Sprite_Id`: Identifier supplied by `Prefab_Registry.Get_Sprite_Name`.
- `File_Name`: Path to the PNG asset.

**Requirements:**

- Decode the PNG into a bitmap.
- Upload or register the texture using existing YARLib capabilities.
- Reuse previously loaded sprite IDs where appropriate.
- Avoid reloading the same image on every frame.
- Define the behavior for duplicate IDs.
- Return failure without crashing on an absent or unreadable asset.
- Support Windows and macOS asset paths.

**Acceptance criterion:** A new prefab sprite can be displayed by registering its image without modifying object-specific renderer code.

### R-002 — Draw_Sprite

```ada
procedure Draw_Sprite
  (Sprite_Id : String;
   X, Y      : Integer;
   Width     : Positive;
   Height    : Positive;
   Layer     : Integer);
```

**Purpose:** Draw a registered sprite with scaling and layering.

**Units:** `X`, `Y`, `Width`, and `Height` are proposed destination pixel coordinates and dimensions.

**Requirements:**

- Use an already-loaded texture.
- Support destination scaling.
- Respect a documented layer ordering.
- Use the missing-texture fallback when appropriate.
- Avoid gameplay-specific collision checks or object-type conditions.

### R-003 — Draw_Placeholder

```ada
procedure Draw_Placeholder
  (X, Y   : Integer;
   Width  : Positive;
   Height : Positive);
```

The gameplay-side `Sprite_Placeholder` package now writes
missing-sprite PNG files to disk. This does not replace
the renderer's responsibility to handle PNG decoding
failures or unavailable textures gracefully.

**Purpose:** Render a predictable fallback when a sprite cannot be loaded.

**Requirements:**

- Draw even when a PNG is unavailable.
- Make missing assets visually distinguishable during testing.
- Never silently skip an otherwise visible gameplay entity solely because an image is absent.

### R-004 — Get_Game_Input

```ada
function Get_Game_Input return Game_Command;
```

**Purpose:** Convert keyboard or controller input into shared game commands.

**Requirements:**

- Translate physical inputs into semantic actions.
- Avoid exposing operating-system key codes to game logic.
- Define input priority for simultaneous commands.
- Define behavior for held keys versus new presses.
- Permit future controller remapping.

**Dependency:** The location of shared `Game_Command` must be agreed so the renderer can use it without circular package dependencies.

### R-005 — Draw_Game_Text

**Status:** REQUESTED

**Purpose:** Display menu labels, HUD information, status, and debugging text.

**Required capabilities:**

- Display a supplied string.
- Specify position and size.
- Specify color.
- Define fallback when a font asset is unavailable.
- Support a platform-neutral font-loading procedure.

**Signature:** To be finalized with Chase after confirming text-rendering facilities.

### R-006 — Configure_Camera

**Status:** PARTIAL / REQUESTED

Existing YARLib camera support is available.

The remaining requirement is an adapter that converts gameplay/world positioning into camera behavior without making the game logic dependent on `Yarlib.Core`.

**Signature:** To be finalized.

### R-007 — Resource_Location

**Status:** REQUESTED

**Purpose:** Resolve portable paths for levels, textures, fonts, and other assets.

**Required capabilities:**

- Handle launch from different working directories.
- Use compatible directory conventions on Windows and macOS.
- Avoid hardcoded absolute developer-machine paths.
- Return clear errors when resources are missing.

**Signature and package ownership:** To be agreed with Chase and Jacob.

---

[Integration architecture](ARCHITECTURE.md) · [Short API reference](../API.md)
