pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Descriptor_Set_Layouts is

   use type Interfaces.Unsigned_32;

   --  Typed stage set -> the raw Vk 32-bit bitmask. The caller never sees bits.
   function To_Raw_Stages (S : Shader_Stage_Set) return Vk.Shader_Stage_Flags_T is
      R : Vk.Shader_Stage_Flags_T := 0;
   begin
      if S (Vertex)   then R := R or Vk.SHADER_STAGE_VERTEX_BIT;   end if;
      if S (Fragment) then R := R or Vk.SHADER_STAGE_FRAGMENT_BIT; end if;
      if S (Compute)  then R := R or Vk.SHADER_STAGE_COMPUTE_BIT;  end if;
      return R;
   end To_Raw_Stages;

   --  Typed descriptor kind -> the raw Vk enum value.
   function To_Raw_Kind (K : Descriptor_Kind) return Vk.Descriptor_Type_T is
   begin
      case K is
         when Combined_Image_Sampler => return Vk.DESCRIPTOR_TYPE_COMBINED_IMAGE_SAMPLER;
         when Sampled_Image          => return Vk.DESCRIPTOR_TYPE_SAMPLED_IMAGE;
         when Storage_Image          => return Vk.DESCRIPTOR_TYPE_STORAGE_IMAGE;
         when Uniform_Buffer         => return Vk.DESCRIPTOR_TYPE_UNIFORM_BUFFER;
         when Storage_Buffer         => return Vk.DESCRIPTOR_TYPE_STORAGE_BUFFER;
      end case;
   end To_Raw_Kind;

   function Create_Descriptor_Set_Layout
     (Device   : Vk_Safe.Safe_Device;
      Bindings : Binding_Array) return Descriptor_Set_Layout
   is
      type Raw_Binding_Array is
        array (1 .. Bindings'Length) of aliased Vk.Descriptor_Set_Layout_Binding_T;

      Raw_Bindings : aliased Raw_Binding_Array;
      J            : Positive := 1;
   begin
      for I in Bindings'Range loop
         Raw_Bindings (J) :=
           (binding              => Bindings (I).Slot,
            descriptor_Type      => To_Raw_Kind (Bindings (I).Kind),
            descriptor_Count     => Bindings (I).Count,
            stage_Flags          => To_Raw_Stages (Bindings (I).Stages),
            p_Immutable_Samplers => System.Null_Address);
         J := J + 1;
      end loop;

      declare
         Info : aliased Vk.Descriptor_Set_Layout_Create_Info_T :=
           (s_Type        => Vk.STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO,
            p_Next        => System.Null_Address,
            flags         => 0,
            binding_Count => Interfaces.Unsigned_32 (Bindings'Length),
            p_Bindings    => Raw_Bindings'Address);
         Succeeded : Boolean;
      begin
         return L : Descriptor_Set_Layout do
            L.Dev := Device;
            Vk_Safe_Gen.Create_Descriptor_Set_Layout (Device, Info'Address, L.Handle, Succeeded);
            L.Valid := Succeeded;
            L.Stat  := (if Succeeded then Ok else Error);
         end return;
      end;
   end Create_Descriptor_Set_Layout;

   overriding procedure Finalize (L : in out Descriptor_Set_Layout) is
   begin
      if L.Valid then
         Vk_Safe_Gen.Destroy_Descriptor_Set_Layout (L.Dev, L.Handle);
         L.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Descriptor_Set_Layouts;