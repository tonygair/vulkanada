--  Vk_Fat.Samplers runtime witness: an ergonomic sampler created on the GPU
--  through MoltenVK and RAII-freed on scope exit. One typed call sets the two
--  filters and the wrap mode; the other 14 VkSamplerCreateInfo fields take the
--  fat tier's defaults -- no hand-built C struct, no explicit destroy.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Samplers;

procedure Vk_Fat_Sampler_Demo is
   use Vk_Fat.Samplers;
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
               Smp : Sampler :=
                 Create_Sampler
                   (Device       => Dev,
                    Mag_Filter   => Linear,
                    Min_Filter   => Linear,
                    Address_Mode => Clamp_To_Edge);
            begin
               Put_Line ("sampler (linear/linear, clamp_to_edge): valid="
                         & Boolean'Image (Smp.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Smp.Last_Status));
               Put_Line ("leaving scope -> Finalize destroys it automatically ...");
            end;   --  <-- Smp.Finalize runs HERE: no explicit DestroySampler.
            Put_Line ("sampler destroyed by RAII.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Sampler_Demo;
