with Game_Actions;
with Game_Interactions;

package body Game_Simulation is

   procedure Initialize
     (State  : out Simulation_State;
      World  : Game_World.World_State;
      Player : Player_Logic.Player_State)
   is
   begin
      Player_Physics.Initialize (State.Physics, Player, World);
      State.Collected_Total := 0;
      State.Tick_Count := 0;
   end Initialize;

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
   begin
      -- Collect any item already under the player.
      Collected := Game_Interactions.Collect_At
        (World, Player.X, Player.Y);

      -- A jump request is an event, not a continuously held key.
      if Command.Jump_Requested then
         Jumped := Player_Physics.Jump
           (State.Physics, Player, World);
      end if;

      -- Consume the event whether the jump succeeded or failed.
      Game_Commands.Consume_Jump (Input);

      -- Resolve horizontal movement and object interactions.
      if Command.Move_Direction /= 0 then

         if Command.Action_Held then

            -- Prefer pushing a suitable object ahead.
            Acted := Game_Actions.Push_Object
              (World, Player, Command.Move_Direction);

            -- Otherwise, attempt to pull a suitable object behind.
            if not Acted then
               Acted := Game_Actions.Pull_Object
                 (World, Player, Command.Move_Direction);
            end if;

         end if;

         if Acted then
            -- An object action moves the player directly.
            Collected := Collected +
              Game_Interactions.Collect_At
                (World, Player.X, Player.Y);
         else
            -- Ordinary movement includes collectible handling.
            Collected := Collected +
              Game_Actions.Move_Player
                (World, Player, Command.Move_Direction);
         end if;
      end if;

      -- Advance vertical movement after horizontal actions.
      Player_Physics.Step (State.Physics, Player, World);

      -- Collect an item at the new vertical position.
      Collected := Collected +
        Game_Interactions.Collect_At
          (World, Player.X, Player.Y);

      State.Collected_Total := State.Collected_Total + Collected;
      State.Tick_Count := State.Tick_Count + 1;

      return Collected;
   end Tick;

end Game_Simulation;
