with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Level_Data;
with Game_World;
with Player_Logic;
with Game_Render_View;
with Prefab_Registry;

procedure Test_Game_Render_View is

   use Ada.Text_IO;
   use Ada.Strings.Unbounded;
   use type Prefab_Registry.Object_Type;

   Level   : Level_Data.Level_Map;
   World   : Game_World.World_State;
   Player  : Player_Logic.Player_State;
   Success : Boolean;
   Error   : Unbounded_String;
   Failed  : Boolean := False;

   procedure Check
     (Condition : Boolean;
      Message   : String)
   is
   begin
      if Condition then
         Put_Line ("PASS: " & Message);
      else
         Put_Line ("FAIL: " & Message);
         Failed := True;
      end if;
   end Check;

   function Find_Entity
     (Kind : Prefab_Registry.Object_Type) return Natural
   is
   begin
      for I in 1 .. Game_World.Entity_Count (World) loop
         if Game_World.Get_Entity
           (World, Game_World.Entity_Id (I)).Kind = Kind
         then
            return I;
         end if;
      end loop;

      return 0;
   end Find_Entity;

begin
   Level_Data.Load
     ("game/levels/menu.txt", Level, Success, Error);

   if not Success then
      raise Program_Error with
        "Unable to load render-view level: " & To_String (Error);
   end if;

   Game_World.Initialize (World, Level);
   Player_Logic.Spawn (Player, World);

   Check
     (Game_Render_View.Item_Count (World) =
        Game_World.Entity_Count (World) + 1,
      "Render view includes player and all world slots");

   -- The first render item represents the live player.
   declare
      Item : constant Game_Render_View.Render_Item :=
        Game_Render_View.Get_Item (World, Player, 1);
   begin
      Check
        (Item.Is_Player and then Item.Drawable,
         "Player has a drawable render item");

      Check
        (Item.X = Player.X and then Item.Y = Player.Y,
         "Player render coordinates match gameplay");

      Check
        (Item.Kind = Prefab_Registry.Player_Spawn
         and then Item.Source_Id = 0,
         "Player is separate from world entities");

      Check
        (Game_Render_View.Sprite_Name (Item) = "player",
         "Player sprite name comes from prefab registry");
   end;

   -- Moving the player updates the next render query.
   declare
      Original_X : constant Integer := Player.X;
   begin
      Player.X := Original_X + 1;

      Check
        (Game_Render_View.Get_Item
          (World, Player, 1).X = Original_X + 1,
         "Render view reads the current player position");

      Player.X := Original_X;
   end;

   -- The map's spawn marker must not render a second player.
   declare
      Spawn_Id : constant Natural :=
        Find_Entity (Prefab_Registry.Player_Spawn);
   begin
      Check
        (Spawn_Id /= 0,
         "Level contains a player spawn marker");

      if Spawn_Id /= 0 then
         declare
            Item : constant Game_Render_View.Render_Item :=
              Game_Render_View.Get_Item
                (World, Player, Positive (Spawn_Id + 1));
         begin
            Check
              (not Item.Drawable and then not Item.Is_Player,
               "Static spawn marker is not drawn");
         end;
      end if;
   end;

   -- Walls, ground, and other world objects are independent
   -- of the renderer implementation.
   declare
      Wall_Id : constant Natural :=
        Find_Entity (Prefab_Registry.Brick_Wall);
   begin
      Check (Wall_Id /= 0, "Level contains a wall");

      if Wall_Id /= 0 then
         declare
            Item : constant Game_Render_View.Render_Item :=
              Game_Render_View.Get_Item
                (World, Player, Positive (Wall_Id + 1));
         begin
            Check
              (Item.Drawable
               and then Item.Kind = Prefab_Registry.Brick_Wall,
               "Active visible wall is drawable");

            Check
              (Game_Render_View.Sprite_Name (Item) = "brick_wall",
               "Wall sprite name resolves correctly");
         end;

         Game_World.Set_Entity_Visible
           (World, Game_World.Entity_Id (Wall_Id), False);

         Check
           (not Game_Render_View.Get_Item
             (World, Player, Positive (Wall_Id + 1)).Drawable,
            "Hidden wall is not drawable");

         Game_World.Reset (World);

         Check
           (Game_Render_View.Get_Item
             (World, Player, Positive (Wall_Id + 1)).Drawable,
            "World reset restores wall visibility");
      end if;
   end;

   -- The adapter must reflect moved objects immediately.
   declare
      Crate_Id : constant Natural :=
        Find_Entity (Prefab_Registry.Wooden_Crate);
   begin
      Check (Crate_Id /= 0, "Level contains a crate");

      if Crate_Id /= 0 then
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Crate_Id);

            Original : constant Game_World.Entity_State :=
              Game_World.Get_Entity (World, Id);

            Item : Game_Render_View.Render_Item;
         begin
            Item := Game_Render_View.Get_Item
              (World, Player, Positive (Crate_Id + 1));

            Check
              (Item.Drawable
               and then Item.X = Original.X
               and then Item.Y = Original.Y,
               "Initial crate render position is correct");

            Check
              (Game_Render_View.Sprite_Name (Item) =
                 "wooden_crate",
               "Crate sprite name comes from prefab registry");

            Game_World.Set_Entity_Position
              (World, Id, Original.X + 1, Original.Y);

            Item := Game_Render_View.Get_Item
              (World, Player, Positive (Crate_Id + 1));

            Check
              (Item.X = Original.X + 1
               and then Item.Y = Original.Y,
               "Moved crate uses its current world position");

            Game_World.Set_Entity_Active (World, Id, False);

            Check
              (not Game_Render_View.Get_Item
                (World, Player, Positive (Crate_Id + 1)).Drawable,
               "Inactive crate is not drawable");

            Game_World.Reset (World);

            Item := Game_Render_View.Get_Item
              (World, Player, Positive (Crate_Id + 1));

            Check
              (Item.Drawable
               and then Item.X = Original.X
               and then Item.Y = Original.Y,
               "Reset restores the crate render state");
         end;
      end if;
   end;

   -- Collected items disappear from the render view.
   declare
      Key_Id : constant Natural :=
        Find_Entity (Prefab_Registry.Key_Item);
   begin
      Check (Key_Id /= 0, "Level contains a collectible");

      if Key_Id /= 0 then
         declare
            Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Key_Id);
         begin
            Check
              (Game_Render_View.Get_Item
                (World, Player, Positive (Key_Id + 1)).Drawable,
               "Active collectible is drawable");

            Game_World.Set_Entity_Active (World, Id, False);

            Check
              (not Game_Render_View.Get_Item
                (World, Player, Positive (Key_Id + 1)).Drawable,
               "Collected inactive object is not drawable");
         end;
      end if;
   end;

   -- Invalid render index must be handled without entity access.
   declare
      Item : constant Game_Render_View.Render_Item :=
        Game_Render_View.Get_Item
          (World, Player,
           Game_Render_View.Item_Count (World) + 1);
   begin
      Check
        (not Item.Drawable,
         "Invalid render index returns a non-drawable item");
   end;

   -- Invalid player coordinates must not be rendered.
   Player := (X => 0, Y => 0);

   Check
     (not Game_Render_View.Get_Item
       (World, Player, 1).Drawable,
      "Out-of-bounds player is not drawable");

   if Failed then
      raise Program_Error with
        "Game render-view tests failed";
   end if;

   Put_Line ("All game render-view tests passed.");

end Test_Game_Render_View;
