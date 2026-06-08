pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Image_Views is

   function To_Raw_Format (F : Vk_Fat.Images.Image_Format) return Vk.Format_T is
   begin
      return Vk.Format_T (Vk_Fat.Images.Image_Format'Pos (F));
   end To_Raw_Format;

   function Aspect_Of (F : Vk_Fat.Images.Image_Format) return Vk.Image_Aspect_Flags_T is
      pragma Unreferenced (F);
   begin
      return Vk.IMAGE_ASPECT_COLOR_BIT;
   end Aspect_Of;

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
         subresource_Range => (aspect_Mask      => Aspect_Of (Format),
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