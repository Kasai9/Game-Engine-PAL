# Game Engine PAL — API Quick Reference

**Implemented public Ada interfaces only.** Signatures are abbreviated for fast lookup; consult the listed `.ads` specifications for complete types, parameter modes, overloads, and exception rules. The gameplay code is integrated into a graphical game and validated on Windows; this page does **not** claim validation on Raspberry Pi or macOS.

[Documentation map](README.md) · [Integration design](integration/ARCHITECTURE.md) · [Planned APIs (not implemented)](integration/PROPOSED_GAME_API.md)

## Level data — `game/src/levels/level_data.ads`

| Call | Purpose |
|---|---|
| `Level_Data.Load(File_Name, Level, Success, Error)` | Read and validate a level file. |
| `Level_Data.Width(Level)` / `Height(Level)` | Get map dimensions. |
| `Level_Data.Symbol_At(Level, X, Y)` | Read ASCII symbol at one-based coordinates. |
| `Level_Data.Prefab_At(Level, X, Y)` | Resolve a map cell to a prefab type. |

[Behavior and file format](api/PLAYER_AND_LEVELS.md)

## Prefabs — `game/src/prefabs/prefab_registry.ads`

| Call | Purpose |
|---|---|
| `Prefab_Registry.Get_Prefab(Kind)` | Retrieve a prefab definition. |
| `Prefab_Registry.From_Name(Name)` | Resolve a prefab's textual name to `Object_Type`. |
| `Prefab_Registry.Get_Sprite_Name(Prefab)` | Get its logical sprite key. |

[Prefab details](api/PREFABS_AND_WORLD.md)

## Runtime world — `game/src/world/game_world.ads`

| Call | Purpose |
|---|---|
| `Game_World.Initialize(World, Level)` | Create runtime entities from a level. |
| `Game_World.Reset(World)` | Restore initial world-entity state. |
| `Game_World.Entity_Count(World)` | Count stored entities, including inactive ones. |
| `Game_World.Get_Entity(World, Id)` | Read one entity's current state. |
| `Game_World.Set_Entity_Position(World, Id, X, Y)` | Change one entity's grid position. |
| `Game_World.Set_Entity_Active(World, Id, Active)` | Set entity active state. |
| `Game_World.Set_Entity_Visible(World, Id, Visible)` | Set visual visibility separately from collision. |
| `Game_World.Set_Entity_Sprite(World, Id, Sprite_Key)` | Override/reset one entity's sprite. |
| `Game_World.Is_Blocked(World, X, Y)` | Query solid-world collision at a position. |
| `Game_World.Width(World)` / `Height(World)` | Get world grid dimensions. |

[Entity behavior and limitations](api/PREFABS_AND_WORLD.md)

## Player and interactions — `game/src/player/` and `game/src/world/`

| Call | Purpose |
|---|---|
| `Player_Logic.Spawn(Player, World)` | Position the player at the level's spawn. |
| `Player_Logic.Move(Player, Delta_X, World)` | Move using runtime-world collisions. |
| `Player_Logic.Move(Player, Delta_X, Level)` | Compatibility: move using the original static map. |
| `Player_Logic.Move(Player, Delta_X)` | Legacy hardcoded prototype movement; not for new levels. |
| `Game_Actions.Move_Player(World, Player, Delta_X)` | Move and collect encountered items. |
| `Game_Actions.Push_Object(World, Player, Direction)` | Attempt to push an adjacent object. |
| `Game_Actions.Pull_Object(World, Player, Direction)` | Attempt to pull an adjacent object. |
| `Game_Interactions.Collect_At(World, X, Y)` | Collect active pickup items at a position. |
| `Player_Physics.Initialize(Physics, Player, World)` | Initialize grounding and vertical velocity. |
| `Player_Physics.Jump(Physics, Player, World)` | Attempt jump; returns success. |
| `Player_Physics.Step(Physics, Player, World)` | Advance gravity and vertical motion one tick. |

[Player and level behavior](api/PLAYER_AND_LEVELS.md) · [Gameplay actions and physics](api/GAMEPLAY_AND_INPUT.md)

## Input and simulation — `game/src/player/` and `game/src/loop/`

| Call | Purpose |
|---|---|
| `Game_Commands.Build_Command(Input)` | Derive a semantic command from input state. |
| `Game_Commands.Consume_Jump(Input)` | Clear one-shot jump request. |
| `Game_Commands.Clear(Input)` | Release controls and pending events. |
| `Game_Simulation.Initialize(State, World, Player)` | Initialize simulation state. |
| `Game_Simulation.Tick(State, World, Player, Input)` | Run one authoritative gameplay tick; return collected count. |

[Input and gameplay update details](api/GAMEPLAY_AND_INPUT.md)

## Sprite PNG assets — `game/src/prefabs/`

| Call | Purpose |
|---|---|
| `Sprite_Assets.Is_Valid_Sprite_Key(Key)` | Validate a logical sprite key. |
| `Sprite_Assets.Sprite_Path(Key)` | Compute the production PNG path. |
| `Sprite_Asset_Manager.Resolve(Sprite_Key, Path, Ready, Created)` | Resolve existing PNG or create missing placeholder. |
| `Sprite_Placeholder.Create_Missing_Sprite(Sprite_Key, Ok)` | Generate missing 128×128 placeholder PNG. |

[Sprite paths and artwork handling](api/SPRITE_ASSETS.md)

## Read-only render view — `game/src/loop/game_render_view.ads`

| Call | Purpose |
|---|---|
| `Game_Render_View.Item_Count(World)` | Get number of render slots. |
| `Game_Render_View.Get_Item(World, Player, Index)` | Read a player/world render item. |
| `Game_Render_View.Sprite_Name(Item)` | Get its selected logical sprite. |
| `Game_Render_View.Resolve_Sprite_Asset(Item, Path, Ready, Created)` | Resolve a drawable sprite path; may create a file. |

[Render-item details and existing YARLib draw calls](api/RENDERING.md)

## Fixed-timestep scheduler — `game/src/loop/game-frame_loop.ads`

| Call | Purpose |
|---|---|
| `Game.Frame_Loop.Initial` | Create loop state. |
| `Game.Frame_Loop.Accumulator(S)` | Inspect remaining time. |
| `Game.Frame_Loop.Tick(S, Elapsed, Steps, Alpha)` | Compute fixed update count and draw interpolation. |
| `Game.Frame_Loop.Advance(S, Last, Steps, Alpha)` | Advance using current real time. |
| `Game.Frame_Loop.Run` | Instantiate the generic Poll/Update/Draw loop. |

[Renderer and scheduling details](api/RENDERING.md)

## PNG decoding — `src/yarlib-png.ads`

| Call | Purpose |
|---|---|
| `Yarlib.PNG.Load(File, Img, Ok)` | Decode a PNG file into a new bitmap (all colour types and bit depths, interlaced or not). |
| `Yarlib.PNG.Save(Img, File, Ok)` | Write a bitmap to a PNG file. |

[Decoder details](api/RENDERING.md)

## Graphical frontend — `game/src/graphics/` and `game/demos/window_demo.adb`

| Call | Purpose |
|---|---|
| `Sprite_Images.Fit(Source, Tile)` | Fit decoded artwork to the tile size. |
| `Sprite_Images.Load_Fitted(Path, Tile, Img, Ok)` | Decode a PNG and fit it to the tile size. |
| `Sprite_Textures.Configure(Tile)` | Set the tile size used for new sprites. |
| `Sprite_Textures.Get(Item, Texture, Found)` | The texture for a render item's sprite, loaded once. |
| `Screen_Layout.Choose_Tile(Columns, Rows, Window_Width, Window_Height)` | Tile size at which a level fits the window. |
| `Screen_Layout.Axis_Offset(Level_Pixels, Window_Pixels, Focus_Pixels)` | Camera offset along one axis. |
| `Screen_Layout.Cell_To_Pixel(Cell, Tile, Offset)` / `Lerp(From, To, Blend)` | Grid-to-screen position and gliding between ticks. |
| `Game_Controls.Poll` / `Fill(Input)` / `Quit_Requested` | Keyboard to `Input_State` without losing taps. |
| `Game_Renderer.Initialize(World, Player, Window_Width, Window_Height)` | Choose tile size and camera for a level. |
| `Game_Renderer.Snapshot(World, Player)` | Record the state after a gameplay tick. |
| `Game_Renderer.Draw(Blend, Collected)` | Draw one frame between `Begin_Drawing` and `End_Drawing`. |
| `Game_Paths.Enter_Project_Root(Found)` | Make the repository root the current folder. |

[How the frontend works, controls, and running it](api/RENDERING.md)
## Existing YARLib rendering surface

Existing functions include `Yarlib.Core.Init_Window`, `Close_Window`, `Window_Should_Close`, `Begin_Drawing`, `End_Drawing`, `Clear_Background`, `Is_Key_Down`, `Is_Key_Pressed`, `Is_Key_Released`, `Begin_Mode_2D`, `End_Mode_2D`; `Yarlib.Shapes.Draw_Rectangle`; `Yarlib.Textures.Load_Texture` and `Draw_Texture_Pro`; and `Yarlib.Engine.Systems.Register_Texture`. See the [renderer reference](api/RENDERING.md) for the documented signatures and the distinction between bitmap loading and PNG-file loading.

---

**Not implemented:** the proposed `Game_API` facade and on-screen text drawing (request R-005). They are deliberately kept out of this quick-reference list. Read [proposed facade](integration/PROPOSED_GAME_API.md) and [renderer requests](integration/RENDERER_REQUESTS.md) separately.
