# Rendering Interfaces and Draw Calls

**Scope:** Game_Render_View, YARLib window/drawing/texture operations, and limitations of legacy demos.  
**Status:** Existing interfaces; full PNG-backed graphical integration pending.  
**Index:** [Documentation map](../README.md)

---

## Current rendering-view contract

```ada
Game_Render_View.Item_Count (World);

Game_Render_View.Get_Item
  (World, Player, Index);

Game_Render_View.Sprite_Name (Item);

Game_Render_View.Resolve_Sprite_Asset
  (Item, Path, Ready, Created);
```

A `Render_Item` includes:

- `Kind`
- `X`
- `Y`
- `Drawable`
- `Is_Player`
- `Source_Id`
- `Sprite_Override`
- `Sprite_Override_Length`

`Item_Count`, `Get_Item`, and `Sprite_Name` are gameplay
read-only operations.

`Resolve_Sprite_Asset` does not mutate gameplay state,
but may create a missing PNG file through the asset manager.

The renderer owns PNG decoding, texture caching, draw calls,
display scaling, and screen-coordinate conversion.

## Current graphical-demo limitation

`game/demos/window_demo.adb` is a legacy graphical prototype.
It draws hardcoded rectangles and moves the player using
the original prototype movement overload.

It does not load `game/levels/menu.txt`, initialize
`Game_World`, or call `Game_Simulation.Tick`.

Consequently, its rectangles are not authoritative runtime
entities and their collision behavior can differ from the
actual level.

`game/demos/menu_demo.adb` loads `menu.txt` and
uses level-aware movement, but it is also not a full
`Game_Simulation` frontend.

The production graphical frontend must consume the actual
loaded world and simulation. It must not duplicate gameplay
rules in the rendering code.

The current window demo must not be used as proof of
integrated gameplay or PNG rendering.

## Verified Existing Interfaces

The following renderer interfaces exist in the reviewed project source. Not all have been independently runtime-verified or integrated with gameplay.

### Window Lifecycle

**Package:** `Yarlib.Core`

```ada
procedure Init_Window (Width, Height : Positive; Title : String);
procedure Close_Window;

function Window_Should_Close return Boolean;
```

The rendering subsystem controls window creation and shutdown.

### Drawing Lifecycle

**Package:** `Yarlib.Core`

```ada
procedure Begin_Drawing;
procedure Clear_Background (C : Color);
procedure End_Drawing;
```

These are existing operations used in Chase's working window demo.

### Keyboard Input

**Package:** `Yarlib.Core`

```ada
function Is_Key_Down (K : Key) return Boolean;
function Is_Key_Pressed (K : Key) return Boolean;
function Is_Key_Released (K : Key) return Boolean;
```

These are existing platform-input functions.

### Rectangle Drawing

**Package:** `Yarlib.Shapes`

```ada
procedure Draw_Rectangle
  (X, Y, Width, Height : Integer;
   C : Color);
```

Chase's `window_demo.adb` uses this operation to display the player and obstacles.

### Texture Loading from Memory

**Package:** `Yarlib.Textures`

```ada
function Load_Texture (Img : Bitmap) return Texture;
```

Accepts an existing bitmap.

It is not currently a direct filename-based PNG loader.

### Texture Drawing and Scaling

**Package:** `Yarlib.Textures`

```ada
procedure Draw_Texture_Pro
  (T        : Texture;
   Source   : Rectangle;
   Dest     : Rectangle;
   Origin   : Vector2;
   Rotation : Degrees;
   Tint     : Color := White);
```

Provides source cropping, destination sizing, rotation, and tinting.

This is a suitable underlying primitive for scaled sprites.

### Camera Operations

**Package:** `Yarlib.Core`

```ada
procedure Begin_Mode_2D (Cam : Camera2D);
procedure End_Mode_2D;
```

The camera structure contains offset, target, rotation, and zoom.

### Texture Registration

**Package:** `Yarlib.Engine.Systems`

```ada
procedure Register_Texture
  (Name : String;
   T    : Texture);
```

Registers an in-memory texture under a name of 1–32 characters.

This is not by itself an asset file loader.

### Fixed-Timestep Loop

**Package:** `Game.Frame_Loop`

```ada
generic
   with procedure Poll;
   with procedure Update (Dt : Frame_Duration);
   with procedure Draw (Alpha : Frame_Duration);
   with function Done return Boolean;
procedure Run;
```

Existing fixed-timestep constants:

```ada
Step    : constant Time_Span := Microseconds (16_667);
Step_Dt : constant Frame_Duration := 0.016_667;
```

The integration must avoid running two independent authoritative gameplay simulations.

---

## Source and integration boundaries

- PAL render snapshots: `game/src/loop/game_render_view.ads`.
- Fixed-step scheduler: `game/src/loop/game-frame_loop.ads`.
- YARLib renderer: current public package specifications in the repository `src/` and `engine/` packages.
- Current renderer work requested from Chase: [RENDERER_REQUESTS.md](../integration/RENDERER_REQUESTS.md).
- Render updates must use the real `Game_Simulation.Tick` state, not a separate rectangle simulation.

[Short API reference](../API.md) · [Integration architecture](../integration/ARCHITECTURE.md)
