--  =====================================================================
--  Vulkan  --  Thin Ada binding to the Vulkan API (bootstrap slice)
--  =====================================================================
--
--  Hand-authored "first light" slice: just enough of the C ABI to create
--  and destroy a VkInstance and enumerate physical devices.  Its job is
--  to PIN THE PATTERN -- the exact Ada<->C mapping (dispatchable handles
--  as System.Address, C-convention records carrying sType/pNext, Import'd
--  commands resolved by the loader) that the vk.xml generator will then
--  stamp across 1,735 structs and 770 commands.  Lovelacing begins here:
--  this thin layer is the raw ABI; the SPARK-safe layer rides on top.
--  =====================================================================

with Interfaces;           use Interfaces;
with Interfaces.C;
with Interfaces.C.Strings;
with System;

package Vulkan is

   --  ---- C ABI scalar types -------------------------------------------
   subtype Uint32_Type is Interfaces.Unsigned_32;          --  uint32_t
   subtype Flags_Type  is Uint32_Type;                     --  VkFlags

   --  Dispatchable handles are opaque pointers in the C ABI.
   subtype Instance_Type        is System.Address;         --  VkInstance
   subtype Physical_Device_Type is System.Address;         --  VkPhysicalDevice
   Null_Instance : constant Instance_Type := System.Null_Address;

   --  ---- VkResult (C enum = int); subset ------------------------------
   type Result_Type is new Interfaces.C.int;
   SUCCESS                     : constant Result_Type :=  0;
   NOT_READY                   : constant Result_Type :=  1;
   ERROR_OUT_OF_HOST_MEMORY    : constant Result_Type := -1;
   ERROR_OUT_OF_DEVICE_MEMORY  : constant Result_Type := -2;
   ERROR_INITIALIZATION_FAILED : constant Result_Type := -3;
   ERROR_INCOMPATIBLE_DRIVER   : constant Result_Type := -9;

   --  ---- VkStructureType (C enum = int); subset -----------------------
   type Structure_Type is new Interfaces.C.int;
   STRUCTURE_TYPE_APPLICATION_INFO     : constant Structure_Type := 0;
   STRUCTURE_TYPE_INSTANCE_CREATE_INFO : constant Structure_Type := 1;

   --  ---- VkApplicationInfo --------------------------------------------
   type Application_Info_Type is record
      S_Type              : Structure_Type := STRUCTURE_TYPE_APPLICATION_INFO;
      Next                : System.Address := System.Null_Address;        --  const void* pNext
      Application_Name    : Interfaces.C.Strings.chars_ptr := Interfaces.C.Strings.Null_Ptr;
      Application_Version : Uint32_Type := 0;
      Engine_Name         : Interfaces.C.Strings.chars_ptr := Interfaces.C.Strings.Null_Ptr;
      Engine_Version      : Uint32_Type := 0;
      API_Version         : Uint32_Type := 0;
   end record
     with Convention => C;

   --  ---- VkInstanceCreateInfo -----------------------------------------
   type Instance_Create_Info_Type is record
      S_Type                     : Structure_Type := STRUCTURE_TYPE_INSTANCE_CREATE_INFO;
      Next                       : System.Address := System.Null_Address;
      Flags                      : Flags_Type     := 0;
      P_Application_Info         : System.Address := System.Null_Address; --  const VkApplicationInfo*
      Enabled_Layer_Count        : Uint32_Type    := 0;
      PP_Enabled_Layer_Names     : System.Address := System.Null_Address; --  const char* const*
      Enabled_Extension_Count    : Uint32_Type    := 0;
      PP_Enabled_Extension_Names : System.Address := System.Null_Address;
   end record
     with Convention => C;

   --  ---- Commands (resolved against the Vulkan loader at link time) ----
   function Create_Instance
     (Create_Info : access constant Instance_Create_Info_Type;
      Allocator   : System.Address;
      Instance    : access Instance_Type) return Result_Type
     with Import, Convention => C, External_Name => "vkCreateInstance";

   procedure Destroy_Instance
     (Instance  : Instance_Type;
      Allocator : System.Address)
     with Import, Convention => C, External_Name => "vkDestroyInstance";

   function Enumerate_Physical_Devices
     (Instance              : Instance_Type;
      Physical_Device_Count : access Uint32_Type;
      Physical_Devices      : System.Address) return Result_Type
     with Import, Convention => C, External_Name => "vkEnumeratePhysicalDevices";

end Vulkan;
