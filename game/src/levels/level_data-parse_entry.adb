separate (Level_Data)
procedure Parse_Entry
  (Level : in out Level_Map; Section : Config_Section;
   Line : String; Line_No : Positive; Seen_Settings : in out Setting_Flags)
is
   Pos : Positive := Line'First;

   procedure Skip_Spaces is
   begin
      while Pos <= Line'Last and then Line (Pos) in ' ' | ASCII.HT loop
         Pos := Pos + 1;
      end loop;
   end Skip_Spaces;

   procedure Expect (C : Character) is
   begin
      Skip_Spaces;
      if Pos > Line'Last or else Line (Pos) /= C then
         raise Constraint_Error with "Expected '" & C & "' at column" & Pos'Image;
      end if;
      Pos := Pos + 1;
   end Expect;

   function Number (Minimum : Natural := 0) return Natural is
      Value : Natural := 0;
   begin
      Skip_Spaces;
      if Pos > Line'Last or else Line (Pos) not in '0' .. '9' then
         raise Constraint_Error with "Expected decimal integer at column" & Pos'Image;
      end if;
      while Pos <= Line'Last and then Line (Pos) in '0' .. '9' loop
         declare
            Digit : constant Natural := Character'Pos (Line (Pos)) - Character'Pos ('0');
         begin
            if Value > (Natural'Last - Digit) / 10 then
               raise Constraint_Error with "Integer exceeds supported range";
            end if;
            Value := Value * 10 + Digit;
         end;
         Pos := Pos + 1;
      end loop;
      if Value < Minimum then
         raise Constraint_Error with "Value must be at least" & Minimum'Image;
      end if;
      return Value;
   end Number;

   function Word return String is
      First : Positive;
   begin
      Skip_Spaces;
      First := Pos;
      while Pos <= Line'Last and then Line (Pos) in 'A' .. 'Z' | '_' loop
         Pos := Pos + 1;
      end loop;
      return Line (First .. Pos - 1);
   end Word;

   Id, X, Y : Positive;
   use type Prefab_Registry.Object_Type;

   procedure Read_Target (Kind : Prefab_Registry.Object_Type) is
   begin
      Id := Number (1);
      Expect ('=');
      Expect ('(');
      X := Number (1);
      Expect (',');
      Y := Number (1);
      Expect (')');
      Expect (',');
      if X > Width (Level) or else Y > Height (Level) then
         raise Constraint_Error with "Configured coordinates outside map";
      elsif Prefab_At (Level, X, Y) /= Kind then
         raise Constraint_Error with "Expected " & Kind'Image & " at configured coordinates";
      end if;
   end Read_Target;
begin
   case Section is
      when Switches =>
         Read_Target (Prefab_Registry.Switch);
         if (for some Item of Level.Switches => Item.Id = Id) then
            raise Constraint_Error with "Duplicate switch ID" & Id'Image;
         end if;
         if Switch_At (Level, X, Y).Id /= 0 then
            raise Constraint_Error with "Duplicate switch coordinates";
         end if;
         declare
            Name : constant String := Word;
            Item : Switch_Config := (Id => Id, X => X, Y => Y, others => <>);
            Initial : Natural;
         begin
            if Name = "TOGGLE" then
               Item.Mode := Toggle;
            elsif Name = "HOLD" then
               Item.Mode := Hold;
            elsif Name = "ONCE" then
               Item.Mode := Once;
            else
               raise Constraint_Error with "Unknown switch mode: " & Name;
            end if;
            Expect (',');
            Initial := Number;
            if Initial > 1 then
               raise Constraint_Error with "Initial switch state must be 0 or 1";
            end if;
            Item.Initially_On := Initial = 1;
            Level.Switches.Append (Item);
         end;
      when Doors =>
         Read_Target (Prefab_Registry.Gate_Door);
         if (for some Item of Level.Doors => Item.Id = Id) then
            raise Constraint_Error with "Duplicate door ID" & Id'Image;
         end if;
         if Door_At (Level, X, Y).Id /= 0 then
            raise Constraint_Error with "Duplicate door coordinates";
         end if;
         declare
            Name : constant String := Word;
            Item : Door_Config :=
              (Id => Id, X => X, Y => Y, Source_Line => Line_No, others => <>);
            Input : Positive;
         begin
            if Name = "AND" then
               Item.Condition := All_On;
            elsif Name = "OR" then
               Item.Condition := Any_On;
            elsif Name = "NOR" then
               Item.Condition := None_On;
            else
               raise Constraint_Error with "Unknown door condition: " & Name;
            end if;
            Expect ('(');
            loop
               Input := Number (1);
               if Item.Inputs.Contains (Input) then
                  raise Constraint_Error with "Duplicate door input" & Input'Image;
               end if;
               Item.Inputs.Append (Input);
               Skip_Spaces;
               exit when Pos > Line'Last or else Line (Pos) /= ',';
               Expect (',');
            end loop;
            Expect (')');
            Level.Doors.Append (Item);
         end;
      when Messages =>
         declare
            R : Message_Region;
         begin
            Expect ('(');
            R.X1 := Number (1);
            Expect (',');
            R.Y1 := Number (1);
            Expect (',');
            R.X2 := Number (1);
            Expect (',');
            R.Y2 := Number (1);
            Expect (')');
            Expect (',');
            R.Fade := Number;
            Expect ('=');
            Skip_Spaces;
            if R.X1 > R.X2 or else R.Y1 > R.Y2 or else R.X2 > Width (Level)
              or else R.Y2 > Height (Level)
            then
               raise Constraint_Error with "Message rectangle outside map or reversed";
            end if;
            if Line'Last - Pos + 1 > 60 then
               raise Constraint_Error with "Message exceeds 60 characters";
            end if;
            R.Text := To_Unbounded_String (Line (Pos .. Line'Last));
            Level.Regions.Append (R);
            return;
         end;
      when Settings =>
         declare
            Name : constant String := Word;
            Key : Setting_Key;
         begin
            begin
               Key := Setting_Key'Value (Name);
            exception
               when Constraint_Error =>
                  raise Constraint_Error with "Unsupported setting: " & Name;
            end;
            if Seen_Settings (Key) then
               raise Constraint_Error with "Duplicate setting: " & Name;
            end if;
            Expect ('=');
            case Key is
               when Walk_Ticks_Per_Cell =>
                  Level.Settings.Walk_Ticks_Per_Cell := Number (1);
               when Water_Walk_Ticks_Per_Cell =>
                  Level.Settings.Water_Walk_Ticks_Per_Cell := Number (1);
               when Shadow_Limit =>
                  Level.Settings.Shadow_Limit := Number;
            end case;
            Seen_Settings (Key) := True;
         end;
   end case;
   Skip_Spaces;
   if Pos <= Line'Last then
      raise Constraint_Error with "Unexpected text at column" & Pos'Image;
   end if;
end Parse_Entry;
