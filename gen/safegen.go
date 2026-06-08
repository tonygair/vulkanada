// safegen — emit the SPARK-safe wrapper layer (Vk_Safe_Gen) from vk.xml.
//
// For every Vulkan object with the *uniform device-child lifecycle* --
//   vkCreate<X>(VkDevice, p<X>CreateInfo, pAllocator, p<X>)
//   vkDestroy<X>(VkDevice, <X>, pAllocator)
// -- it stamps a proof-carrying Safe_<X>: createable only from a live
// Safe_Device, destroyable/usable only while live, all as gnatprove
// obligations. The verified safety layer, generated from the registry like
// the raw binding -- "we proved two handles" becomes "every uniform handle
// is provably-safe by construction".
//   go run gen/safegen.go registry/vk.xml src
package main

import (
	"encoding/xml"
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

type Registry struct {
	Types    Types     `xml:"types"`
	Commands Commands  `xml:"commands"`
	Features []Feature `xml:"feature"`
}

// A <feature> block (VK_VERSION_*) lists the CORE commands of an API level.
// The loader exports exactly these as direct symbols; extension entry points
// (KHR ray-tracing, NV, FUCHSIA, ARM, ...) are vkGetProcAddr-loaded and must
// NOT be direct-imported, or the link fails (esp. on macOS/MoltenVK).
type Feature struct {
	Api      string     `xml:"api,attr"`
	Requires []FRequire `xml:"require"`
}
type FRequire struct {
	Commands []FCommand `xml:"command"`
}
type FCommand struct {
	Name string `xml:"name,attr"`
}
type Types struct {
	Type []TypeDef `xml:"type"`
}
type TypeDef struct {
	Category string `xml:"category,attr"`
	NameAttr string `xml:"name,attr"`
	NameElem string `xml:"name"`
}

func (t TypeDef) Name() string {
	if t.NameElem != "" {
		return t.NameElem
	}
	return t.NameAttr
}

type Commands struct {
	Command []CommandDef `xml:"command"`
}
type CommandDef struct {
	Proto Proto   `xml:"proto"`
	Param []Param `xml:"param"`
	Alias string  `xml:"alias,attr"`
	Api   string  `xml:"api,attr"`
}
type Proto struct {
	Name string `xml:"name"`
	Type string `xml:"type"`
}
type Param struct {
	Type string `xml:"type"`
	Api  string `xml:"api,attr"`
}

func camelToSnake(s string) string {
	r := []rune(s)
	var b strings.Builder
	for i, c := range r {
		if i > 0 && c >= 'A' && c <= 'Z' {
			p := r[i-1]
			pl := p >= 'a' && p <= 'z'
			pd := p >= '0' && p <= '9'
			pu := p >= 'A' && p <= 'Z'
			nextLower := i+1 < len(r) && r[i+1] >= 'a' && r[i+1] <= 'z'
			if pl || pd || (pu && nextLower) {
				b.WriteByte('_')
			}
		}
		b.WriteRune(c)
	}
	return b.String()
}

func appliesToVulkan(api string) bool {
	if api == "" {
		return true
	}
	for _, a := range strings.Split(api, ",") {
		if a == "vulkan" {
			return true
		}
	}
	return false
}

func main() {
	if len(os.Args) < 3 {
		fmt.Fprintln(os.Stderr, "usage: safegen <vk.xml> <out-dir>")
		os.Exit(2)
	}
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		panic(err)
	}
	var reg Registry
	if err := xml.Unmarshal(data, &reg); err != nil {
		panic(err)
	}
	outDir := os.Args[2]

	cmds := map[string]CommandDef{}
	for _, c := range reg.Commands.Command {
		if c.Alias == "" && c.Proto.Name != "" {
			cmds[c.Proto.Name] = c
		}
	}

	// Core command set: commands listed in any <feature> (VK_VERSION_*) block.
	// We wrap ONLY core handles -- their create/destroy are loader-exported and
	// link directly. Extension handles are deferred to a vkGetProcAddr path.
	core := map[string]bool{}
	for _, f := range reg.Features {
		if !appliesToVulkan(f.Api) {
			continue
		}
		for _, r := range f.Requires {
			for _, c := range r.Commands {
				core[c.Name] = true
			}
		}
	}
	vparams := func(c CommandDef) []Param {
		var ps []Param
		for _, p := range c.Param {
			if appliesToVulkan(p.Api) {
				ps = append(ps, p)
			}
		}
		return ps
	}

	var vis, priv, body strings.Builder
	n := 0
	for _, t := range reg.Types.Type {
		if t.Category != "handle" || t.Name() == "" {
			continue
		}
		suf := strings.TrimPrefix(t.Name(), "Vk")
		cr, okc := cmds["vkCreate"+suf]
		ds, okd := cmds["vkDestroy"+suf]
		if !okc || !okd {
			continue
		}
		if !core["vkCreate"+suf] { // scope to core (loader-exported) handles
			continue
		}
		cp, dp := vparams(cr), vparams(ds)
		if len(cp) != 4 || cp[0].Type != "VkDevice" { // uniform single-object create
			continue
		}
		if len(dp) != 3 || dp[0].Type != "VkDevice" { // (device, handle, pAllocator)
			continue
		}

		s := camelToSnake(suf)                       // Buffer / Buffer_View / Swapchain_KHR
		safe := "Safe_" + s                          // Safe_Buffer
		ht := s + "_T"                               // Buffer_T  (Vk.Buffer_T)
		createSub := camelToSnake("Create" + suf)    // Create_Buffer
		destroySub := camelToSnake("Destroy" + suf)  // Destroy_Buffer

		fmt.Fprintf(&vis, `
   type %[1]s is private;
   function Is_Live (X : %[1]s) return Boolean with Ghost;
   --  Raw handle escape hatch: lets the (trusted) thick tier read the
   --  underlying Vulkan handle to compose it into another object's create-info.
   function Raw_Handle (X : %[1]s) return Vk.%[4]s;
   procedure %[2]s
     (Device : Vk_Safe.Safe_Device; Create_Info : System.Address;
      X : out %[1]s; Success : out Boolean)
     with Pre  => Vk_Safe.Is_Live (Device),
          Post => (Success = Is_Live (X));
   procedure %[3]s (Device : Vk_Safe.Safe_Device; X : in out %[1]s)
     with Pre  => Vk_Safe.Is_Live (Device) and then Is_Live (X),
          Post => not Is_Live (X);
`, safe, createSub, destroySub, ht)

		fmt.Fprintf(&priv, `
   type %[1]s is record
      Handle : Vk.%[2]s := System.Null_Address;
      Live   : Boolean := False;
   end record;
   function Is_Live (X : %[1]s) return Boolean is (X.Live);
   function Raw_Handle (X : %[1]s) return Vk.%[2]s is (X.Handle);
`, safe, ht)

		fmt.Fprintf(&body, `
   procedure %[2]s
     (Device : Vk_Safe.Safe_Device; Create_Info : System.Address;
      X : out %[1]s; Success : out Boolean)
   is
      use type Vk.Result_T;
      H : aliased Vk.%[4]s := System.Null_Address;
   begin
      if Vk.%[2]s (Vk_Safe.Device_Handle (Device), Create_Info, System.Null_Address, H'Address) = Vk.SUCCESS then
         X := (Handle => H, Live => True);  Success := True;
      else
         X := (Handle => System.Null_Address, Live => False);  Success := False;
      end if;
   end %[2]s;

   procedure %[3]s (Device : Vk_Safe.Safe_Device; X : in out %[1]s) is
   begin
      Vk.%[3]s (Vk_Safe.Device_Handle (Device), X.Handle, System.Null_Address);
      X.Handle := System.Null_Address;  X.Live := False;
   end %[3]s;
`, safe, createSub, destroySub, ht)
		n++
	}

	spec := "--  GENERATED by safegen from vk.xml -- do not edit by hand.\n" +
		"--  Proof-carrying Safe_<Handle> wrappers for the uniform device-child\n" +
		"--  objects, CORE API only (extension handles are vkGetProcAddr-loaded --\n" +
		"--  deferred): created only from a live device, used/destroyed only while live.\n\n" +
		"with Vk;\nwith Vk_Safe;\nwith System;\n\n" +
		"package Vk_Safe_Gen\n  with SPARK_Mode => On\nis\n" +
		vis.String() +
		"\nprivate\n   pragma SPARK_Mode (Off);\n" +
		priv.String() +
		"\nend Vk_Safe_Gen;\n"

	bodyStr := "--  GENERATED by safegen from vk.xml -- do not edit by hand.\n\n" +
		"package body Vk_Safe_Gen\n  with SPARK_Mode => Off\nis\n" +
		body.String() +
		"\nend Vk_Safe_Gen;\n"

	if err := os.WriteFile(filepath.Join(outDir, "vk_safe_gen.ads"), []byte(spec), 0o644); err != nil {
		panic(err)
	}
	if err := os.WriteFile(filepath.Join(outDir, "vk_safe_gen.adb"), []byte(bodyStr), 0o644); err != nil {
		panic(err)
	}
	fmt.Fprintf(os.Stderr, "safegen: %d proof-carrying Safe_<Handle> wrappers -> %s/vk_safe_gen.{ads,adb}\n", n, outDir)
}
