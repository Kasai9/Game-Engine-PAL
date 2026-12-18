package Settings_Overlay is
   procedure Open;
   function Is_Open return Boolean;
   procedure Poll;
   procedure Draw (Limit, Shadows : Natural);
   function Changed return Boolean;
   function Status return String;
end Settings_Overlay;
