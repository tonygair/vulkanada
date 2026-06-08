--  Vk_Fat.Command_Pools runtime witness: an ergonomic command pool created on
--  the GPU through MoltenVK and RAII-freed on scope exit. One typed call --
--  no VkCommandPoolCreateInfo, no s_Type, no raw flag bits, no explicit
--  destroy. Queue family 0 is the device's graphics/universal family.

with Ada.Text_IO; use Ada.Text_IO;
with Vk_Safe;
with Vk_Fat;
with Vk_Fat.Command_Pools;

procedure Vk_Fat_Cmdpool_Demo is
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
               Pool : Vk_Fat.Command_Pools.Command_Pool :=
                 Vk_Fat.Command_Pools.Create_Command_Pool
                   (Device       => Dev,
                    Queue_Family => 0,
                    Flags        =>
                      (Vk_Fat.Command_Pools.Reset_Command_Buffer => True,
                       others                                    => False));
            begin
               Put_Line ("command pool (family 0, reset_command_buffer): valid="
                         & Boolean'Image (Pool.Is_Valid)
                         & ", status=" & Vk_Fat.Status'Image (Pool.Last_Status));
               Put_Line ("leaving scope -> Finalize destroys it automatically ...");
            end;   --  <-- Pool.Finalize runs HERE: no explicit DestroyCommandPool.
            Put_Line ("command pool destroyed by RAII.");
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("device + instance destroyed cleanly. no leak, no explicit free.");
   end if;
end Vk_Fat_Cmdpool_Demo;
