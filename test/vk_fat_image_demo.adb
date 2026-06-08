--  Vk_Fat.Images runtime witness: the ergonomic ("fat") tier creating a real
--  VkImage on the GPU through MoltenVK, then RAII-freeing it on scope exit.
--  Mirrors the Buffer witness (vk_fat_demo) for the second forged subsystem.
--  Contrast the thin tier: there the caller hand-builds a VkImageCreateInfo,
--  sets s_Type/p_Next, fills imageType/extent/mips/layers/samples/tiling, ORs
--  raw usage bits, and passes System.Address. Here it is one typed call.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Images;

procedure Vk_Fat_Image_Demo is
   Inst : Vk_Safe.Safe_Instance;
   OK   : Boolean;
begin
   Vk_Safe.Create (Inst, OK);
   Put_Line ("instance: " & (if OK then "live" else "FAILED"));
   if OK then
      declare
         Dev : Vk_Safe.Safe_Device;
         OK2 : Boolean;
      begin
         Vk_Safe.Create_Device (Inst, Dev, OK2);
         Put_Line ("device:   " & (if OK2 then "live" else "FAILED"));
         if OK2 then
            declare
               --  One ergonomic call: width/height + a typed format + a typed
               --  usage set. No VkImageCreateInfo, no s_Type, no raw bitmask,
               --  no System.Address -- and the defaults (2D, 1 mip, 1 layer,
               --  1 sample, optimal tiling) are applied for you.
               Tex : Vk_Fat.Images.Image :=
                 Vk_Fat.Images.Create_Image
                   (Device => Dev,
                    Width  => 256,
                    Height => 256,
                    Format => Vk_Fat.Images.B8G8R8A8_Unorm,
                    Usage  => (Vk_Fat.Images.Color_Attachment => True,
                               Vk_Fat.Images.Sampled          => True,
                               others                         => False));
            begin
               Put_Line ("fat image (256x256, B8G8R8A8_Unorm, color_attachment|sampled): valid="
                         & Boolean'Image (Tex.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Tex.Last_Status));
               Put_Line ("leaving scope -> Finalize destroys it automatically ...");
            end;   --  <-- Tex.Finalize runs HERE: no explicit DestroyImage.
            Put_Line ("image destroyed by RAII.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Image_Demo;
