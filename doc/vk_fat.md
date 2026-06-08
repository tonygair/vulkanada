# `Vk_Fat` — the ergonomic tier

`Vk_Fat` is the third and highest tier of the binding: ergonomic, self-freeing
handle objects built **on top of** the proven safe layer. Where `Vk_Safe` gives
machine-checked safety through a spartan API, `Vk_Fat` trades a little of that
rigor for convenience — typed parameters, automatic cleanup, Ada arrays instead
of C pointer+count — while inheriting the safe tier's guarantees underneath.

```
Vk             thin, generated C ABI        -- System.Address, raw structs, unsafe
Vk_Safe(_Gen)  PROVEN live/parent-child     -- gnatprove, 0 unproved
Vk_Fat         THIS: ergonomic RAII         -- trusted glue on the proven base
```

## What every `Vk_Fat` handle is

A fat handle (`Vk_Fat.Buffer`, `Vk_Fat.Images.Image`, …) has the same shape
everywhere:

- **`tagged limited private`, `Limited_Controlled`** — exactly one owner, no copying.
- **Created** by a `Create_<Thing>` function that returns the object directly.
- **Self-freeing** — its `Finalize` destroys the Vulkan handle when it leaves
  scope. There is no `Destroy` to call and no leak path at the Ada level.
- **Created on a proven-live device** — `Create_*` carries
  `Pre => Vk_Safe.Is_Live (Device)`; a destroyed device cannot even be *named*
  here. That precondition is the safe tier's, inherited.
- **Typed parameters** — sets and curated enums, never a raw C create-info or a
  32-bit bitmask. The body marshals to C for you.
- **Outcome via `Is_Valid` / `Last_Status`** — a `Status` enum
  (`Ok | Out_Of_Host_Memory | Out_Of_Device_Memory | Invalid_Argument | Error`),
  not a raw `VkResult` and not exceptions. On failure `Is_Valid = False` and
  `Finalize` is a no-op (nothing was allocated).
- **`Raw_Handle`** — an escape hatch returning the underlying `Vk.*_T`, so fat
  objects compose into one another and you can drop to the thin/safe tiers.

## Quick start

A 1 KiB buffer that frees itself:

```ada
with Vk_Safe;
with Vk_Fat; use Vk_Fat;

procedure Demo is
   Inst : Vk_Safe.Safe_Instance;
   Dev  : Vk_Safe.Safe_Device;
   OK   : Boolean;
begin
   Vk_Safe.Create (Inst, OK);
   Vk_Safe.Create_Device (Inst, Dev, OK);

   declare
      Buf : Buffer :=                        --  typed usage set, no bitmask
        Create_Buffer (Dev, Size => 1024,
                       Usage => (Vertex_Buffer | Transfer_Dst => True,
                                 others => False));
   begin
      if Buf.Is_Valid then
         null;                               --  ... use Buf ...
      end if;
   end;                                      --  Buf.Finalize here: VkBuffer destroyed

   Vk_Safe.Destroy_Device (Dev);
   Vk_Safe.Destroy (Inst);
end Demo;
```

The capstone — an image → view → framebuffer bound to a matching render pass,
all freed automatically in reverse:

```ada
declare
   use Vk_Fat;
   Img  : aliased Images.Image :=
     Images.Create_Image (Dev, 256, 256, Images.B8G8R8A8_Unorm,
                          (Images.Color_Attachment => True, others => False));
   RP   : aliased Render_Passes.Render_Pass :=
     Render_Passes.Create_Render_Pass
       (Dev, (1 => (Format => Images.B8G8R8A8_Unorm, Kind => Render_Passes.Color,
                    Load   => Render_Passes.Clear,    Store => Render_Passes.Store)));
   View : aliased Image_Views.Image_View :=
     Image_Views.Create_Image_View (Dev, Img, Images.B8G8R8A8_Unorm);
   FB   : Framebuffers.Framebuffer :=
     Framebuffers.Create_Framebuffer
       (Dev, RP, (1 => View'Unchecked_Access), 256, 256);
begin
   null;                                     --  ... record into FB ...
end;   --  Finalize runs FB, View, RP, Img -- reverse declaration order
```

## Three lifetime rules

1. **Declare children after parents.** Finalization runs in reverse declaration
   order, so a view declared *after* its image finalizes *first* — the image
   outlives its view. Declare a framebuffer last so it tears down before the
   views and render pass it was built from.
2. **Compose collections with `'Unchecked_Access`.** `Create_Pipeline_Layout`
   and `Create_Framebuffer` take arrays of references to your (caller-owned) fat
   handles. Those references are read only *during* the call — the raw handles
   are copied into the create-info, nothing is retained — so pass
   `'Unchecked_Access` of a stack-local handle (or `'Access` of a library-level
   one). It is sound precisely because the call is transient; the array specs say so.
3. **Device liveness is inherited, not re-checked.** You cannot pass a destroyed
   `Safe_Device` to any `Create_*` — the safe tier makes it un-nameable. That
   guarantee is the proven layer's, not the fat tier's.

## Coverage

17 of the 20 safe-wrapped device-child handles have a fat wrapper today. Each is
one child package (`Vk_Fat.<Plural>`) except `Buffer`, which lives in the root
`Vk_Fat` as the pattern-setter every other subsystem copies.

| group           | handles                                                   |
|-----------------|-----------------------------------------------------------|
| memory & views  | Buffer, Buffer_View, Image, Image_View                    |
| synchronisation | Fence, Semaphore, Event                                   |
| commands        | Command_Pool                                              |
| descriptors     | Descriptor_Pool, Descriptor_Set_Layout, Pipeline_Layout  |
| render          | Render_Pass, Framebuffer, Shader_Module                  |
| misc            | Sampler, Query_Pool, Pipeline_Cache                      |

**Scope today is lifecycle only** — each wrapper is a `Create_*` plus RAII
teardown. It does *not* yet wrap the *operations* on a handle: binding or mapping
memory, allocating and recording command buffers, queue submission, descriptor-set
updates, draw commands. For those you drop to the thin (`Vk`) or safe (`Vk_Safe`)
tier. `Vk_Fat` is the safe resource-acquisition layer today, not yet a complete
rendering API — the ergonomic *pattern* is proven across 17 handles; the
operational *breadth* is the work ahead.

**Not yet wrapped** — the 3 remaining safe handles, all rarely used:
`Descriptor_Update_Template`, `Sampler_Ycbcr_Conversion`, `Private_Data_Slot`.

**Not in scope at any tier yet** — the graphics/compute **pipeline** object
itself. `vkCreateGraphicsPipelines` is a batch creator, deferred even in the thin
binding (see the top-level README, *Status*). The fat tier gives you a pipeline's
*ingredients* — shader modules, descriptor-set and pipeline layouts, render
passes — but assembling the pipeline is future work.

## The proof boundary (stated honestly)

`Vk_Fat` is **trusted ergonomic glue, not proven code.** Its bodies use
`Ada.Finalization`, which is outside SPARK, and are compiled `SPARK_Mode` off.
The machine-checked safety lives one tier down in `Vk_Safe` / `Vk_Safe_Gen`
(`gnatprove`, 0 unproved):

- The **safe tier** gives *static* guarantees — use-after-free and
  child-from-a-dead-parent are rejected at build time, by proof.
- The **fat tier** adds *dynamic* convenience — RAII removes the leak / double-free
  path at the Ada level, but that is a language guarantee (controlled types), not
  a `gnatprove` result.

Both are real, and they are different guarantees. If you need the proof, use
`Vk_Safe` directly — the handles are the same underneath, so the tiers
interoperate freely. Every `Vk_Fat` spec restates this boundary in its header; we
do not describe the fat tier as "proven."

## Relationship to VulkAda

`Vk_Fat` is **inspired by** VulkAda (Phaser Cat Games) — the per-subsystem
decomposition and many package names line up closely — but it is **not** an API
clone. VulkAda is a broad, faithful Ada surface over Vulkan: value handles with
explicit `Create`/`Destroy`, create-info records that mirror the C structs,
`Result`-or-exception error handling, `Ada.Containers.Vectors`, full vendor /
extension coverage, and Ada design-by-contract. `Vk_Fat` is narrower and more
opinionated — RAII handles, typed parameters, a `Status` enum, a hidden allocator
— and it rests on a *machine-proven* base, which VulkAda does not have. A
different trade: VulkAda is more complete and flexible; `Vk_Fat` is more
ergonomic and stands on proof.

## Build & witness

The fat tier builds as part of the `df_vulkan` library (no Vulkan loader needed).
Its demos are `test/vk_fat_*_demo.adb`, each a runtime witness that creates the
real object on the GPU and lets RAII free it:

```sh
# macOS: the demos link a loader; point LIBRARY_PATH at the SDK
LIBRARY_PATH=$(xcrun --show-sdk-path)/usr/lib gprbuild -P examples.gpr
./bin/vk_fat_framebuffer_demo        # the image -> view -> framebuffer witness
```

Every subsystem above has been built and witnessed live on Apple silicon through
MoltenVK — `valid=TRUE`, then freed in `Finalize`.

## How the bodies are made

Each `.ads` is hand-authored: the spec *is* the design. Each `.adb` is **forged
by the factory** (`body-fill-bench`) — the spec plus a sibling reference body and
the exact C struct/constant facts go in; a candidate body comes out, is
gnatmake-gated on a build node, and is GPU-witnessed before it is committed. A
tier-3 gate rejects enum-position shortcuts (`'Pos` / `'Val` / `'Enum_Rep`) that
would compile but encode the wrong constant. The fat bodies are factory output;
only the root `Buffer` body is the hand-written bootstrap reference.
