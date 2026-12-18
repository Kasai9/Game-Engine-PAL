with Bedrock.Input; use Bedrock.Input;

package Input_Bindings is
   type Action is (Move_Left, Move_Right, Jump, Create_Shadow, Restart, Interact, Quit,
                   Menu_Up, Menu_Down, Menu_Left, Menu_Right, Select_Item, Back);
   subtype Play_Action is Action range Move_Left .. Quit;
   subtype Menu_Action is Action range Menu_Up .. Back;
   type Binding is record
      Primary, Alternate : Key;
   end record;
   type Binding_Table is array (Action) of Binding;
   Defaults : constant Binding_Table :=
     [(Key_A, Key_Left), (Key_D, Key_Right), (Key_W, Key_Up),
      (Key_Space, Key_Unknown), (Key_R, Key_Unknown), (Key_E, Key_Left_Shift),
      (Key_Q, Key_Unknown), (Key_Up, Key_Unknown), (Key_Down, Key_Unknown),
      (Key_Left, Key_Unknown), (Key_Right, Key_Unknown), (Key_Return, Key_Unknown),
      (Key_Escape, Key_Unknown)];
   function Get (A : Action) return Binding;
   function Rebind (A : Action; K : Key) return Boolean;
   function Install (Candidate : Binding_Table) return Boolean;
   function Name (K : Key) return String;
end Input_Bindings;
