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

   -- Initializes vertical state at the player's current position.
   procedure Initialize
     (Physics : out Physics_State;
      Player  : Player_Logic.Player_State;
      World   : Game_World.World_State)
   is
   begin
      Physics.Vertical_Velocity := 0;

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
        or else not Game_World.Is_Blocked
          (World, Player.X, Player.Y + 1)
      then
         return False;
      end if;

      Physics.Vertical_Velocity := Jump_Impulse;
      Physics.Grounded := False;

      return True;
   end Jump;

   -- Applies gravity and resolves vertical collisions.
   procedure Step
     (Physics : in out Physics_State;
      Player  : in out Player_Logic.Player_State;
      World   : Game_World.World_State)
   is
      Direction : Integer;
      Next_Y    : Integer;
   begin
      if not Valid_Position (Player, World) then
         Physics.Vertical_Velocity := 0;
         Physics.Grounded := False;
         return;
      end if;

      -- Standing on a surface prevents downward acceleration.
      if Physics.Vertical_Velocity >= 0
        and then Game_World.Is_Blocked
          (World, Player.X, Player.Y + 1)
      then
         Physics.Vertical_Velocity := 0;
         Physics.Grounded := True;
         return;
      end if;

      Physics.Grounded := False;

      -- Gravity gradually slows a jump and accelerates a fall.
      if Physics.Vertical_Velocity < Maximum_Fall_Speed then
         Physics.Vertical_Velocity :=
           Physics.Vertical_Velocity + Gravity_Acceleration;
      end if;

      if Physics.Vertical_Velocity = 0 then
         return;
      end if;

      Direction :=
        (if Physics.Vertical_Velocity > 0 then 1 else -1);

      -- Check every traversed cell to avoid passing through objects.
      for I in 1 .. abs Physics.Vertical_Velocity loop
         Next_Y := Player.Y + Direction;

         if Game_World.Is_Blocked
           (World, Player.X, Next_Y)
         then
            Physics.Vertical_Velocity := 0;

            Physics.Grounded :=
              Game_World.Is_Blocked
                (World, Player.X, Player.Y + 1);

            return;
         end if;

         Player.Y := Next_Y;
      end loop;

      Physics.Grounded :=
        Physics.Vertical_Velocity >= 0
        and then Game_World.Is_Blocked
          (World, Player.X, Player.Y + 1);

      if Physics.Grounded then
         Physics.Vertical_Velocity := 0;
      end if;
   end Step;

end Player_Physics;
