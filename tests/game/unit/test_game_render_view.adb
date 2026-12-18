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
     ("tests/game/fixtures/reference_menu.txt", Level, Success, Error);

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

   -- Independent entities can select independent visual sprites.
   -- Existing walls serve as test objects so no new prefab
   -- or gameplay behavior is required.
   declare
      First_Wall  : Natural := 0;
      Second_Wall : Natural := 0;
   begin
      for I in 1 .. Game_World.Entity_Count (World) loop
         if Game_World.Get_Entity
           (World, Game_World.Entity_Id (I)).Kind =
             Prefab_Registry.Brick_Wall
         then
            if First_Wall = 0 then
               First_Wall := I;
            elsif Second_Wall = 0 then
               Second_Wall := I;
               exit;
            end if;
         end if;
      end loop;

      Check
        (First_Wall /= 0 and then Second_Wall /= 0,
         "Two independent world objects are available");

      if First_Wall /= 0 and then Second_Wall /= 0 then
         declare
            First_Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (First_Wall);

            Second_Id : constant Game_World.Entity_Id :=
              Game_World.Entity_Id (Second_Wall);

            Before_First : constant Game_Render_View.Render_Item :=
              Game_Render_View.Get_Item
                (World, Player, Positive (First_Wall + 1));

            Before_Second : constant Game_Render_View.Render_Item :=
              Game_Render_View.Get_Item
                (World, Player, Positive (Second_Wall + 1));
         begin
            Game_World.Set_Entity_Sprite
              (World, First_Id, "switch_on");

            Game_World.Set_Entity_Sprite
              (World, Second_Id, "switch_off");

            declare
               First_Item : constant Game_Render_View.Render_Item :=
                 Game_Render_View.Get_Item
                   (World, Player, Positive (First_Wall + 1));

               Second_Item : constant Game_Render_View.Render_Item :=
                 Game_Render_View.Get_Item
                   (World, Player, Positive (Second_Wall + 1));
            begin
               Check
                 (Game_Render_View.Sprite_Name (First_Item) =
                    "switch_on"
                  and then
                  Game_Render_View.Sprite_Name (Second_Item) =
                    "switch_off",
                  "Independent entities use separate sprite states");

               Check
                 (First_Item.Source_Id = Before_First.Source_Id
                  and then Second_Item.Source_Id =
                    Before_Second.Source_Id
                  and then First_Item.X = Before_First.X
                  and then First_Item.Y = Before_First.Y
                  and then Second_Item.X = Before_Second.X
                  and then Second_Item.Y = Before_Second.Y,
                  "Sprite changes preserve identities and positions");
            end;

            -- Clearing one override must not affect the other.
            Game_World.Set_Entity_Sprite
              (World, First_Id, "");

            Check
              (Game_Render_View.Sprite_Name
                (Game_Render_View.Get_Item
                  (World, Player, Positive (First_Wall + 1))) =
                   "brick_wall"
               and then
               Game_Render_View.Sprite_Name
                (Game_Render_View.Get_Item
                  (World, Player, Positive (Second_Wall + 1))) =
                   "switch_off",
               "Clearing one override leaves other objects unchanged");

            -- Invalid sprite keys must be rejected.
            declare
               Rejected : Boolean := False;
            begin
               begin
                  Game_World.Set_Entity_Sprite
                    (World, First_Id, "../invalid");
               exception
                  when Constraint_Error =>
                     Rejected := True;
               end;

               Check
                 (Rejected,
                  "Invalid sprite override is rejected");

               Check
                 (Game_Render_View.Sprite_Name
                   (Game_Render_View.Get_Item
                     (World, Player, Positive (First_Wall + 1))) =
                      "brick_wall",
                  "Rejected override preserves previous sprite");
            end;

            -- Reset removes runtime sprite overrides.
            Game_World.Reset (World);

            Check
              (Game_Render_View.Sprite_Name
                (Game_Render_View.Get_Item
                  (World, Player, Positive (First_Wall + 1))) =
                   "brick_wall"
               and then
               Game_Render_View.Sprite_Name
                (Game_Render_View.Get_Item
                  (World, Player, Positive (Second_Wall + 1))) =
                   "brick_wall",
               "World reset restores original prefab sprites");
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
