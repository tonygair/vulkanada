--  =====================================================================
--  Vk_Ident_Pkg  --  Verified Vulkan-identifier -> Ada-identifier mapping.
--  =====================================================================
--
--  The FIRST piece of the Vulkan generator re-forged as verified SPARK-Ada,
--  lovelaced off the hand-cut Go `camelToSnake`. A name-mapper proven free of
--  buffer overflow and proven to terminate: whatever the registry throws at
--  it, it cannot run off the end of its output. This .ads is hand-authored
--  (the spec is the moat); the .adb body is FORGED through the factory
--  (claude-cli body-fill -> gnatprove), not written by hand -- correcting the
--  forge-debt noted in project_vulkanada_generated_vulkan_binding.
--  =====================================================================

package Vk_Ident_Pkg
  with SPARK_Mode => On
is

   Max_Length : constant := 256;
   subtype Length_Type is Natural range 0 .. Max_Length;

   --  A bounded Ada identifier: the first Last characters of Chars.
   type Ada_Identifier is record
      Last  : Length_Type := 0;
      Chars : String (1 .. Max_Length) := (others => ' ');
   end record;

   --  Strip a leading "Vk" (types) or "VK_" (constants), then break CamelCase
   --  into snake_case at real boundaries:
   --     "VkStructureType"  -> "Structure_Type"
   --     "VK_SUCCESS"       -> "SUCCESS"
   --     "VkImageView"      -> "Image_View"
   --  The result is truncated to fit the buffer if it would exceed it, so the
   --  output is ALWAYS a valid bounded slice -- never an overflow.
   function To_Ada_Identifier (Vk : String) return Ada_Identifier
     with Pre  => Vk'Length <= Max_Length,
          Post => To_Ada_Identifier'Result.Last <= Max_Length;

end Vk_Ident_Pkg;
