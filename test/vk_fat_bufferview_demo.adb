--  Vk_Fat.Buffer_Views witness: a cross-handle subsystem forged through the
--  factory. A fat buffer (texel usage), then a fat view of it -- the view
--  reads the buffer's raw handle via the parent Raw_Handle escape hatch. Both
--  RAII-free in order: the view (declared last) finalizes first.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Buffer_Views;
with Vk_Fat.Images;

procedure Vk_Fat_Bufferview_Demo is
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
               --  Buffer first so it outlives the view (Finalize is reverse order).
               Buf : Vk_Fat.Buffer :=
                 Vk_Fat.Create_Buffer
                   (Dev, 1024,
                    (Vk_Fat.Uniform_Texel_Buffer => True, others => False));
               View : Vk_Fat.Buffer_Views.Buffer_View :=
                 Vk_Fat.Buffer_Views.Create_Buffer_View
                   (Device => Dev, Source => Buf,
                    Format => Vk_Fat.Images.R8G8B8A8_Unorm,
                    Offset => 0, Size => 1024);
            begin
               Put_Line ("buffer (1024 B, uniform_texel): valid="
                         & Boolean'Image (Buf.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Buf.Last_Status));
               Put_Line ("buffer view (R8G8B8A8_Unorm):   valid="
                         & Boolean'Image (View.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (View.Last_Status));
               Put_Line ("leaving scope -> view Finalizes, then buffer ...");
            end;
            Put_Line ("view + buffer destroyed by RAII, in order.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Bufferview_Demo;
