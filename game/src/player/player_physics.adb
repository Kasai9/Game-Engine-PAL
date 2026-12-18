package body Player_Physics is

   -- Returns whether the player occupies a valid, clear map cell.
   function Valid_Position
     (Player : Player_Logic.Player_State;
      World  : Game_World.World_State) return Boolean
   is
   begin
      return Player.X >= 1
        and then Player.Y >= 1
        and then Player.X <= Game_World.Width (World)
        and then Player.Y <= Game_World.Height (World)
        and then not Game_World.Is_Blocked
          (World, Player.X, Player.Y);
   end Valid_Position;

   function Supported (Physics : Physics_State; Player : Player_Logic.Player_State;
                       World : Game_World.World_State) return Boolean is
      Feet : constant Integer := Player.Y * Subcells_Per_Tile + Physics.Vertical_Offset;
   begin
      return (Physics.Vertical_Offset = 0 and then
              Game_World.Is_Blocked (World, Player.X, Player.Y + 1))
        or else Game_World.Shadow_Surface (World, Player.X, Feet, 0, Subcells_Per_Tile) = Feet;
   end Supported;

   -- Initializes vertical state at the player's current position.
   procedure Initialize
     (Physics : out Physics_State;
      Player  : Player_Logic.Player_State;
      World   : Game_World.World_State)
   is
   begin
      Physics := (others => <>);

      Physics.Grounded :=
        Valid_Position (Player, World)
        and then Game_World.Is_Blocked
          (World, Player.X, Player.Y + 1);
   end Initialize;

   -- Begins a jump when the player has support beneath them.
   function Jump
     (Physics : in out Physics_State;
      Player  : Player_Logic.Player_State;
      World   : Game_World.World_State) return Boolean
   is
   begin
      if not Valid_Position (Player, World)
        or else Physics.Vertical_Velocity /= 0
        or else not Supported (Physics, Player, World)
      then
         return False;
      end if;

      Physics.Vertical_Velocity := Jump_Impulse;
      Physics.Grounded := False;

      return True;
   end Jump;

   procedure Begin_Step
     (Physics : in out Physics_State; Player : Player_Logic.Player_State;
      World : Game_World.World_State; Remaining : out Integer)
   is
   begin
      if not Valid_Position (Player, World) then
         Physics := (others => <>);
         Remaining := 0;
         return;
      end if;

      Physics.Vertical_Velocity := Integer'Min
        (Physics.Vertical_Velocity + Gravity_Acceleration, Maximum_Fall_Speed);
      Remaining := Physics.Vertical_Velocity;
      Physics.Grounded := Remaining >= 0 and then Supported (Physics, Player, World);
      if Physics.Grounded then
         Remaining := 0;
         Physics.Vertical_Velocity := 0;
      end if;
   end Begin_Step;

   procedure Advance_Footprint
     (Physics : in out Physics_State; Player : in out Player_Logic.Player_State;
      World : Game_World.World_State; Remaining : in out Integer)
   is
      Offset : Integer := Physics.Vertical_Offset;
      Distance : Integer;
      Direction : constant Integer := (if Remaining < 0 then -1 else 1);
   begin
      if Remaining = 0 then
         return;
      elsif Offset = 0 then
         -- The first subcell across an edge newly occupies the adjacent row.
         if Game_World.Is_Blocked (World, Player.X, Player.Y + Direction) then
            Physics.Vertical_Velocity := 0;
            Physics.Grounded := Direction > 0 or else
              Game_World.Is_Blocked (World, Player.X, Player.Y + 1);
            Remaining := 0;
            return;
         end if;
         Distance := Direction;
      elsif Remaining < 0 then
         Distance := Integer'Max (Remaining, -Offset);
      else
         Distance := Integer'Min (Remaining, Subcells_Per_Tile - Offset);
      end if;

      if Distance > 0 then
         declare
            Feet : constant Integer := Player.Y * Subcells_Per_Tile + Offset;
            Surface : constant Integer :=
              Game_World.Shadow_Surface (World, Player.X, Feet, Distance, Subcells_Per_Tile);
         begin
            if Surface /= Integer'Last then
               Distance := Surface - Feet;
               Remaining := Distance;
               Physics.Vertical_Velocity := 0;
               Physics.Grounded := True;
            end if;
         end;
      end if;
      Remaining := Remaining - Distance;
      Offset := Offset + Distance;
      if Offset < 0 then
         Player.Y := Player.Y - 1;
      elsif Offset = Subcells_Per_Tile then
         Player.Y := Player.Y + 1;
      end if;
      Physics.Vertical_Offset := Offset mod Subcells_Per_Tile;
      if Remaining = 0 and then Direction > 0 and then Physics.Vertical_Offset = 0
        and then Game_World.Is_Blocked (World, Player.X, Player.Y + 1)
      then
         Physics.Vertical_Velocity := 0;
         Physics.Grounded := True;
      end if;
   end Advance_Footprint;

   procedure Step
     (Physics : in out Physics_State;
      Player  : in out Player_Logic.Player_State;
      World   : Game_World.World_State)
   is
      Remaining : Integer;
   begin
      Begin_Step (Physics, Player, World, Remaining);
      while Remaining /= 0 loop
         Advance_Footprint (Physics, Player, World, Remaining);
      end loop;
   end Step;

end Player_Physics;
