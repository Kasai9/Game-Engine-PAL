with Game_Render_View;
with Yarlib;

-- Turns the sprite named by a render item into a texture, once.
--
-- The first request for a sprite resolves its PNG through
-- Game_Render_View.Resolve_Sprite_Asset (which writes a magenta
-- placeholder when the file is missing and never overwrites artwork),
-- decodes it, fits it to the tile size, and uploads it. Every later request
-- for the same sprite returns the stored texture, so a sprite used by a
-- hundred entities is loaded once.
--
-- Nothing here depends on what an object is. A new prefab, or an entity
-- with its own sprite override, needs no change in this package.
package Sprite_Textures is

   -- The tile size, in pixels, that artwork is fitted to. Set before the
   -- first request; sprites already loaded keep the size they were loaded at.
   procedure Configure (Tile : Positive);

   -- The texture for the sprite that Item displays.
   -- Found is False for a non-drawable item and for a sprite whose image
   -- could not be loaded; the caller then draws a visible placeholder.
   -- A failure is reported once on standard error and is not retried.
   procedure Get
     (Item   : Game_Render_View.Render_Item;
      Result : out Yarlib.Texture;
      Found  : out Boolean);

   -- Sprites loaded into textures, and sprites that could not be loaded.
   function Loaded_Count return Natural;
   function Failed_Count return Natural;

end Sprite_Textures;
