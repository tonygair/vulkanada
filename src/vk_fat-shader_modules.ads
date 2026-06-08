--  =====================================================================
--  Vk_Fat.Shader_Modules  --  ergonomic ("fat") tier: shader modules.
--  =====================================================================
--  A SPIR-V shader module as an RAII self-freeing handle over the proven
--  Vk_Safe_Gen.Safe_Shader_Module. The caller passes SPIR-V as 32-bit words
--  (Vulkan's pCode is uint32*, codeSize in bytes -- the body converts).
--  PROOF BOUNDARY: trusted ergonomic glue (Finalization, SPARK off); safety
--  is the proven safe tier underneath. .ads hand-authored; .adb forged via
--  body-fill-bench.
--  =====================================================================

pragma Ada_2022;

with Ada.Finalization;
with Interfaces;
with Vk_Safe;
with Vk_Safe_Gen;

package Vk_Fat.Shader_Modules is

   --  SPIR-V is a stream of 32-bit words.
   type Spirv_Code is array (Positive range <>) of Interfaces.Unsigned_32;

   --  An ergonomic, self-freeing shader module. Limited: one owner; RAII
   --  destroys the Vulkan handle on scope exit.
   type Shader_Module is tagged limited private;

   --  Create a shader module from non-empty SPIR-V on a LIVE device. On
   --  failure Last_Status /= Ok, Is_Valid = False, and Finalize is a no-op.
   function Create_Shader_Module
     (Device : Vk_Safe.Safe_Device;
      Code   : Spirv_Code) return Shader_Module
     with Pre => Vk_Safe.Is_Live (Device) and then Code'Length > 0;

   function Is_Valid    (M : Shader_Module) return Boolean;
   function Last_Status (M : Shader_Module) return Status;

private

   type Shader_Module is new Ada.Finalization.Limited_Controlled with record
      Dev    : Vk_Safe.Safe_Device;
      Handle : Vk_Safe_Gen.Safe_Shader_Module;
      Stat   : Status  := Error;
      Valid  : Boolean := False;
   end record;

   overriding procedure Finalize (M : in out Shader_Module);

   function Is_Valid    (M : Shader_Module) return Boolean is (M.Valid);
   function Last_Status (M : Shader_Module) return Status  is (M.Stat);

end Vk_Fat.Shader_Modules;
