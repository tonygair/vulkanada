--  Vk_Fat synchronization-primitives witness: fence + semaphore + event, the
--  three forged sync subsystems, each created on the GPU through MoltenVK and
--  RAII-freed on scope exit. One typed call apiece -- no VkXxxCreateInfo, no
--  s_Type, no System.Address, no explicit destroy.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Fences;
with Vk_Fat.Semaphores;
with Vk_Fat.Events;

procedure Vk_Fat_Sync_Demo is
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
               Done   : Vk_Fat.Fences.Fence :=
                          Vk_Fat.Fences.Create_Fence (Dev, Signaled => True);
               Ready  : Vk_Fat.Semaphores.Semaphore :=
                          Vk_Fat.Semaphores.Create_Semaphore (Dev);
               Marker : Vk_Fat.Events.Event :=
                          Vk_Fat.Events.Create_Event (Dev);
            begin
               Put_Line ("fence (signaled): valid="
                         & Boolean'Image (Done.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Done.Last_Status));
               Put_Line ("semaphore:        valid="
                         & Boolean'Image (Ready.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Ready.Last_Status));
               Put_Line ("event:            valid="
                         & Boolean'Image (Marker.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Marker.Last_Status));
               Put_Line ("leaving scope -> all three Finalize automatically ...");
            end;   --  <-- three Finalize calls run HERE, in reverse order.
            Put_Line ("sync primitives destroyed by RAII.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Sync_Demo;
