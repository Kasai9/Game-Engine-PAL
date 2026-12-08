with Game_World;
with Prefab_Registry;

package body Game_Interactions is

   -- Collects all active collectible objects at a position.
   function Collect_At
     (World : in out Game_World.World_State;
      X, Y  : Integer) return Natural
   is
      use type Prefab_Registry.Interaction_Type;

      Collected : Natural := 0;
   begin
      -- Positions outside the world cannot contain collectibles.
      if X < 1 or else Y < 1
        or else X > Game_World.Width (World)
        or else Y > Game_World.Height (World)
      then
         return 0;
      end if;

      -- Check current entity positions, not the original level map.
      for I in 1 .. Game_World.Entity_Count (World) loop
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (I);

            Entity : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Id);

            Prefab : constant Prefab_Registry.Prefab_Definition :=
              Prefab_Registry.Get_Prefab (Entity.Kind);
         begin
            if Entity.Active
              and then Entity.X = X
              and then Entity.Y = Y
              and then
                Prefab.Interaction = Prefab_Registry.Collect
            then
               -- Remove the item from gameplay and rendering.
               Game_World.Set_Entity_Active (World, Id, False);
               Game_World.Set_Entity_Visible (World, Id, False);

               Collected := Collected + 1;
            end if;
         end;
      end loop;

      return Collected;
   end Collect_At;

end Game_Interactions;