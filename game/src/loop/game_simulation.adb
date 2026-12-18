with Game_Actions;
with Game_Interactions;
with Prefab_Registry;

package body Game_Simulation is
   use type Shadow_Replay.Motion;

   procedure Start_Attempt
     (State  : in out Simulation_State;
      World  : Game_World.World_State;
      Player : Player_Logic.Player_State)
   is
      Settings : constant Level_Data.Gameplay_Settings := Game_World.Get_Settings (World);
   begin
      State.Tick_Count := 0;
      Region_Messages.Reset (State.Message);
      State.Collected_Total := 0;
      State.Last_Walk_Tick := 0;
      State.Walk_Wait_Ticks := 0;
      State.Previous_Direction := 0;
      State.Actor := (X => Player.X, Y => Player.Y, others => <>);
      Shadow_Replay.Start (State.Replay, State.Actor);
      State.Walk_Ticks_Per_Cell := Settings.Walk_Ticks_Per_Cell;
      State.Water_Walk_Ticks_Per_Cell := Settings.Water_Walk_Ticks_Per_Cell;
      Player_Physics.Initialize (State.Physics, Player, World);
   end Start_Attempt;

   procedure Initialize
     (State : out Simulation_State; World : Game_World.World_State;
      Player : Player_Logic.Player_State) is
   begin
      State := (others => <>);
      Start_Attempt (State, World, Player);
   end Initialize;

   procedure Restart
     (State : out Simulation_State; World : in out Game_World.World_State;
      Player : out Player_Logic.Player_State)
   is
   begin
      Game_Interactions.Respawn (World, Player);
      Initialize (State, World, Player);
      State.Event := Full_Restart;
   end Restart;

   -- Release, cancellation and reversal restart the repeat cadence.
   function Walk_Due
     (State : in out Simulation_State; Direction : Integer;
      Cadence : Positive) return Boolean
   is
      Elapsed : constant Natural := State.Tick_Count - State.Last_Walk_Tick;
   begin
      if Direction = 0 then
         State.Previous_Direction := 0;
         State.Walk_Wait_Ticks := 0;
         return False;
      elsif Direction = State.Previous_Direction and then Elapsed < Cadence then
         State.Walk_Wait_Ticks := Cadence - Elapsed - 1;
         return False;
      end if;

      State.Previous_Direction := Direction;
      State.Last_Walk_Tick := State.Tick_Count;
      State.Walk_Wait_Ticks := Cadence - 1;
      return True;
   end Walk_Due;

   function Tick
     (State  : in out Simulation_State;
      World  : in out Game_World.World_State;
      Player : in out Player_Logic.Player_State;
      Input  : in out Game_Commands.Input_State) return Natural
   is
      Command    : constant Game_Commands.Game_Command :=
        Game_Commands.Build_Command (Input);

      Collected  : Natural := 0;
      Acted      : Boolean := False;
      Jumped     : Boolean := False;
      Remaining  : Integer;
      Cadence    : Positive;
      Create : constant Boolean := Input.Shadow_Pressed;
      Reset_All : constant Boolean := Input.Restart_Pressed;
      Limit : constant Natural := Game_World.Get_Settings (World).Shadow_Limit;
      Old_X : constant Integer := Player.X;

      procedure Rewind (Reason : Tick_Event) is
      begin
         Game_Interactions.Respawn (World, Player);
         Start_Attempt (State, World, Player);
         Game_World.Set_Shadows (World, Shadow_Replay.At_Tick (State.Replay, 0));
         State.Event := Reason;
      end Rewind;

      function Bottom return Integer is
        (Player.Y + Boolean'Pos (State.Physics.Vertical_Offset > 0));

      -- Spikes take priority over all other contacts in this footprint.
      -- The caller ends this tick immediately after a restart.
      function Survived_Contact return Boolean is
      begin
         if Game_Interactions.Apply_Contact (World, Player.X, Player.Y, Bottom, Collected) then
            Region_Messages.Touch (State.Message, World, Player.X, Player.Y, Bottom);
            return True;
         end if;
         State.Death_Pose := (Player.X, Player.Y, State.Physics.Vertical_Offset,
                              State.Actor.Facing, State.Actor.Action);
         Rewind (Hazard_Death);
         return False;
      end Survived_Contact;
   begin
      Game_Commands.Consume_Jump (Input);
      Input.Shadow_Pressed := False;
      Input.Restart_Pressed := False;
      Input.Interact_Pressed := False;
      if Reset_All then
         Restart (State, World, Player);
         return 0;
      elsif Create and then Shadow_Replay.Seal (State.Replay, Limit) then
         Rewind (Shadow_Created);
         return 0;
      end if;
      State.Event := Advanced;
      Game_World.Set_Shadows (World, Shadow_Replay.At_Tick (State.Replay, State.Tick_Count + 1));
      if not Survived_Contact then
         return 0;
      end if;
      Cadence :=
        (if Game_World.Touches (World, Prefab_Registry.Water, Player.X, Player.Y, Bottom)
         then State.Water_Walk_Ticks_Per_Cell else State.Walk_Ticks_Per_Cell);

      -- A jump request is an event, not a continuously held key.
      if Command.Jump_Requested then
         Jumped := Player_Physics.Jump
           (State.Physics, Player, World);
      end if;

      -- The action helpers check the player's grid row. Between rows
      -- the player's feet must also clear the destination column.
      if Walk_Due (State, Command.Move_Direction, Cadence)
        and then (State.Physics.Vertical_Offset = 0
                  or else not Game_World.Is_Blocked
                    (World, Player.X + Command.Move_Direction, Player.Y + 1))
      then

         State.Actor.Action := Shadow_Replay.Idle;
         if Command.Action_Held then

            -- Prefer pushing a suitable object ahead.
            Acted := Game_Actions.Push_Object
              (World, Player, Command.Move_Direction);
            if Acted then
               State.Actor.Action := Shadow_Replay.Push;
            end if;

            -- Otherwise, attempt to pull a suitable object behind.
            if not Acted then
               Acted := Game_Actions.Pull_Object
                 (World, Player, Command.Move_Direction);
               if Acted then
                  State.Actor.Action := Shadow_Replay.Pull;
               end if;
            end if;

         end if;

         if not Acted then
            Player_Logic.Move (Player, Command.Move_Direction, World);
            if Player.X /= Old_X then
               State.Actor.Action := Shadow_Replay.Walk;
            end if;
         end if;
         if not Survived_Contact then
            return 0;
         end if;
      elsif Command.Move_Direction = 0 or else
        (not Command.Action_Held and then State.Actor.Action in Shadow_Replay.Push | Shadow_Replay.Pull)
      then
         State.Actor.Action := Shadow_Replay.Idle;
      end if;

      -- Advance vertical movement after horizontal actions.
      Player_Physics.Begin_Step (State.Physics, Player, World, Remaining);
      while Remaining /= 0 loop
         Player_Physics.Advance_Footprint (State.Physics, Player, World, Remaining);
         if not Survived_Contact then
            return 0;
         end if;
      end loop;

      State.Collected_Total := State.Collected_Total + Collected;
      State.Tick_Count := State.Tick_Count + 1;
      Region_Messages.Advance (State.Message);
      if Command.Move_Direction /= 0 then
         State.Actor.Facing := Command.Move_Direction;
      end if;
      if not State.Physics.Grounded then
         State.Actor.Action := Shadow_Replay.Jump;
      elsif State.Actor.Action = Shadow_Replay.Jump then
         State.Actor.Action := Shadow_Replay.Idle;
      end if;
      State.Actor.X := Player.X;
      State.Actor.Y := Player.Y;
      State.Actor.Offset := State.Physics.Vertical_Offset;
      Shadow_Replay.Record_Tick (State.Replay, State.Actor, Limit);

      return Collected;
   end Tick;

end Game_Simulation;
