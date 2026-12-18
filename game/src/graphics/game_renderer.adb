with Bedrock;        use Bedrock;
with Bedrock.Colors; use Bedrock.Colors;
with Game_Render_View;
with Player_Physics;
with Level_Data;
with Shadow_Replay;
with Game_Animation; use Game_Animation;
with Prefab_Registry;
with Screen_Layout;
with Sprite_Textures;
with Yarlib;
with Yarlib.Core;
with Yarlib.Shapes;
with Yarlib.Textures;

package body Game_Renderer is

   use type Prefab_Registry.Object_Type;

   -- Colors behind and around the level.
   Backdrop  : constant Color := (R => 17, G => 20, B => 34, A => 255);
   Level_Sky : constant Color := (R => 63, G => 98, B => 150, A => 255);

   -- An object that moves more than this many cells in one tick has been
   -- placed, not moved, and is drawn at its new position without gliding.
   Glide_Limit : constant := 4;

   Slot_Count : constant Positive := Game_World.Max_Entities + 1;

   type Item_Array is array (1 .. Slot_Count) of Game_Render_View.Render_Item;

   type Cell is record
      X, Y : Integer := 1;
   end record;

   type Cell_Array is array (1 .. Slot_Count) of Cell;

   -- What the last two ticks looked like. Slot 1 is the player.
   Latest   : Item_Array;
   Earlier  : Cell_Array;
   Scale : constant Positive := Player_Physics.Subcells_Per_Tile;
   Before_Y, Current_Y : Integer := 0;
   Prior_Shadows, Current_Shadows : Shadow_Replay.Poses.Vector;
   Items    : Natural := 0;

   Submerged : array (1 .. Slot_Count) of Boolean := [others => False];
   Clock, Clip_Start, Effect_Start : Natural := 0;
   Playing : Clip := Rebirth;
   Facing : Integer := 1;
   Phase, Player_Frame, Water_Frame : Frame_Index := 1;
   Death_Active : Boolean := False;
   Death_At : Shadow_Replay.Pose;

   Columns  : Positive := 1;
   Rows     : Positive := 1;
   Tile     : Positive := Screen_Layout.Max_Tile;
   Window_W : Positive := 1;
   Window_H : Positive := 1;

   procedure Take
     (World  : Game_World.World_State;
      Player : Player_Logic.Player_State);

   procedure Draw_Sprite
     (Item  : Game_Render_View.Render_Item;
      X, Y  : Integer;
      Size  : Positive; Kind : Clip := Idle; Index : Frame_Index := 1; Flip : Boolean := False);

   procedure Take
     (World  : Game_World.World_State;
      Player : Player_Logic.Player_State)
   is
      Count : constant Positive := Game_Render_View.Item_Count (World);
      Water_At : array (1 .. Level_Data.Max_Width, 0 .. Level_Data.Max_Height) of Boolean :=
        [others => [others => False]];
   begin
      for I in 1 .. Count loop
         Latest (I) := Game_Render_View.Get_Item (World, Player, I);
         if Latest (I).Drawable and then Latest (I).Kind = Prefab_Registry.Water then
            Water_At (Latest (I).X, Latest (I).Y) := True;
         end if;
      end loop;
      for I in 1 .. Count loop
         if Latest (I).Drawable and then Latest (I).Kind = Prefab_Registry.Water then
            Submerged (I) := Water_At (Latest (I).X, Latest (I).Y - 1);
         end if;
      end loop;
      Items := Count;
   end Take;

   procedure Initialize
     (World         : Game_World.World_State;
      Player        : Player_Logic.Player_State;
      Window_Width  : Positive;
      Window_Height : Positive;
      Vertical_Offset : Natural := 0)
   is
   begin
      Columns := Positive'Max (1, Game_World.Width (World));
      Rows := Positive'Max (1, Game_World.Height (World));
      Window_W := Window_Width;
      Window_H := Window_Height;
      Tile := Screen_Layout.Choose_Tile (Columns, Rows, Window_Width, Window_Height);
      Sprite_Textures.Configure (Tile);
      Playing := Rebirth;
      Clock := 0;
      Clip_Start := 0;
      Death_Active := False;
      Take (World, Player);
      Current_Y := (Player.Y - 1) * Scale + Vertical_Offset;
      Before_Y := Current_Y;
      Current_Shadows := Game_World.Shadows (World);
      Prior_Shadows := Current_Shadows;
      for I in 1 .. Items loop
         Earlier (I) := (Latest (I).X, Latest (I).Y);
      end loop;
   end Initialize;

   procedure Snapshot
     (World  : Game_World.World_State;
      Player : Player_Logic.Player_State;
      Vertical_Offset : Natural := 0; Snap : Boolean := False)
   is
   begin
      for I in 1 .. Items loop
         Earlier (I) := (Latest (I).X, Latest (I).Y);
      end loop;
      Take (World, Player);
      Before_Y := Current_Y;
      Prior_Shadows.Move (Current_Shadows);
      Current_Shadows := Game_World.Shadows (World);
      Current_Y := (Player.Y - 1) * Scale + Vertical_Offset;
      if Snap or else abs (Earlier (1).X - Player.X) > Glide_Limit
        or else abs (Before_Y - Current_Y) > Glide_Limit * Scale
      then
         Before_Y := Current_Y;
         Prior_Shadows := Current_Shadows;
         for I in 1 .. Items loop
            Earlier (I) := (Latest (I).X, Latest (I).Y);
         end loop;
      end if;
   end Snapshot;

   procedure Snapshot (World : Game_World.World_State; Player : Player_Logic.Player_State;
                       State : Game_Simulation.Simulation_State) is
      use type Game_Simulation.Tick_Event;
      use type Shadow_Replay.Motion;
      Next : Clip;
   begin
      Snapshot (World, Player, State.Physics.Vertical_Offset, State.Event /= Game_Simulation.Advanced);
      Clock := Clock + 1;
      Facing := State.Actor.Facing;
      if State.Event /= Game_Simulation.Advanced then
         Next := Rebirth;
         Clip_Start := Clock;
         Effect_Start := Clock;
         Death_Active := State.Event = Game_Simulation.Hazard_Death;
         Death_At := State.Death_Pose;
      elsif not State.Physics.Grounded then
         Next := Jump;
         Phase := Jump_Frame (State.Physics.Vertical_Velocity, False);
      elsif Playing = Jump and then Phase /= Get (Jump).Frames then
         Next := Jump;
         Phase := Jump_Frame (0, True);
      elsif Playing = Rebirth and then State.Actor.Action = Shadow_Replay.Idle
        and then not Finished (Rebirth, Clock - Clip_Start)
      then
         Next := Rebirth;
      else
         case State.Actor.Action is
            when Shadow_Replay.Push => Next := Push;
            when Shadow_Replay.Pull => Next := Pull;
            when Shadow_Replay.Walk => Next := Walk;
            when others => Next := Idle;
         end case;
      end if;
      if Next /= Playing then
         Clip_Start := Clock;
      end if;
      Playing := Next;
      Death_Active := Death_Active and then not Finished (Death, Clock - Effect_Start);
   end Snapshot;

   function Animation_Status return String is
     (Playing'Image & Player_Frame'Image & ", water frame" & Water_Frame'Image
      & ", death " & Death_Active'Image);

   function Player_Pixel_Y (Blend : Natural) return Integer is
     (Screen_Layout.Precise_Pixel (Before_Y, Current_Y, Tile, Scale, Blend));

   -- Draws one object's sprite, or a bright magenta box when its image is
   -- unavailable, so that a missing asset is never an invisible object.
   procedure Draw_Sprite
     (Item  : Game_Render_View.Render_Item;
      X, Y  : Integer;
      Size  : Positive; Kind : Clip := Idle; Index : Frame_Index := 1; Flip : Boolean := False)
   is
      Tex   : Yarlib.Texture;
      Found : Boolean;
   begin
      if Kind = Idle then
         Sprite_Textures.Get (Item, Tex, Found);
      else
         Sprite_Textures.Get_Frame (Item, Kind, Index, Tex, Found);
      end if;
      if Found then
         Yarlib.Textures.Draw_Texture_Pro
           (T        => Tex,
            Source   => ((if Flip then Scalar (Tex.Width) else 0.0), 0.0,
                         (if Flip then -Scalar (Tex.Width) else Scalar (Tex.Width)), Scalar (Tex.Height)),
            Dest     => (Scalar (X), Scalar (Y), Scalar (Size), Scalar (Size)),
            Origin   => (0.0, 0.0),
            Rotation => 0.0);
      else
         Yarlib.Shapes.Draw_Rectangle (X, Y, Size, Size, Magenta);
         Yarlib.Shapes.Draw_Rectangle_Lines (X, Y, Size, Size, Black);
      end if;
   end Draw_Sprite;

   procedure Draw
     (Blend     : Natural;
      Collected : Natural)
   is
      -- Where an object is drawn along one axis: gliding from its earlier
      -- cell to its latest one, unless it was placed rather than moved.
      function Glide (Before, Now, Offset : Integer) return Integer is
        (if abs (Now - Before) > Glide_Limit
         then Screen_Layout.Cell_To_Pixel (Now, Tile, Offset)
         else Screen_Layout.Lerp
           (Screen_Layout.Cell_To_Pixel (Before, Tile, Offset),
            Screen_Layout.Cell_To_Pixel (Now, Tile, Offset), Blend));

      Focus_X : constant Integer :=
        Screen_Layout.Lerp
          (Screen_Layout.Cell_To_Pixel (Earlier (1).X, Tile, 0) + Tile / 2,
           Screen_Layout.Cell_To_Pixel (Latest (1).X, Tile, 0) + Tile / 2, Blend);
      Focus_Y : constant Integer := Player_Pixel_Y (Blend) + Tile / 2;

      Offset_X : constant Integer :=
        Screen_Layout.Axis_Offset (Columns * Tile, Window_W, Focus_X);
      Offset_Y : constant Integer :=
        Screen_Layout.Axis_Offset (Rows * Tile, Window_H, Focus_Y);

      procedure Draw_Item (I : Positive);

      procedure Draw_Item (I : Positive) is
         Item : Game_Render_View.Render_Item renames Latest (I);
      begin
         if Item.Drawable then
            declare
               X : constant Integer := Glide (Earlier (I).X, Item.X, Offset_X);
               Y : constant Integer :=
                 (if Item.Is_Player then Player_Pixel_Y (Blend) + Offset_Y
                  else Glide (Earlier (I).Y, Item.Y, Offset_Y));
            begin
               if X < Window_W and then X + Tile > 0
                 and then Y < Window_H and then Y + Tile > 0
               then
                  if Item.Is_Player then
                     Player_Frame := (if Playing = Jump then Phase else Frame (Playing, Clock - Clip_Start, Blend));
                     Draw_Sprite (Item, X, Y, Tile, Playing, Player_Frame, Facing < 0);
                  elsif Item.Kind = Prefab_Registry.Water and then Item.Sprite_Override_Length = 0 then
                     Water_Frame := Frame (Water_Surface, Clock, Blend);
                     Draw_Sprite (Item, X, Y, Tile, (if Submerged (I) then Water_Fill else Water_Surface),
                                  (if Submerged (I) then 1 else Water_Frame));
                  else
                     Draw_Sprite (Item, X, Y, Tile);
                  end if;
               end if;
            end;
         end if;
      end Draw_Item;

      Icon : constant Positive := Positive'Max (16, Tile / 2);
      Key  : constant Game_Render_View.Render_Item :=
        (Kind => Prefab_Registry.Key_Item, Drawable => True, others => <>);
   begin
      Yarlib.Core.Clear_Background (Backdrop);
      Yarlib.Shapes.Draw_Rectangle
        (Offset_X, Offset_Y, Columns * Tile, Rows * Tile, Level_Sky);

      for I in 2 .. Items loop
         Draw_Item (I);
      end loop;
      for I in Current_Shadows.First_Index .. Current_Shadows.Last_Index loop
         declare
            Now : Shadow_Replay.Pose renames Current_Shadows (I);
            Prev : constant Shadow_Replay.Pose :=
              (if I <= Prior_Shadows.Last_Index then Prior_Shadows (I) else Now);
            Ghost : constant Game_Render_View.Render_Item :=
              (Kind => Prefab_Registry.Player_Spawn, Drawable => True,
               Sprite_Override => "shadow" & (7 .. 32 => ' '), Sprite_Override_Length => 6,
               others => <>);
         begin
            Draw_Sprite (Ghost, Glide (Prev.X, Now.X, Offset_X),
              Offset_Y + Screen_Layout.Precise_Pixel ((Prev.Y - 1) * Scale + Prev.Offset,
                (Now.Y - 1) * Scale + Now.Offset, Tile, Scale, Blend), Tile, Flip => Now.Facing < 0);
         end;
      end loop;
      Draw_Item (1);
      if Death_Active then
         Draw_Sprite (Latest (1), Screen_Layout.Cell_To_Pixel (Death_At.X, Tile, Offset_X),
           Offset_Y + ((Death_At.Y - 1) * Scale + Death_At.Offset) * Tile / Scale,
           Tile, Death, Frame (Death, Clock - Effect_Start, Blend), Death_At.Facing < 0);
      end if;

      for N in 1 .. Collected loop
         exit when 8 + N * (Icon + 6) > Window_W;
         Draw_Sprite (Key, 8 + (N - 1) * (Icon + 6), 8, Icon);
      end loop;
   end Draw;

   function Tile_Size return Positive is (Tile);

end Game_Renderer;
