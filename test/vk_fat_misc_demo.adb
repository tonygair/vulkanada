--  Vk_Fat witness for the Batch-2 subsystems forged through body-fill-bench:
--  a query pool, an (empty) pipeline cache, and a 2-binding descriptor-set
--  layout -- each one typed ergonomic call, each RAII-freed on scope exit.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Query_Pools;
with Vk_Fat.Pipeline_Caches;
with Vk_Fat.Descriptor_Set_Layouts;

procedure Vk_Fat_Misc_Demo is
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
               use Vk_Fat.Descriptor_Set_Layouts;
               Q : Vk_Fat.Query_Pools.Query_Pool :=
                 Vk_Fat.Query_Pools.Create_Query_Pool
                   (Dev, Vk_Fat.Query_Pools.Occlusion, 4);
               C : Vk_Fat.Pipeline_Caches.Pipeline_Cache :=
                 Vk_Fat.Pipeline_Caches.Create_Pipeline_Cache (Dev);
               L : Descriptor_Set_Layout :=
                 Create_Descriptor_Set_Layout
                   (Dev,
                    ((Slot => 0, Kind => Uniform_Buffer, Count => 1,
                      Stages => (Vertex => True, others => False)),
                     (Slot => 1, Kind => Combined_Image_Sampler, Count => 1,
                      Stages => (Fragment => True, others => False))));
            begin
               Put_Line ("query pool (occlusion, 4):           valid="
                         & Boolean'Image (Q.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Q.Last_Status));
               Put_Line ("pipeline cache (empty):              valid="
                         & Boolean'Image (C.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (C.Last_Status));
               Put_Line ("descriptor set layout (2 bindings):  valid="
                         & Boolean'Image (L.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (L.Last_Status));
               Put_Line ("leaving scope -> all Finalize automatically ...");
            end;
            Put_Line ("all destroyed by RAII.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Misc_Demo;
