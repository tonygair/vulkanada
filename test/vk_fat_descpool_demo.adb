--  Vk_Fat.Descriptor_Pools runtime witness: an ergonomic descriptor pool whose
--  capacity is given as a plain Ada array -- the fat tier marshals it to the C
--  VkDescriptorPoolSize[] (pointer + count) and the pool frees itself on scope
--  exit. The first array-marshalling subsystem driven to the real GPU.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Descriptor_Pools;

procedure Vk_Fat_Descpool_Demo is
   use Vk_Fat.Descriptor_Pools;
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
               --  Capacity as a plain Ada array -- two kinds, marshalled for us.
               Pool : Descriptor_Pool :=
                 Create_Descriptor_Pool
                   (Device   => Dev,
                    Max_Sets => 4,
                    Sizes    => ((Uniform_Buffer,         4),
                                 (Combined_Image_Sampler, 8)));
            begin
               Put_Line ("descriptor pool (max 4 sets; 4 UBO + 8 sampler): valid="
                         & Boolean'Image (Pool.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Pool.Last_Status));
               Put_Line ("leaving scope -> Finalize destroys it automatically ...");
            end;   --  <-- Pool.Finalize runs HERE: no explicit DestroyDescriptorPool.
            Put_Line ("descriptor pool destroyed by RAII.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Descpool_Demo;
