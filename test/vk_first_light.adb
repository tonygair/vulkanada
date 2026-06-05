--  First light: drive the hand-pinned thin binding to the Vulkan loader
--  and back. MoltenVK is a "portability" ICD, so we opt in via the
--  VK_KHR_portability_enumeration extension + flag -- which also tests
--  passing a const char* const* extension array through the binding.

with Ada.Text_IO; use Ada.Text_IO;
with System;
with Interfaces.C.Strings;
with Vulkan;

procedure Vk_First_Light is
   use type Vulkan.Result_Type;

   Portability_Ext : constant Interfaces.C.Strings.chars_ptr :=
      Interfaces.C.Strings.New_String ("VK_KHR_portability_enumeration");
   Ext_Names : aliased constant
      array (0 .. 0) of Interfaces.C.Strings.chars_ptr := (0 => Portability_Ext);

   Info : aliased Vulkan.Instance_Create_Info_Type;
   Inst : aliased Vulkan.Instance_Type := Vulkan.Null_Instance;
   Res  : Vulkan.Result_Type;
begin
   Info.Flags                      := 1;  --  ENUMERATE_PORTABILITY_BIT_KHR
   Info.Enabled_Extension_Count    := 1;
   Info.PP_Enabled_Extension_Names := Ext_Names'Address;

   Res := Vulkan.Create_Instance
            (Create_Info => Info'Access,
             Allocator   => System.Null_Address,
             Instance    => Inst'Access);

   Put_Line ("vkCreateInstance -> " & Vulkan.Result_Type'Image (Res));

   if Res = Vulkan.SUCCESS then
      declare
         Count : aliased Vulkan.Uint32_Type := 0;
         ER : constant Vulkan.Result_Type :=
            Vulkan.Enumerate_Physical_Devices (Inst, Count'Access, System.Null_Address);
      begin
         Put_Line ("FIRST LIGHT: a live VkInstance, created through hand-pinned Ada.");
         Put_Line ("physical devices visible:" & Vulkan.Uint32_Type'Image (Count)
                   & "   (vkEnumeratePhysicalDevices ->" & Vulkan.Result_Type'Image (ER) & ")");
      end;
      Vulkan.Destroy_Instance (Inst, System.Null_Address);
      Put_Line ("instance destroyed cleanly.");
   else
      Put_Line ("(still non-SUCCESS -- see loader diagnostics)");
   end if;
end Vk_First_Light;
