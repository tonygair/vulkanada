--  Body for Vk_Fat.Shader_Modules. Trusted ergonomic glue (SPARK off);
--  marshals typed Ada -> the raw C create-info and drives the proven safe tier.

pragma Ada_2022;

with System;
with Vk;
with Interfaces.C;

package body Vk_Fat.Shader_Modules is

   function Create_Shader_Module
     (Device : Vk_Safe.Safe_Device;
      Code   : Spirv_Code) return Shader_Module
   is
      Info : aliased Vk.Shader_Module_Create_Info_T :=
        (s_Type    => Vk.STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO,
         p_Next    => System.Null_Address,
         flags     => 0,
         code_Size => Interfaces.C.size_t (Code'Length * 4),
         p_Code    => Code'Address);
      Succeeded : Boolean;
   begin
      return M : Shader_Module do
         M.Dev := Device;
         Vk_Safe_Gen.Create_Shader_Module (Device, Info'Address, M.Handle, Succeeded);
         M.Valid := Succeeded;
         M.Stat  := (if Succeeded then Ok else Error);
      end return;
   end Create_Shader_Module;

   overriding procedure Finalize (M : in out Shader_Module) is
   begin
      if M.Valid then
         Vk_Safe_Gen.Destroy_Shader_Module (M.Dev, M.Handle);
         M.Valid := False;
      end if;
   end Finalize;

end Vk_Fat.Shader_Modules;