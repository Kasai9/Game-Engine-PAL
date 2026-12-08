with Game_World;
with Player_Logic;
with Prefab_Registry;

-- Read-only bridge from gameplay state to a rendering backend.
-- The renderer chooses textures, scaling, and screen coordinates.
package Game_Render_View is

   -- A single object as seen by the rendering system.
   type Render_Item is record
      Kind      : Prefab_Registry.Object_Type :=
        Prefab_Registry.Empty;
      X         : Integer := 0;
      Y         : Integer := 0;
      Drawable  : Boolean := False;
      Is_Player : Boolean := False;
      Source_Id : Natural := 0;
   end record;

   -- The player occupies slot 1. World entities follow in their
   -- existing order. Hidden and inactive entities retain slots but
   -- have Drawable = False.
   function Item_Count
     (World : Game_World.World_State) return Positive;

   -- Returns a renderable description without changing gameplay.
   -- Out-of-range indices return a non-drawable item.
   function Get_Item
     (World  : Game_World.World_State;
      Player : Player_Logic.Player_State;
      Index  : Positive) return Render_Item;

   -- Retrieves the prefab sprite name for a render item.
   -- The renderer decides how that name maps to an image asset.
   function Sprite_Name
     (Item : Render_Item) return String;

end Game_Render_View;
