--  Runtime demo: the verified Vk_Safe wrapper driving the real M5 GPU.
--  (SPARK_Mode Off only because of the Text_IO; the safety contract it relies
--  on is proven separately in vk_safe_proof.adb.)

with Ada.Text_IO; use Ada.Text_IO;
with Interfaces;  use Interfaces;
with Vk_Safe;

procedure Vk_Safe_Demo is
   Inst : Vk_Safe.Safe_Instance;
   OK   : Boolean;
   N    : Interfaces.Unsigned_32 := 0;
begin
   Vk_Safe.Create (Inst, OK);
   if OK then
      Vk_Safe.Physical_Device_Count (Inst, N);
      Put_Line ("Vk_Safe: instance live, physical devices =" & Interfaces.Unsigned_32'Image (N));
      declare
         Dev : Vk_Safe.Safe_Device;
         OK2 : Boolean;
      begin
         Vk_Safe.Create_Device (Inst, Dev, OK2);
         if OK2 then
            Put_Line ("Vk_Safe: logical DEVICE created on the M5 (from a verified-live instance).");
            Vk_Safe.Destroy_Device (Dev);
            Put_Line ("Vk_Safe: device destroyed.");
         else
            Put_Line ("Vk_Safe: device create failed.");
         end if;
      end;
      Vk_Safe.Destroy (Inst);
      Put_Line ("Vk_Safe: instance destroyed -- any further use is now a PROOF error.");
   else
      Put_Line ("Vk_Safe: create failed.");
   end if;
end Vk_Safe_Demo;
