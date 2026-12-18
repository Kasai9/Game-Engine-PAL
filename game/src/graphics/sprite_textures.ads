with Game_Render_View;
with Yarlib;
with Game_Animation;

-- Turns the sprite named by a render item into a texture, once.
--
-- Loads validated static keys and animation frame paths read-only. A named
-- theme can override individual files. Each successful physical path maps
-- to one GPU handle for the window lifetime.
--
-- Static entity sprite overrides use the same validated lookup.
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

   procedure Get_Frame
     (Item : Game_Render_View.Render_Item; Kind : Game_Animation.Clip;
      Index : Game_Animation.Frame_Index; Result : out Yarlib.Texture; Found : out Boolean);

   -- Sprites loaded into textures, and sprites that could not be loaded.
   function Loaded_Count return Natural;
   function Failed_Count return Natural;

end Sprite_Textures;
