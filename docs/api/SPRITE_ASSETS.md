# Sprite Assets and PNG Generation

**Scope:** Sprite keys, filenames, missing-image generation, default artwork, and entity sprite override.  
**Status:** Implemented. The graphical frontend decodes and draws these PNGs (verified December 13, 2026).  
**Index:** [Documentation map](../README.md)

---

## Universal sprite asset packages

| Package | Location | Role |
|---|---|---|
| `Sprite_Assets` | `game/src/prefabs/` | Validate sprite keys and construct PNG paths |
| `Sprite_Placeholder` | `game/src/prefabs/` | Generate labeled 128x128 magenta missing-sprite PNGs |
| `Sprite_Asset_Manager` | `game/src/prefabs/` | Reuse existing files or request missing PNG generation |
| `Sprite_Images` | `game/src/graphics/` | Decode a PNG and fit it to the on-screen tile size |
| `Sprite_Textures` | `game/src/graphics/` | Load each sprite once and keep its texture |

The asset naming convention is:

```text
game/assets/sprites/<sprite_key>.png
```

Examples:

```text
game/assets/sprites/player.png
game/assets/sprites/wooden_crate.png
game/assets/sprites/switch_on.png
game/assets/sprites/switch_off.png
```

A sprite key is a reusable visual identifier, not an entity ID.
One sprite may be shared by multiple independent world objects.

The current sprite-key contract accepts 1–32 characters, starts
with a lowercase letter, and permits lowercase letters, digits,
and underscores.

The resolver interface is:

```ada
procedure Sprite_Asset_Manager.Resolve
  (Sprite_Key : String;
   Path       : out Ada.Strings.Unbounded.Unbounded_String;
   Ready      : out Boolean;
   Created    : out Boolean);
```

`Ready` confirms the existence of an ordinary file; it does
not establish whether the file contains a decodable PNG.
`Created` indicates successful creation during the call.

Existing assets are preserved during ordinary sequential
resolution. Atomic protection against concurrent writers
has not been established.

## Permanent sprite assets and generation

The actual game asset directory is `game/assets/sprites/` at the
repository root. On December 9, 2026, the default sprite generator
created and verified **13 permanent placeholder PNGs**:

| Registered prefab sprites (11) | Additional visual-state sprites (2) |
|---|---|
| `brick_wall.png`, `ground.png`, `player.png`, `key.png`, `start_door.png`, `exit_door.png`, `enemy.png`, `water.png`, `wooden_crate.png`, `spikes.png`, `goal.png` | `switch_on.png`, `switch_off.png` |

The generator source is `game/tools/generate_default_sprites.adb`;
its executable is listed in `game/game.gpr`. From the repository root:

```powershell
.\game\bin\generate_default_sprites.exe
```

It enumerates `Prefab_Registry.Object_Type`, excludes `Empty`, and
adds the two named switch visual states. It does not create actual
switch gameplay. The initial run reported 13 created, zero failures;
a second run reported 13 existing, zero created, zero failures.
Existing artwork is not overwritten during ordinary sequential runs.
The checked-in 128x128 magenta files are **placeholder artwork**,
not final character or object illustrations. They may be replaced
without changing prefab or entity identifiers. The graphical frontend
loads these production paths and never the isolated files under
`tests/output/game/sprite_assets/`.

## Replacing the placeholder artwork

To change how an object looks, replace its PNG in `game/assets/sprites/`
with the same file name and restart the demo. No code changes are needed.
The graphical frontend picks the file up by its sprite key, so a new prefab
or an entity with its own sprite override works the same way.

| Question | Answer |
|---|---|
| Which formats? | Any ordinary PNG: grey, RGB, palette, grey with alpha, or RGBA; 1, 2, 4, 8 or 16 bits per channel; interlaced or not. Export from any image editor with default settings. |
| Transparency? | Supported, through an alpha channel or a palette or colour-key transparency chunk. A transparent background shows the level behind the sprite. |
| What size? | Any size up to 4096 by 4096 pixels; the 128 by 128 placeholders are a convenient size, and the artwork should be square because it is drawn into a square tile. |
| Large artwork? | Artwork larger than the on-screen tile (up to 64 pixels) is averaged down once when the game starts, so detailed paintings stay smooth. A 1024 by 1024 image adds about 50 milliseconds to start-up. |
| Pixel art? | Artwork already smaller than the tile (for example 16 by 16) keeps its own size and is enlarged with sharp edges, so pixel art is not blurred. |
| A file is missing? | It is created as the magenta placeholder, never over existing artwork, and the game reports it on the console. |
| A file is broken? | The game reports it once on the console and draws that object as a magenta box with a black border. The rest of the game is unaffected. |
| Check a file | `.\game\bin\test_sprite_images.exe` decodes all 13 production sprites. |

The loader was checked with 1024 by 1024 RGBA, 512 by 512 RGBA, 256 by 256
RGB, 200 by 200 RGBA, and 16 by 16 two-bit palette artwork replacing five of
the 13 placeholders at once.

## Independent entity sprite selection

The current `Game_World.Entity_State` stores an optional
sprite override in addition to the entity's ID, type,
position, active state, and visibility.

```ada
procedure Game_World.Set_Entity_Sprite
  (World      : in out World_State;
   Id         : Entity_Id;
   Sprite_Key : String);
```

Different instances of the same prefab can choose different
sprite keys. An empty sprite key restores the default visual.
World reset restores the initial entity sprite selections.

Names such as `switch_on` and `switch_off` are supported by
the sprite naming system. Actual switch-trigger gameplay
has not yet been implemented.

## Exact implemented public calls

The source of truth is `game/src/prefabs/{sprite_assets,sprite_asset_manager,sprite_placeholder}.ads` and `game/src/world/game_world.ads`.

| Call | Contract |
|---|---|
| `Sprite_Assets.Is_Valid_Sprite_Key(Key) return Boolean` | 1–32 characters; lowercase initial letter, lowercase/digits/underscores afterward. |
| `Sprite_Assets.Sprite_Path(Key) return String` | Returns `game/assets/sprites/<key>.png`; invalid key raises `Constraint_Error`. |
| `Sprite_Asset_Manager.Resolve(Sprite_Key, Path, Ready, Created)` | Uses an existing ordinary file or tries placeholder creation. `Ready` does not validate file contents. |
| `Sprite_Placeholder.Create_Missing_Sprite(Sprite_Key, Ok)` | Writes a new labeled 128×128 PNG, returns `False` on an existing file or creation failure. |
| `Game_World.Set_Entity_Sprite(World, Id, Sprite_Key)` | Selects an existing logical sprite key for one instance; empty string resets default. |

**Production versus test paths:** Real sprites live under `game/assets/sprites/`. Isolated test fixtures live under `tests/output/game/sprite_assets/game/assets/sprites/` and should never be loaded by the graphical game. Relative paths assume the documented repository-root working directory unless the caller establishes its own resource root.

## Related documentation

- [Prefab registry and entity state](PREFABS_AND_WORLD.md)
- [Game render view](RENDERING.md)
- [Verification and testing](../TESTING.md)
- [Short API reference](../API.md)
