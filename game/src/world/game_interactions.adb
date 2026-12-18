with Game_World;
with Prefab_Registry;

package body Game_Interactions is

   function Apply_Contact
     (World : in out Game_World.World_State; X, Top, Bottom : Integer;
      Collected : in out Natural) return Boolean
   is
   begin
      if Game_World.Touches (World, Prefab_Registry.Spikes, X, Top, Bottom) then
         return False;
      end if;
      Game_World.Update_Switches (World, X, Top, Bottom);
      for Y in Top .. Bottom loop
         Collected := Collected + Collect_At (World, X, Y);
      end loop;
      return True;
   end Apply_Contact;

   procedure Respawn
     (World : in out Game_World.World_State; Player : out Player_Logic.Player_State)
   is
   begin
      Game_World.Reset (World);
      Player_Logic.Spawn (Player, World);
   end Respawn;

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

         begin
            if Entity.Active
              and then Entity.X = X
              and then Entity.Y = Y
              and then
                Prefab_Registry.Get_Prefab (Entity.Kind).Interaction = Prefab_Registry.Collect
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
