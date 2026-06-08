--  Body for Vk_Fat.Images. Forged from the spec via the body-fill pipeline,
--  mirroring the Buffer pattern-setter (vk_fat.adb). Trusted ergonomic glue
--  (SPARK off): marshals typed Ada -> raw C create-info and drives the
--  proven safe tier (Vk_Safe_Gen.Create_Image / Destroy_Image).

pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Images is

   use type Interfaces.Unsigned_32;

   --  Typed usage set -> the raw Vk 32-bit bitmask. The caller never sees bits.
   function To_Raw_Usage (U : Image_Usage_Set) return Vk.Image_Usage_Flags_T is
      R : Vk.Image_Usage_Flags_T := 0;
   begin
      if U (Transfer_Src)             then R := R or Vk.IMAGE_USAGE_TRANSFER_SRC_BIT;             end if;
      if U (Transfer_Dst)             then R := R or Vk.IMAGE_USAGE_TRANSFER_DST_BIT;             end if;
      if U (Sampled)                  then R := R or Vk.IMAGE_USAGE_SAMPLED_BIT;                  end if;
      if U (Storage)                  then R := R or Vk.IMAGE_USAGE_STORAGE_BIT;                  end if;
      if U (Color_Attachment)         then R := R or Vk.IMAGE_USAGE_COLOR_ATTACHMENT_BIT;         end if;
      if U (Depth_Stencil_Attachment) then R := R or Vk.IMAGE_USAGE_DEPTH_STENCIL_ATTACHMENT_BIT; end if;
      if U (Transient_Attachment)     then R := R or Vk.IMAGE_USAGE_TRANSIENT_ATTACHMENT_BIT;     end if;
      if U (Input_Attachment)         then R := R or Vk.IMAGE_USAGE_INPUT_ATTACHMENT_BIT;         end if;
      return R;
   end To_Raw_Usage;

   --  Curated Image_Format literal -> the corresponding Vk.Format_T constant.
   function To_Raw_Format (F : Image_Format) return Vk.Format_T is
     (case F is
         when R8_Unorm            => Vk.FORMAT_R8_UNORM,
         when R8G8B8A8_Unorm      => Vk.FORMAT_R8G8B8A8_UNORM,
         when R8G8B8A8_Srgb       => Vk.FORMAT_R8G8B8A8_SRGB,
         when B8G8R8A8_Unorm      => Vk.FORMAT_B8G8R8A8_UNORM,
         when B8G8R8A8_Srgb       => Vk.FORMAT_B8G8R8A8_SRGB,
         when R16G16B16A16_Sfloat => Vk.FORMAT_R16G16B16A16_SFLOAT,
         when R32G32B32A32_Sfloat => Vk.FORMAT_R32G32B32A32_SFLOAT,
         when D16_Unorm           => Vk.FORMAT_D16_UNORM,
         when D32_Sfloat          => Vk.FORMAT_D32_SFLOAT,
         when D24_Unorm_S8_Uint   => Vk.FORMAT_D24_UNORM_S8_UINT);

   function Create_Image
     (Device        : Vk_Safe.Safe_Device;
      Width, Height : Interfaces.Unsigned_32;
      Format        : Image_Format;
      Usage         : Image_Usage_Set) return Image
   is
      Info : aliased Vk.Image_Create_Info_T :=
        (s_Type                   => Vk.STRUCTURE_TYPE_IMAGE_CREATE_INFO,
         p_Next                   => System.Null_Address,
         flags                    => 0,
         image_Type               => Vk.IMAGE_TYPE_2D,
         format                   => To_Raw_Format (Format),
         extent                   => (width => Width, height => Height, depth => 1),
         mip_Levels               => 1,
         array_Layers             => 1,
         samples                  => Vk.SAMPLE_COUNT_1_BIT,
         tiling                   => Vk.IMAGE_TILING_OPTIMAL,
         usage                    => To_Raw_Usage (Usage),
         sharing_Mode             => Vk.SHARING_MODE_EXCLUSIVE,
         queue_Family_Index_Count => 0,
         p_Queue_Family_Indices   => System.Null_Address,
         initial_Layout           => Vk.IMAGE_LAYOUT_UNDEFINED);
      Succeeded : Boolean;
   begin
      return Img : Image do
         Img.Dev := Device;
         Vk_Safe_Gen.Create_Image (Device, Info'Address, Img.Handle, Succeeded);
         Img.Valid := Succeeded;
         Img.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Image;

   overriding procedure Finalize (Img : in out Image) is
   begin
      if Img.Valid then
         Vk_Safe_Gen.Destroy_Image (Img.Dev, Img.Handle);
         Img.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Images;
