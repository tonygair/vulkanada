--  Body for Vk_Fat.Query_Pools. Trusted ergonomic glue (SPARK off): it
--  marshals the typed Ada kind/count -> the raw C create-info and drives
--  the proven safe tier underneath.

pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Query_Pools is

   use type Interfaces.Unsigned_32;

   --  Typed query kind -> the raw Vk query-type enum. The caller never sees
   --  the underlying integer code.
   function To_Raw_Kind (K : Query_Kind) return Vk.Query_Type_T is
   begin
      case K is
         when Occlusion           => return Vk.QUERY_TYPE_OCCLUSION;
         when Timestamp           => return Vk.QUERY_TYPE_TIMESTAMP;
         when Pipeline_Statistics => return Vk.QUERY_TYPE_PIPELINE_STATISTICS;
      end case;
   end To_Raw_Kind;

   function Create_Query_Pool
     (Device : Vk_Safe.Safe_Device;
      Kind   : Query_Kind;
      Count  : Interfaces.Unsigned_32) return Query_Pool
   is
      Info : aliased Vk.Query_Pool_Create_Info_T :=
        (s_Type               => Vk.STRUCTURE_TYPE_QUERY_POOL_CREATE_INFO,
         p_Next               => System.Null_Address,
         flags                => 0,
         query_Type           => To_Raw_Kind (Kind),
         query_Count          => Count,
         pipeline_Statistics  => 0);
      Succeeded : Boolean;
   begin
      return Q : Query_Pool do
         Q.Dev := Device;
         Vk_Safe_Gen.Create_Query_Pool (Device, Info'Address, Q.Handle, Succeeded);
         Q.Valid := Succeeded;
         Q.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Query_Pool;

   overriding procedure Finalize (Q : in out Query_Pool) is
   begin
      if Q.Valid then
         Vk_Safe_Gen.Destroy_Query_Pool (Q.Dev, Q.Handle);
         Q.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Query_Pools;