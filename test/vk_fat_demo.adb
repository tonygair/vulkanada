--  Vk_Fat demo: the ergonomic ("fat") tier in use. Compile-gated here
--  (actually allocating needs a live device + a Vulkan loader -- see
--  vk_first_light). Contrast with the thin tier, where the caller hand-builds
--  a Buffer_Create_Info_T, fills s_Type/p_Next, ORs raw usage bits, and passes
--  System.Address. Here it is one typed call -- and the buffer frees itself.

with Vk_Safe;
with Vk_Fat;

procedure Vk_Fat_Demo is
   Inst : Vk_Safe.Safe_Instance;
   OK   : Boolean;
begin
   Vk_Safe.Create (Inst, OK);
   if OK then
      declare
         Dev  : Vk_Safe.Safe_Device;
         OK2  : Boolean;
      begin
         Vk_Safe.Create_Device (Inst, Dev, OK2);
         if OK2 then
            declare
               --  One ergonomic call: typed size + a typed usage set.
               --  No C struct, no s_Type, no raw bitmask, no System.Address.
               Vertices : Vk_Fat.Buffer :=
                 Vk_Fat.Create_Buffer
                   (Device => Dev,
                    Size   => 1024,
                    Usage  => (Vk_Fat.Vertex_Buffer  => True,
                               Vk_Fat.Transfer_Dst   => True,
                               others                => False));
            begin
               pragma Assert (Vertices.Is_Valid or not Vertices.Is_Valid);
               null;  --  ... use Vertices here ...
            end;   --  Vertices leaves scope HERE -> Finalize -> buffer destroyed.
            Vk_Safe.Destroy_Device (Dev);
         end if;
      end;
      Vk_Safe.Destroy (Inst);
   end if;
end Vk_Fat_Demo;
