# vulkan-ada

An Ada binding to the [Vulkan](https://www.vulkan.org/) graphics & compute API —
**generated** from the Khronos registry, with a **SPARK-verified safety layer** on top.

Alire crate: **`vulkan_ada`**.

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
| `gen/vkgen.go`, `gen/safegen.go` | the generators (`vk.xml` → Ada) |
| `scripts/gen.sh` | regenerates `src/` from `registry/vk.xml` (deterministic) |
| `registry/vk.xml` | the **vendored** Khronos registry (input; Apache-2.0) |
| `gen-ada/` | the generators' own logic being re-expressed as verified SPARK-Ada (in progress) |
| `test/` | first-light demos + `gnatprove` proof witnesses |

`src/vulkan.ads` is the small hand-written bootstrap used to pin the C-ABI
pattern before generation; `src/vk.ads` (package `Vk`) is canonical.

## Build

Requires GNAT + GPRbuild (e.g. via [Alire](https://alire.ada.dev/)).

```sh
gprbuild  -P vulkan_ada.gpr    # build the binding (library; no loader needed)
gprbuild  -P examples.gpr      # build the demos (links a Vulkan loader)
gnatprove -P examples.gpr      # check the SPARK safety proofs
```

On macOS install the loader and MoltenVK (`brew install vulkan-loader molten-vk`)
and enable the portability extension at instance creation — see
`test/vk_first_light.adb`.

## Regenerating the binding

`src/vk.ads` and `src/vk_safe_gen.{ads,adb}` are pure machine output — never
hand-edited. They are stamped from Khronos's machine-readable registry by the two
Go generators. The hand-authored layer (`src/vk_safe.{ads,adb}`, `src/vulkan.ads`)
is the moat and is left untouched.

The input is **vendored and pinned** — `registry/vk.xml` is committed in-tree, so
generation needs no download, no network and no Vulkan SDK:

- **Vulkan-Headers tag** `v1.4.353` (`VK_HEADER_VERSION 353`)
- **source** [`KhronosGroup/Vulkan-Headers`](https://github.com/KhronosGroup/Vulkan-Headers) `registry/vk.xml` at that tag
- **sha256** `5ae48259c0196c3832a5a86390b016f09051888b132b9439a381f5e25a168b81`

To regenerate (a new Vulkan release is a re-run, not a rewrite — drop a newer
`vk.xml` in `registry/`, record its tag + sha in `scripts/gen.sh`, and re-run):

```sh
./scripts/gen.sh
```

It runs `go run gen/vkgen.go` and `go run gen/safegen.go` over the vendored
`registry/vk.xml`. On an unchanged registry the output is **byte-faithful**:
`git diff src/` after a run is empty — that empty diff is the recipe's
correctness test. Requires only a Go toolchain.

## Status

Early (v0.1). The thin binding covers ~95% of core Vulkan; still deferred are the
unions, a few platform-external types, and batch creators (pipelines) —
incremental work on a proven foundation. The generators are currently written in
Go; their logic is being carried over to verified SPARK-Ada brick by brick
(`gen-ada/`), so the tool that produces the binding becomes verifiable too.

## License

Apache-2.0. The binding derives from Khronos's Apache-2.0 `vk.xml`.
© 2026 The Dark Factory Ltd.
