package body Input_Bindings is
   Map : Binding_Table := Defaults;
   function Get (A : Action) return Binding is (Map (A));

   function Install (Candidate : Binding_Table) return Boolean is
   begin
      for A in Action loop
         if Candidate (A).Primary = Key_Unknown then
            return False;
         end if;
         for Other in Action loop
            if Other /= A and then (Other in Play_Action) = (A in Play_Action)
              and then (Candidate (A).Primary = Candidate (Other).Primary
                        or else Candidate (A).Primary = Candidate (Other).Alternate)
            then
               return False;
            end if;
         end loop;
      end loop;
      Map := Candidate;
      return True;
   end Install;

   function Rebind (A : Action; K : Key) return Boolean is
      Candidate : Binding_Table := Map;
   begin
      Candidate (A).Primary := K;
      return Install (Candidate);
   end Rebind;

   function Name (K : Key) return String is
      Image : constant String := K'Image;
   begin
      return Image (5 .. Image'Last);
   end Name;
end Input_Bindings;
