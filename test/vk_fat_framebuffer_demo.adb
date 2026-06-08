--  Vk_Fat.Framebuffers witness: the full composition -- a 256x256 colour image
--  -> image view -> framebuffer bound to a matching 1-attachment render pass,
--  all created on the GPU through MoltenVK and RAII-freed in reverse order.
--  Exercises BOTH cross-handle forms: the render pass by Raw_Handle and the
--  attachment views as a handle-array.

with Ada.Text_IO; use Ada.Text_IO;
with Interfaces;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Images;
with Vk_Fat.Image_Views;
with Vk_Fat.Render_Passes;
with Vk_Fat.Framebuffers;

procedure Vk_Fat_Framebuffer_Demo is
   use Vk_Fat.Render_Passes;
   use Vk_Fat.Framebuffers;
   Fmt  : constant Vk_Fat.Images.Image_Format := Vk_Fat.Images.B8G8R8A8_Unorm;
   W    : constant Interfaces.Unsigned_32 := 256;
   H    : constant Interfaces.Unsigned_32 := 256;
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
               Img : aliased Vk_Fat.Images.Image :=
                 Vk_Fat.Images.Create_Image
                   (Dev, W, H, Fmt,
                    (Vk_Fat.Images.Color_Attachment => True, others => False));
               RP : aliased Render_Pass :=
                 Create_Render_Pass
                   (Dev, (1 => (Format => Fmt, Kind => Color,
                                Load => Clear, Store => Store)));
               View : aliased Vk_Fat.Image_Views.Image_View :=
                 Vk_Fat.Image_Views.Create_Image_View (Dev, Img, Fmt);
               --  'Unchecked_Access: View is stack-local and the reference is
               --  call-transient (the framebuffer retains only its own handle).
               FB : Framebuffer :=
                 Create_Framebuffer (Dev, RP, (1 => View'Unchecked_Access), W, H);
            begin
               Put_Line ("image 256x256:  valid="
                         & Boolean'Image (Vk_Fat.Images.Is_Valid (Img)));
               Put_Line ("image view:     valid="
                         & Boolean'Image (Vk_Fat.Image_Views.Is_Valid (View)));
               Put_Line ("render pass:    valid=" & Boolean'Image (RP.Is_Valid));
               Put_Line ("framebuffer (1 attachment, 256x256): valid="
                         & Boolean'Image (FB.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (FB.Last_Status));
               Put_Line ("leaving scope -> Finalize destroys FB, view, pass, image ...");
            end;
            Put_Line ("all four destroyed by RAII, in reverse declaration order.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Framebuffer_Demo;
