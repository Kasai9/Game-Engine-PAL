with Bedrock.Colors;

package Game_Text is
   procedure Initialize;
   procedure Draw (Text : String; X, Y : Integer; Scale : Positive;
                   Ink : Bedrock.Colors.Color := Bedrock.Colors.White);
end Game_Text;
