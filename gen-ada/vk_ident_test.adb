with Ada.Text_IO;   use Ada.Text_IO;
with Vk_Ident_Pkg;  use Vk_Ident_Pkg;
procedure Vk_Ident_Test is
   Fails : Natural := 0;
   procedure Check (Vk, Expect : String) is
      R   : constant Ada_Identifier := To_Ada_Identifier (Vk);
      Got : constant String := R.Chars (1 .. R.Last);
   begin
      if Got = Expect then
         Put_Line ("  ok    " & Vk & " -> " & Got);
      else
         Fails := Fails + 1;
         Put_Line ("  FAIL  " & Vk & " -> '" & Got & "' (expected '" & Expect & "')");
      end if;
   end Check;
begin
   Check ("VkStructureType", "Structure_Type");
   Check ("VK_SUCCESS",      "SUCCESS");
   Check ("VkImageView",     "Image_View");
   Check ("VkBuffer",        "Buffer");
   Check ("VkColorSpaceKHR", "Color_Space_KHR");
   Check ("VkResult",        "Result");
   Put_Line (if Fails = 0 then "ALL CORRECT -- forged body is safe AND right."
             else Natural'Image (Fails) & " mismatch(es)");
end Vk_Ident_Test;
