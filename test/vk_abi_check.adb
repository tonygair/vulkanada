--  ABI proof witness for the generated bitfield layout.
--  VkAccelerationStructureInstanceKHR is 64 bytes in the C ABI:
--    transform (VkTransformMatrixKHR, 48) + two packed uint32 words (4 + 4)
--    + accelerationStructureReference (uint64, 8) = 64.
--  Each packed word is exactly 32 bits. If the generated representation clauses
--  are wrong, these Compile_Time_Error pragmas fail the build.
with Vk;

procedure Vk_Abi_Check is
   pragma Compile_Time_Error
     (Vk.Acceleration_Structure_Instance_KHR_T'Object_Size /= 64 * 8,
      "VkAccelerationStructureInstanceKHR ABI size mismatch (expect 64 bytes)");
   pragma Compile_Time_Error
     (Vk.Acceleration_Structure_Instance_KHR_T_Bits_1'Object_Size /= 32,
      "bitfield word 1 must be exactly 32 bits");
   pragma Compile_Time_Error
     (Vk.Acceleration_Structure_Instance_KHR_T_Bits_2'Object_Size /= 32,
      "bitfield word 2 must be exactly 32 bits");
begin
   null;
end Vk_Abi_Check;
