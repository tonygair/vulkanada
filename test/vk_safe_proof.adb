--  Proof witness: a SPARK client of Vk_Safe. gnatprove must discharge the
--  Is_Live preconditions at each call PURELY from the contracts -- proving the
--  usage is correct by construction. Uncomment the second Destroy and gnatprove
--  fails ("precondition might fail"): that is the moat, enforced at build time.

with Vk_Safe;
with Interfaces;

procedure Vk_Safe_Proof
  with SPARK_Mode => On
is
   Inst : Vk_Safe.Safe_Instance;
   OK   : Boolean;
   N    : Interfaces.Unsigned_32;
begin
   Vk_Safe.Create (Inst, OK);
   if OK then
      --  Create's Post (OK = Is_Live) + OK=True here => Is_Live (Inst) proven.
      Vk_Safe.Physical_Device_Count (Inst, N);   --  Pre Is_Live (Inst): proven
      declare
         Dev : Vk_Safe.Safe_Device;
         OK2 : Boolean;
      begin
         Vk_Safe.Create_Device (Inst, Dev, OK2); --  Pre Is_Live (Inst): proven dependency
         if OK2 then
            Vk_Safe.Destroy_Device (Dev);         --  Pre Is_Live (Dev): proven
         end if;
      end;
      Vk_Safe.Destroy (Inst);                     --  Pre Is_Live (Inst): proven
      --  Vk_Safe.Create_Device (Inst, ...);  --  WOULD NOT PROVE: Inst now dead
   end if;
end Vk_Safe_Proof;
