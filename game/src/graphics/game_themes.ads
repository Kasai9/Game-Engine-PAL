package Game_Themes is
   Theme_Root : constant String := "game/assets/themes";
   procedure Discover (Root : String := Theme_Root);
   function Current return String;
   function Count return Positive;
   procedure Choose (Name : String);
   procedure Cycle (Direction : Integer);
end Game_Themes;
