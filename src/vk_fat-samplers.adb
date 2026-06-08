pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Samplers is

   function To_Raw_Filter (F : Sampler_Filter) return Vk.Filter_T is
     (case F is
         when Nearest => Vk.FILTER_NEAREST,
         when Linear  => Vk.FILTER_LINEAR);

   function To_Raw_Address_Mode
     (A : Sampler_Address_Mode) return Vk.Sampler_Address_Mode_T is
     (case A is
         when Repeat          => Vk.SAMPLER_ADDRESS_MODE_REPEAT,
         when Mirrored_Repeat => Vk.SAMPLER_ADDRESS_MODE_MIRRORED_REPEAT,
         when Clamp_To_Edge   => Vk.SAMPLER_ADDRESS_MODE_CLAMP_TO_EDGE);

   function Create_Sampler
     (Device       : Vk_Safe.Safe_Device;
      Mag_Filter   : Sampler_Filter       := Linear;
      Min_Filter   : Sampler_Filter       := Linear;
      Address_Mode : Sampler_Address_Mode := Repeat) return Sampler
   is
      Mode : constant Vk.Sampler_Address_Mode_T :=
        To_Raw_Address_Mode (Address_Mode);
      Info : aliased Vk.Sampler_Create_Info_T :=
        (s_Type                   => Vk.STRUCTURE_TYPE_SAMPLER_CREATE_INFO,
         p_Next                   => System.Null_Address,
         flags                    => 0,
         mag_Filter               => To_Raw_Filter (Mag_Filter),
         min_Filter               => To_Raw_Filter (Min_Filter),
         mipmap_Mode              => Vk.SAMPLER_MIPMAP_MODE_LINEAR,
         address_Mode_U           => Mode,
         address_Mode_V           => Mode,
         address_Mode_W           => Mode,
         mip_Lod_Bias             => 0.0,
         anisotropy_Enable        => 0,
         max_Anisotropy           => 1.0,
         compare_Enable           => 0,
         compare_Op               => Vk.COMPARE_OP_ALWAYS,
         min_Lod                  => 0.0,
         max_Lod                  => 0.0,
         border_Color             => Vk.BORDER_COLOR_FLOAT_OPAQUE_BLACK,
         unnormalized_Coordinates => 0);
      Succeeded : Boolean;
   begin
      return S : Sampler do
         S.Dev := Device;
         Vk_Safe_Gen.Create_Sampler (Device, Info'Address, S.Handle, Succeeded);
         S.Valid := Succeeded;
         S.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Sampler;

   overriding procedure Finalize (S : in out Sampler) is
   begin
      if S.Valid then
         Vk_Safe_Gen.Destroy_Sampler (S.Dev, S.Handle);
         S.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Samplers;