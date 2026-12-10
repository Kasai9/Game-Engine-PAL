with Ada.Strings.Unbounded;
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
      -- Current entity-specific visual sprite, if overridden.
      -- Length zero means use the prefab's default sprite.
      Sprite_Override : String (1 .. 32) :=
        (others => ' ');
      Sprite_Override_Length : Natural range 0 .. 32 := 0;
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

   -- Returns the entity's individual sprite override when set.
   -- Otherwise returns the default prefab sprite name.
   -- Performs no filesystem operations.
   function Sprite_Name
     (Item : Render_Item) return String;

   -- Resolve a drawable object's sprite to a PNG asset.
   -- Generates a missing placeholder through the asset manager.
   -- Non-drawable items produce an empty path and False flags.
   -- Does not modify gameplay state.
   procedure Resolve_Sprite_Asset
     (Item    : Render_Item;
      Path    : out Ada.Strings.Unbounded.Unbounded_String;
      Ready   : out Boolean;
      Created : out Boolean);

end Game_Render_View;
