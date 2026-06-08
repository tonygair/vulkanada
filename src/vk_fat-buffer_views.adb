pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Buffer_Views is

   use type Interfaces.Unsigned_32;

   --  Curated typed format -> raw Vk.Format_T. Hand-authored ten-entry table;
   --  full ~200-entry parity is a generator deliverable, never extended here.
   function To_Raw_Format (F : Vk_Fat.Images.Image_Format) return Vk.Format_T is
      use Vk_Fat.Images;
   begin
      case F is
         when R8_Unorm            => return Vk.FORMAT_R8_UNORM;
         when R8G8B8A8_Unorm      => return Vk.FORMAT_R8G8B8A8_UNORM;
         when R8G8B8A8_Srgb       => return Vk.FORMAT_R8G8B8A8_SRGB;
         when B8G8R8A8_Unorm      => return Vk.FORMAT_B8G8R8A8_UNORM;
         when B8G8R8A8_Srgb       => return Vk.FORMAT_B8G8R8A8_SRGB;
         when R16G16B16A16_Sfloat => return Vk.FORMAT_R16G16B16A16_SFLOAT;
         when R32G32B32A32_Sfloat => return Vk.FORMAT_R32G32B32A32_SFLOAT;
         when D16_Unorm           => return Vk.FORMAT_D16_UNORM;
         when D32_Sfloat          => return Vk.FORMAT_D32_SFLOAT;
         when D24_Unorm_S8_Uint   => return Vk.FORMAT_D24_UNORM_S8_UINT;
      end case;
   end To_Raw_Format;

   function Create_Buffer_View
     (Device : Vk_Safe.Safe_Device;
      Source : Buffer;
      Format : Vk_Fat.Images.Image_Format;
      Offset : Interfaces.Unsigned_64 := 0;
      Size   : Interfaces.Unsigned_64) return Buffer_View
   is
      Info : aliased Vk.Buffer_View_Create_Info_T :=
        (s_Type  => Vk.STRUCTURE_TYPE_BUFFER_VIEW_CREATE_INFO,
         p_Next  => System.Null_Address,
         flags   => 0,
         buffer  => Raw_Handle (Source),
         format  => To_Raw_Format (Format),
         offset  => Offset,
         range_F => Size);
      Succeeded : Boolean;
   begin
      return V : Buffer_View do
         V.Dev := Device;
         Vk_Safe_Gen.Create_Buffer_View (Device, Info'Address, V.Handle, Succeeded);
         V.Valid := Succeeded;
         V.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Buffer_View;

   overriding procedure Finalize (V : in out Buffer_View) is
   begin
      if V.Valid then
         Vk_Safe_Gen.Destroy_Buffer_View (V.Dev, V.Handle);
         V.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Buffer_Views;