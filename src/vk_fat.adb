--  Body for Vk_Fat. PATTERN-SETTER bootstrap (hand-authored to validate the
--  .ads shape); the rollout across the other subsystems is forged from their
--  specs via the body-fill pipeline. Trusted ergonomic glue (SPARK off): it
--  marshals typed Ada -> the raw C create-info and drives the proven safe tier.

pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat is

   use type Interfaces.Unsigned_32;

   --  Typed usage set -> the raw Vk 32-bit bitmask. The caller never sees bits.
   function To_Raw_Usage (U : Buffer_Usage_Set) return Vk.Buffer_Usage_Flags_T is
      R : Vk.Buffer_Usage_Flags_T := 0;
   begin
      if U (Transfer_Src)         then R := R or Vk.BUFFER_USAGE_TRANSFER_SRC_BIT;          end if;
      if U (Transfer_Dst)         then R := R or Vk.BUFFER_USAGE_TRANSFER_DST_BIT;          end if;
      if U (Uniform_Texel_Buffer) then R := R or Vk.BUFFER_USAGE_UNIFORM_TEXEL_BUFFER_BIT;  end if;
      if U (Storage_Texel_Buffer) then R := R or Vk.BUFFER_USAGE_STORAGE_TEXEL_BUFFER_BIT;  end if;
      if U (Uniform_Buffer)       then R := R or Vk.BUFFER_USAGE_UNIFORM_BUFFER_BIT;         end if;
      if U (Storage_Buffer)       then R := R or Vk.BUFFER_USAGE_STORAGE_BUFFER_BIT;         end if;
      if U (Index_Buffer)         then R := R or Vk.BUFFER_USAGE_INDEX_BUFFER_BIT;           end if;
      if U (Vertex_Buffer)        then R := R or Vk.BUFFER_USAGE_VERTEX_BUFFER_BIT;          end if;
      if U (Indirect_Buffer)      then R := R or Vk.BUFFER_USAGE_INDIRECT_BUFFER_BIT;        end if;
      return R;
   end To_Raw_Usage;

   function Create_Buffer
     (Device : Vk_Safe.Safe_Device;
      Size   : Interfaces.Unsigned_64;
      Usage  : Buffer_Usage_Set) return Buffer
   is
      Info : aliased Vk.Buffer_Create_Info_T :=
        (s_Type                   => Vk.STRUCTURE_TYPE_BUFFER_CREATE_INFO,
         p_Next                   => System.Null_Address,
         flags                    => 0,
         size                     => Size,
         usage                    => To_Raw_Usage (Usage),
         sharing_Mode             => Vk.SHARING_MODE_EXCLUSIVE,
         queue_Family_Index_Count => 0,
         p_Queue_Family_Indices   => System.Null_Address);
      Succeeded : Boolean;
   begin
      return B : Buffer do
         B.Dev := Device;
         Vk_Safe_Gen.Create_Buffer (Device, Info'Address, B.Handle, Succeeded);
         B.Valid := Succeeded;
         B.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Buffer;

   overriding procedure Finalize (B : in out Buffer) is
   begin
      if B.Valid then
         Vk_Safe_Gen.Destroy_Buffer (B.Dev, B.Handle);
         B.Valid := False;
      end if;
   end Finalize;

end Vk_Fat;
