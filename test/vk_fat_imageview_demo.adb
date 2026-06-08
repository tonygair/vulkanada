--  Vk_Fat.Image_Views runtime witness: the first CROSS-HANDLE subsystem driven
--  to the GPU. We make a real VkImage (fat), then a fat image view *of it* --
--  the view reads the image's raw handle through the safe layer's escape hatch.
--  Both RAII-free on scope exit, in the right order: the view (declared last)
--  finalizes first, then the image.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Images;
with Vk_Fat.Image_Views;

procedure Vk_Fat_Imageview_Demo is
   use Vk_Fat.Images;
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
               --  Image first so it outlives the view (Finalize is reverse order).
               Img  : Vk_Fat.Images.Image :=
                 Create_Image (Dev, 256, 256, B8G8R8A8_Unorm,
                               (Color_Attachment => True, Sampled => True,
                                others           => False));
               View : Vk_Fat.Image_Views.Image_View :=
                 Vk_Fat.Image_Views.Create_Image_View
                   (Device => Dev, Source => Img, Format => B8G8R8A8_Unorm);
            begin
               Put_Line ("image:      valid=" & Boolean'Image (Img.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Img.Last_Status));
               Put_Line ("image view: valid=" & Boolean'Image (View.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (View.Last_Status));
               Put_Line ("leaving scope -> view Finalizes, then image ...");
            end;
            Put_Line ("view + image destroyed by RAII, in order.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Imageview_Demo;
