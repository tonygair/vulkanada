pragma Ada_2022;

with System;

package body Vk_Fat.Image_Views is

   use type Interfaces.Unsigned_32;

   --  Curated typed format -> raw Vk.Format_T. Hand-authored ten-entry table;
   --  full ~200-entry parity is a generator deliverable, never extended here.
   function To_Raw_Format (F : Vk_Fat.Images.Image_Format) return Vk.Format_T is
   begin
      case F is
         when Vk_Fat.Images.R8_Unorm            => return Vk.FORMAT_R8_UNORM;
         when Vk_Fat.Images.R8G8B8A8_Unorm      => return Vk.FORMAT_R8G8B8A8_UNORM;
         when Vk_Fat.Images.R8G8B8A8_Srgb       => return Vk.FORMAT_R8G8B8A8_SRGB;
         when Vk_Fat.Images.B8G8R8A8_Unorm      => return Vk.FORMAT_B8G8R8A8_UNORM;
         when Vk_Fat.Images.B8G8R8A8_Srgb       => return Vk.FORMAT_B8G8R8A8_SRGB;
         when Vk_Fat.Images.R16G16B16A16_Sfloat => return Vk.FORMAT_R16G16B16A16_SFLOAT;
         when Vk_Fat.Images.R32G32B32A32_Sfloat => return Vk.FORMAT_R32G32B32A32_SFLOAT;
         when Vk_Fat.Images.D16_Unorm           => return Vk.FORMAT_D16_UNORM;
         when Vk_Fat.Images.D32_Sfloat          => return Vk.FORMAT_D32_SFLOAT;
         when Vk_Fat.Images.D24_Unorm_S8_Uint   => return Vk.FORMAT_D24_UNORM_S8_UINT;
      end case;
   end To_Raw_Format;

   --  Derive the view's aspect mask from its format: depth-only, depth+stencil,
   --  or colour. Hand-authored alongside the curated format table above.
   function To_Aspect (F : Vk_Fat.Images.Image_Format) return Vk.Image_Aspect_Flags_T is
   begin
      case F is
         when Vk_Fat.Images.D16_Unorm
            | Vk_Fat.Images.D32_Sfloat =>
            return Vk.IMAGE_ASPECT_DEPTH_BIT;
         when Vk_Fat.Images.D24_Unorm_S8_Uint =>
            return Vk.IMAGE_ASPECT_DEPTH_BIT or Vk.IMAGE_ASPECT_STENCIL_BIT;
         when others =>
            return Vk.IMAGE_ASPECT_COLOR_BIT;
      end case;
   end To_Aspect;

   function Create_Image_View
     (Device : Vk_Safe.Safe_Device;
      Source : Vk_Fat.Images.Image;
      Format : Vk_Fat.Images.Image_Format) return Image_View
   is
      Info : aliased Vk.Image_View_Create_Info_T :=
        (s_Type            => Vk.STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO,
         p_Next            => System.Null_Address,
         flags             => 0,
         image             => Vk_Fat.Images.Raw_Handle (Source),
         view_Type         => Vk.IMAGE_VIEW_TYPE_2D,
         format            => To_Raw_Format (Format),
         components        => (r => Vk.COMPONENT_SWIZZLE_IDENTITY,
                               g => Vk.COMPONENT_SWIZZLE_IDENTITY,
                               b => Vk.COMPONENT_SWIZZLE_IDENTITY,
                               a => Vk.COMPONENT_SWIZZLE_IDENTITY),
         subresource_Range => (aspect_Mask      => To_Aspect (Format),
                               base_Mip_Level   => 0,
                               level_Count      => 1,
                               base_Array_Layer => 0,
                               layer_Count      => 1));
      Succeeded : Boolean;
   begin
      return V : Image_View do
         V.Dev := Device;
         Vk_Safe_Gen.Create_Image_View (Device, Info'Address, V.Handle, Succeeded);
         V.Valid := Succeeded;
         V.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Image_View;

   overriding procedure Finalize (V : in out Image_View) is
   begin
      if V.Valid then
         Vk_Safe_Gen.Destroy_Image_View (V.Dev, V.Handle);
         V.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Image_Views;