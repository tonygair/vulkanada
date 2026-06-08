--  Vk_Fat.Render_Passes witness: a single-subpass render pass with one colour
--  attachment, created on the GPU through MoltenVK and RAII-freed on scope
--  exit. One typed call -- no VkRenderPassCreateInfo, no hand-built attachment
--  / subpass / reference arrays.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Render_Passes;
with Vk_Fat.Images;

procedure Vk_Fat_Renderpass_Demo is
   use Vk_Fat.Render_Passes;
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
               RP : Render_Pass :=
                 Create_Render_Pass
                   (Dev,
                    (1 => (Format => Vk_Fat.Images.B8G8R8A8_Unorm,
                           Kind   => Color,
                           Load   => Clear,
                           Store  => Store)));
            begin
               Put_Line ("render pass (1 colour attachment, clear/store): valid="
                         & Boolean'Image (RP.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (RP.Last_Status));
               Put_Line ("leaving scope -> Finalize destroys it automatically ...");
            end;
            Put_Line ("render pass destroyed by RAII.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Renderpass_Demo;
