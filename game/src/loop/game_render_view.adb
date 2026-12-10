with Sprite_Asset_Manager;

package body Game_Render_View is

   use type Prefab_Registry.Object_Type;

   function Item_Count
     (World : Game_World.World_State) return Positive
   is
   begin
      return Game_World.Entity_Count (World) + 1;
   end Item_Count;

   function Get_Item
     (World  : Game_World.World_State;
      Player : Player_Logic.Player_State;
      Index  : Positive) return Render_Item
   is
      Result : Render_Item;
   begin
      -- The player is handled separately from map entities.
      if Index = 1 then
         Result.Kind := Prefab_Registry.Player_Spawn;
         Result.X := Player.X;
         Result.Y := Player.Y;
         Result.Is_Player := True;
         Result.Source_Id := 0;

         Result.Drawable :=
           Player.X >= 1
           and then Player.Y >= 1
           and then Player.X <= Game_World.Width (World)
           and then Player.Y <= Game_World.Height (World);

         return Result;
      end if;

      -- Avoid invalid entity lookups.
      if Index > Item_Count (World) then
         return Result;
      end if;

      declare
         Id : constant Game_World.Entity_Id :=
           Game_World.Entity_Id (Index - 1);

         Entity : constant Game_World.Entity_State :=
           Game_World.Get_Entity (World, Id);
      begin
         Result.Kind := Entity.Kind;
         Result.X := Entity.X;
         Result.Y := Entity.Y;
         Result.Source_Id := Index - 1;
         Result.Is_Player := False;
         Result.Sprite_Override :=
           Entity.Sprite_Override;
         Result.Sprite_Override_Length :=
           Entity.Sprite_Override_Length;

         Result.Drawable :=
           Entity.Active
           and then Entity.Visible
           and then Entity.Kind /= Prefab_Registry.Empty
           and then Entity.Kind /= Prefab_Registry.Player_Spawn;
      end;

      return Result;
   end Get_Item;

   function Sprite_Name
     (Item : Render_Item) return String
   is
      Prefab : constant Prefab_Registry.Prefab_Definition :=
        Prefab_Registry.Get_Prefab (Item.Kind);
   begin
      -- Each entity may select its own visual state.
      if Item.Sprite_Override_Length > 0 then
         return Item.Sprite_Override
           (1 .. Item.Sprite_Override_Length);
      end if;

      return Prefab_Registry.Get_Sprite_Name (Prefab);
   end Sprite_Name;

   procedure Resolve_Sprite_Asset
     (Item    : Render_Item;
      Path    : out Ada.Strings.Unbounded.Unbounded_String;
      Ready   : out Boolean;
      Created : out Boolean)
   is
   begin
      Path := Ada.Strings.Unbounded.Null_Unbounded_String;
      Ready := False;
      Created := False;

      -- Hidden or inactive objects do not request assets.
      if not Item.Drawable then
         return;
      end if;

      Sprite_Asset_Manager.Resolve
        (Sprite_Key => Sprite_Name (Item),
         Path       => Path,
         Ready      => Ready,
         Created    => Created);
   end Resolve_Sprite_Asset;

end Game_Render_View;
