pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Framebuffers is

   function Create_Framebuffer
     (Device        : Vk_Safe.Safe_Device;
      Pass          : Vk_Fat.Render_Passes.Render_Pass;
      Attachments   : View_Array;
      Width, Height : Interfaces.Unsigned_32;
      Layers        : Interfaces.Unsigned_32 := 1) return Framebuffer
   is
      type Raw_Handle_Array is
        array (Attachments'Range) of aliased Vk.Image_View_T;

      Raw : aliased Raw_Handle_Array;
   begin
      for I in Attachments'Range loop
         Raw (I) := Vk_Fat.Image_Views.Raw_Handle (Attachments (I).all);
      end loop;

      declare
         Info : aliased Vk.Framebuffer_Create_Info_T :=
           (s_Type           => Vk.STRUCTURE_TYPE_FRAMEBUFFER_CREATE_INFO,
            p_Next           => System.Null_Address,
            flags            => 0,
            render_Pass      => Vk_Fat.Render_Passes.Raw_Handle (Pass),
            attachment_Count => Interfaces.Unsigned_32 (Attachments'Length),
            p_Attachments    => Raw (Raw'First)'Address,
            width            => Width,
            height           => Height,
            layers           => Layers);
         Succeeded : Boolean;
      begin
         return F : Framebuffer do
            F.Dev := Device;
            Vk_Safe_Gen.Create_Framebuffer (Device, Info'Address, F.Handle, Succeeded);
            F.Valid := Succeeded;
            F.Stat  := (if Succeeded then Ok else Error);
         end return;
      end;
   end Create_Framebuffer;

   overriding procedure Finalize (F : in out Framebuffer) is
   begin
      if F.Valid then
         Vk_Safe_Gen.Destroy_Framebuffer (F.Dev, F.Handle);
         F.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Framebuffers;