# Rendering Interfaces and Draw Calls

**Scope:** Game_Render_View, YARLib window/drawing/texture operations, and limitations of legacy demos.  
**Status:** Implemented. The graphical frontend loads a level, runs `Game_Simulation.Tick`, and draws the PNG sprites (verified on Windows, December 13, 2026).  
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

## The graphical frontend

`game/demos/window_demo.adb` is the integrated frontend. It loads a real
level file, runs the real `Game_Simulation`, and draws what
`Game_Render_View` reports using the PNG files in `game/assets/sprites/`.
It contains **no gameplay rules**: walls, crates, keys, gravity and
jumping are all decided by `Game_Simulation`, and the picture follows.
Changing the gameplay changes the graphical game with no change to the
frontend.

### Start-up order

1. Find the repository root (`Game_Paths.Enter_Project_Root`), so the demo
   starts from any folder.
2. `Level_Data.Load` the level (default `game/levels/menu.txt`).
3. `Game_World.Initialize`, `Player_Logic.Spawn`, `Game_Simulation.Initialize`.
4. Open the window, initialize the bitmap text atlas with `Game_Text.Initialize`, then pass `Sim.Physics.Vertical_Offset` to `Game_Renderer.Initialize`.
5. Enter the fixed-timestep loop (`Game.Frame_Loop.Run`).

### Each frame

| Loop stage | What the frontend does |
|---|---|
| `Poll` (once per frame) | `Game_Controls.Poll` reads the keyboard and remembers each press. |
| `Update` (60 per second) | Every 5th step is a gameplay tick: `Game_Controls.Fill` builds the `Input_State`, `Game_Simulation.Tick` advances the game, and `Game_Renderer.Snapshot` records the new state. |
| `Draw` (once per frame) | `Game_Renderer.Draw` draws between the last two ticks between `Begin_Drawing` and `End_Drawing`. |

The window loop runs at 60 steps per second. The simulation and replay clock advance at 12 ticks per second. Settings suspend both clocks.

### Packages

| Package | Location | Role |
|---|---|---|
| `Yarlib.PNG` (`Load`) | `src/` | Decodes a PNG file into a bitmap. |
| `Sprite_Images` | `game/src/graphics/` | Fits decoded artwork to the tile size. No window needed. |
| `Sprite_Textures` | `game/src/graphics/` | Loads each sprite once and keeps its texture. |
| `Screen_Layout` | `game/src/graphics/` | Tile size, camera placement, and gliding arithmetic. |
| `Game_Controls` | `game/src/graphics/` | Keyboard to `Game_Commands.Input_State`. |
| `Game_Renderer` | `game/src/graphics/` | Draws the level, the player, and the key counter. |
| `Game_Paths` | `game/src/graphics/` | Finds the repository root. |

None of these packages is used by the gameplay packages, and none changes
the world, the player, or the simulation.

### Drawing rules

- The renderer draws level objects, each independent shadow, the live player, the death effect and the key counter. The demo then draws narrative text and the settings overlay.
- Pass the complete simulation state to `Game_Renderer.Snapshot (World, Player, Sim)` after each tick. It preserves the previous and current X and precise Y. Screen Y and the vertical camera both use `((Player.Y - 1) * 256 + Vertical_Offset)` before interpolation and conversion to pixels. Restart events and large placements snap both endpoints.
- The tile size ranges from 24 to 64 pixels. Small levels are centered. Larger levels scroll with the live player.
- `Game_Animation.Configure` sets the count, FPS and loop policy per clip. Walk, push and pull loop at 8 FPS. Death and rebirth play once at 8 FPS. Jump follows ascent, apex, descent and landing. The surface of water loops at 4 FPS and submerged water uses the fill image. Facing left flips the source rectangle.
- Sprite lookup checks the selected theme, then the matching file under `game/assets/sprites/`. Missing animation frames fall back to the actor or water's static sprite. A missing static sprite draws a magenta box. Gameplay opens artwork read-only. The bounded cache retains decoded textures for the lifetime of the window. YARLib has 256 texture handles and the font atlas uses one.
- Theme directories under `game/assets/themes/` use lowercase sprite-key identifiers. A theme can supply any subset of the default relative paths. The settings list includes discovered themes and the built-in default.

### Controls

| Action | Keys |
|---|---|
| Move | `A` / `D` or the left / right arrow keys |
| Jump | `W` or Up |
| Record a shadow and rewind | Space |
| Restart and clear shadows | `R` |
| Push or pull a crate | hold `E` or `Left Shift` while moving |
| Open an adjacent settings terminal | Tap `E` or Left Shift without a direction |
| Quit | `Q` |
| Settings | Arrows navigate and adjust the theme, Enter selects or rebinds, Escape closes or cancels capture |

A short tap on a key is remembered until the next gameplay tick, so it is
never lost between ticks, and a jump request is delivered exactly once.

### Running it

From the repository root:

```powershell
.\scripts\pal.ps1 run demo
```

or build and run it directly:

```powershell
cd game
alr build
cd ..
.\game\bin\window_demo.exe
```

The demo can be started from any folder. On Windows the SDL3 libraries must
be findable (see `CROSS_PLATFORM_SETUP.md`).

```text
window_demo [LEVEL] [--frames N] [--shot FILE] [--script EVENTS]
```

| Option | Meaning |
|---|---|
| `LEVEL` | A level file. Default `game/levels/menu.txt`. |
| `--frames N` | Run exactly N frames and exit. One loop step is taken per frame, so a run is repeatable on any computer. |
| `--shot FILE` | Save the last frame as a PNG when the run ends. |
| `--script EVENTS` | Key events for automated runs: `KEY+FRAME` presses and `KEY-FRAME` releases, comma separated. Use Bedrock key names such as `a`, `space`, `enter` and `escape`. Example: `d+1,d-31,w+36,w-37`. |

Example: walk to the key, jump, and save the result.

```powershell
.\game\bin\window_demo.exe --frames 90 --script "d+1,d-31,w+36,w-37" --shot "$env:TEMP\pal-key.png"
```

The last line printed reports the tick count, items collected, the
player's cell, and how many sprites loaded or failed.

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

Accepts an existing bitmap. It does not read files; a PNG file is first decoded with `Yarlib.PNG.Load` (below).

### PNG Decoding

**Package:** `Yarlib.PNG`

```ada
procedure Load (File : String; Img : out Bitmap_Access; Ok : out Boolean);
```

Decodes a PNG file into a new bitmap that the caller owns. It reads deflate-compressed data, all five scanline filters, every colour type (grey, RGB, palette, grey with alpha, RGBA), bit depths 1, 2, 4, 8 and 16, transparency from an alpha channel or a `tRNS` chunk, and Adam7 interlacing, for images of up to 16,777,216 pixels (4096 by 4096). Chunk checksums and the zlib checksum are verified. A missing, truncated, corrupt, or unsupported file gives `Ok = False` and `Img = null`; nothing is raised.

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
