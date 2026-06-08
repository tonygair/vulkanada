# vulkan-ada

An Ada binding to the [Vulkan](https://www.vulkan.org/) graphics & compute API —
**generated** from the Khronos registry, with a **SPARK-verified safety layer** on top.

Alire crate: **`df_vulkan`**.

Two things make it unusual:

- **The binding is generated, not hand-written.** A generator reads Khronos's
  machine-readable `vk.xml` and stamps the thin Ada binding — ~95% of the API
  (738 commands, 1,300+ structs, every handle, enum and flag) in ~19,500 lines.
  It regenerates from the registry for any Vulkan version.
- **The safety layer is proven.** A thin C binding is unsafe by nature (raw
  handles, raw pointers). On top of it, `Vk_Safe` and the generated
  `Vk_Safe_Gen` add SPARK contracts that turn resource misuse into a
  **compile-time proof obligation** rather than a runtime crash: a handle can't
  be used or destroyed unless it is live, and a child object (a buffer, image,
  …) can't be created from a destroyed parent. `gnatprove` checks it, and the
  guarantees are generated for every uniform handle.

We're not aware of another Vulkan binding with a machine-checked safety layer
(Rust's `ash` is `unsafe`; `vulkano` is safe but not formally proven). Verified
live on Apple silicon through MoltenVK.

## Layout

| Path | What |
|------|------|
| `src/vk.ads` | **generated** thin binding (the raw C ABI; `with Vk;`) |
| `src/vk_safe.{ads,adb}` | hand-authored SPARK safety layer — `Safe_Instance`, `Safe_Device` |
| `src/vk_safe_gen.{ads,adb}` | **generated** `Safe_<Handle>` wrappers for the uniform device-child objects |
| `src/vk_fat.ads`, `src/vk_fat-*.{ads,adb}` | **ergonomic RAII tier** (`Vk_Fat`) — typed params, self-freeing handles; see [doc/vk_fat.md](doc/vk_fat.md) |
| `gen/vkgen.go`, `gen/safegen.go` | the generators (`vk.xml` → Ada) |
| `registry/vk.xml` | the Khronos registry (input; Apache-2.0) |
| `gen-ada/` | the generators' own logic being re-expressed as verified SPARK-Ada (in progress) |
| `test/` | first-light demos + `gnatprove` proof witnesses |

`src/vulkan.ads` is the small hand-written bootstrap used to pin the C-ABI
pattern before generation; `src/vk.ads` (package `Vk`) is canonical.

## Ergonomic tier (`Vk_Fat`)

A third tier, `Vk_Fat`, sits on top of the proven safe layer and trades a little
of its spartan rigor for convenience: RAII handle objects that free themselves on
scope exit, typed parameters instead of raw C create-infos, and Ada arrays
instead of pointer+count. It is *trusted glue*, not proven code — the
machine-checked guarantees stay in `Vk_Safe` underneath, and a client that needs
the proof uses that tier directly (the handles are shared, so the tiers
interoperate freely).

17 of the 20 safe-wrapped handles have a fat wrapper today — buffers, images and
views, the sync trio, command and descriptor pools, descriptor-set and pipeline
layouts, render passes, framebuffers, shader modules, samplers, query pools and
pipeline caches — each witnessed live on MoltenVK. Full guide, worked examples
and the proof-boundary statement: **[doc/vk_fat.md](doc/vk_fat.md)**.

## Build

Requires GNAT + GPRbuild (e.g. via [Alire](https://alire.ada.dev/)).

```sh
gprbuild  -P df_vulkan.gpr    # build the binding (library; no loader needed)
gprbuild  -P examples.gpr      # build the demos (links a Vulkan loader)
gnatprove -P examples.gpr -U      # check the SPARK safety proofs
```

On macOS install the loader and MoltenVK (`brew install vulkan-loader molten-vk`)
and enable the portability extension at instance creation — see
`test/vk_first_light.adb`.

## Regenerate

The binding is generated, so a new Vulkan release is a re-run, not a rewrite:

```sh
go run gen/vkgen.go   registry/vk.xml src/vk.ads
go run gen/safegen.go registry/vk.xml src
```

## Status

Early (v0.1). The thin binding covers ~95% of core Vulkan; still deferred are the
unions, a few platform-external types, and batch creators (pipelines) —
incremental work on a proven foundation. The generators are currently written in
Go; their logic is being carried over to verified SPARK-Ada brick by brick
(`gen-ada/`), so the tool that produces the binding becomes verifiable too.

On top of the proven base, the ergonomic `Vk_Fat` tier wraps 17 of the 20 safe
handles (RAII, typed parameters), each witnessed live on MoltenVK; the 3
rarely-used exotics and the graphics pipeline itself are deferred. See
[doc/vk_fat.md](doc/vk_fat.md).

## License

Apache-2.0. The binding derives from Khronos's Apache-2.0 `vk.xml`.
© 2026 The Dark Factory Ltd.
