pragma Ada_2022;

with System;
with Vk;

package body Vk_Fat.Render_Passes is

   use type Interfaces.Unsigned_32;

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

   function To_Raw_Load (L : Load_Op) return Vk.Attachment_Load_Op_T is
   begin
      case L is
         when Clear     => return Vk.ATTACHMENT_LOAD_OP_CLEAR;
         when Load      => return Vk.ATTACHMENT_LOAD_OP_LOAD;
         when Dont_Care => return Vk.ATTACHMENT_LOAD_OP_DONT_CARE;
      end case;
   end To_Raw_Load;

   function To_Raw_Store (S : Store_Op) return Vk.Attachment_Store_Op_T is
   begin
      case S is
         when Store     => return Vk.ATTACHMENT_STORE_OP_STORE;
         when Dont_Care => return Vk.ATTACHMENT_STORE_OP_DONT_CARE;
      end case;
   end To_Raw_Store;

   function Create_Render_Pass
     (Device      : Vk_Safe.Safe_Device;
      Attachments : Attachment_Array) return Render_Pass
   is
      Color_Count : Natural := 0;
      Depth_Count : Natural := 0;
   begin
      for I in Attachments'Range loop
         case Attachments (I).Kind is
            when Color => Color_Count := Color_Count + 1;
            when Depth => Depth_Count := Depth_Count + 1;
         end case;
      end loop;

      declare
         Descs      : array (Attachments'Range) of aliased Vk.Attachment_Description_T;
         Color_Refs : array (1 .. Color_Count) of aliased Vk.Attachment_Reference_T;
         Depth_Ref  : aliased Vk.Attachment_Reference_T :=
           (attachment => 0,
            layout     => Vk.IMAGE_LAYOUT_DEPTH_STENCIL_ATTACHMENT_OPTIMAL);
         Has_Depth  : Boolean := False;
         Color_Idx  : Natural := 0;
         Sub        : aliased Vk.Subpass_Description_T;
         Info       : aliased Vk.Render_Pass_Create_Info_T;
         Succeeded  : Boolean;
      begin
         for I in Attachments'Range loop
            Descs (I) :=
              (flags            => 0,
               format           => To_Raw_Format (Attachments (I).Format),
               samples          => Vk.SAMPLE_COUNT_1_BIT,
               load_Op          => To_Raw_Load (Attachments (I).Load),
               store_Op         => To_Raw_Store (Attachments (I).Store),
               stencil_Load_Op  => Vk.ATTACHMENT_LOAD_OP_DONT_CARE,
               stencil_Store_Op => Vk.ATTACHMENT_STORE_OP_DONT_CARE,
               initial_Layout   => Vk.IMAGE_LAYOUT_UNDEFINED,
               final_Layout     =>
                 (if Attachments (I).Kind = Color
                  then Vk.IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL
                  else Vk.IMAGE_LAYOUT_DEPTH_STENCIL_ATTACHMENT_OPTIMAL));

            case Attachments (I).Kind is
               when Color =>
                  Color_Idx := Color_Idx + 1;
                  Color_Refs (Color_Idx) :=
                    (attachment => Interfaces.Unsigned_32 (I - Attachments'First),
                     layout     => Vk.IMAGE_LAYOUT_COLOR_ATTACHMENT_OPTIMAL);
               when Depth =>
                  if not Has_Depth then
                     Depth_Ref :=
                       (attachment => Interfaces.Unsigned_32 (I - Attachments'First),
                        layout     => Vk.IMAGE_LAYOUT_DEPTH_STENCIL_ATTACHMENT_OPTIMAL);
                     Has_Depth := True;
                  end if;
            end case;
         end loop;

         Sub :=
           (flags                      => 0,
            pipeline_Bind_Point        => Vk.PIPELINE_BIND_POINT_GRAPHICS,
            input_Attachment_Count     => 0,
            p_Input_Attachments        => System.Null_Address,
            color_Attachment_Count     => Interfaces.Unsigned_32 (Color_Refs'Length),
            p_Color_Attachments        =>
              (if Color_Refs'Length > 0
               then Color_Refs (Color_Refs'First)'Address
               else System.Null_Address),
            p_Resolve_Attachments      => System.Null_Address,
            p_Depth_Stencil_Attachment =>
              (if Has_Depth then Depth_Ref'Address else System.Null_Address),
            preserve_Attachment_Count  => 0,
            p_Preserve_Attachments     => System.Null_Address);

         Info :=
           (s_Type           => Vk.STRUCTURE_TYPE_RENDER_PASS_CREATE_INFO,
            p_Next           => System.Null_Address,
            flags            => 0,
            attachment_Count => Interfaces.Unsigned_32 (Descs'Length),
            p_Attachments    => Descs (Descs'First)'Address,
            subpass_Count    => 1,
            p_Subpasses      => Sub'Address,
            dependency_Count => 0,
            p_Dependencies   => System.Null_Address);

         return R : Render_Pass do
            R.Dev := Device;
            Vk_Safe_Gen.Create_Render_Pass (Device, Info'Address, R.Handle, Succeeded);
            R.Valid := Succeeded;
            R.Stat  := (if Succeeded then Ok else Error);
         end return;
      end;
   end Create_Render_Pass;

   overriding procedure Finalize (R : in out Render_Pass) is
   begin
      if R.Valid then
         Vk_Safe_Gen.Destroy_Render_Pass (R.Dev, R.Handle);
         R.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Render_Passes;