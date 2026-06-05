--  Proof witness for the GENERATED safe layer: a Safe_Buffer used correctly
--  through the whole resource chain. gnatprove must discharge every Pre --
--  Create_Buffer needs a live device, Destroy_Buffer needs both live -- so the
--  generated wrappers carry the same proof guarantees as the hand-written ones.
with Vk_Safe;
with Vk_Safe_Gen;
with System;
procedure Vk_Safe_Gen_Proof with SPARK_Mode => On is
   Inst : Vk_Safe.Safe_Instance;
   OK   : Boolean;
begin
   Vk_Safe.Create (Inst, OK);
   if OK then
      declare
         Dev : Vk_Safe.Safe_Device;
         OKd : Boolean;
      begin
         Vk_Safe.Create_Device (Inst, Dev, OKd);
         if OKd then
            declare
               Buf : Vk_Safe_Gen.Safe_Buffer;
               OKb : Boolean;
            begin
               Vk_Safe_Gen.Create_Buffer (Dev, System.Null_Address, Buf, OKb); -- Pre Is_Live(Dev)
               if OKb then
                  Vk_Safe_Gen.Destroy_Buffer (Dev, Buf);  -- Pre Is_Live(Dev) and Is_Live(Buf)
               end if;
            end;
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
   end if;
end Vk_Safe_Gen_Proof;
