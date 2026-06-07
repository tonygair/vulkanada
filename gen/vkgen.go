// vkgen — vk.xml -> Ada generator for the Vulkan binding.
//
// Deterministic: structured Khronos registry in, Ada out, no LLM. The engine
// that turns 3.3 MB of vk.xml into a regenerable verified-Ada binding, growing
// increment by increment until package Vk supersedes the hand-written bootstrap.
//
// Increments: handles, flag types, enums, flag-bit sets, structs.
// Structs: pointers -> System.Address; scalars/enums/handles/flags mapped by
// name; emitted in by-value dependency order; structs with array/bitfield/union
// members (and unions themselves) are deferred to a later increment.
//   go run gen/vkgen.go registry/vk.xml src/vk.ads
package main

import (
	"encoding/xml"
	"fmt"
	"os"
	"strconv"
	"strings"
)

type Registry struct {
	Types    Types        `xml:"types"`
	Enums    []EnumsBlock `xml:"enums"`
	Commands Commands     `xml:"commands"`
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
	Type string `xml:"type"`
	Name string `xml:"name"`
	Text string `xml:",chardata"`
}
type Param struct {
	Type    string `xml:"type"`
	Name    string `xml:"name"`
	Text    string `xml:",chardata"`
	EnumDim string `xml:"enum"`
	Api     string `xml:"api,attr"`
}
type Types struct {
	Type []TypeDef `xml:"type"`
}
type TypeDef struct {
	Category string   `xml:"category,attr"`
	NameAttr string   `xml:"name,attr"`
	NameElem string   `xml:"name"`
	Inner    string   `xml:"type"`
	Alias    string   `xml:"alias,attr"`
	Members  []Member `xml:"member"`
}
type Member struct {
	Type    string `xml:"type"`
	Name    string `xml:"name"`
	Text    string `xml:",chardata"`
	EnumDim string `xml:"enum"`
	Api     string `xml:"api,attr"`
}

func (t TypeDef) Name() string {
	if t.NameElem != "" {
		return t.NameElem
	}
	return t.NameAttr
}

type EnumsBlock struct {
	Name     string    `xml:"name,attr"`
	Type     string    `xml:"type,attr"`
	Bitwidth string    `xml:"bitwidth,attr"`
	Enum     []EnumDef `xml:"enum"`
}
type EnumDef struct {
	Name   string `xml:"name,attr"`
	Value  string `xml:"value,attr"`
	Bitpos string `xml:"bitpos,attr"`
	Alias  string `xml:"alias,attr"`
}

var reserved = map[string]bool{
	"abort": true, "abs": true, "abstract": true, "accept": true, "access": true,
	"aliased": true, "all": true, "and": true, "array": true, "at": true,
	"begin": true, "body": true, "case": true, "constant": true, "declare": true,
	"delay": true, "delta": true, "digits": true, "do": true, "else": true,
	"elsif": true, "end": true, "entry": true, "exception": true, "exit": true,
	"for": true, "function": true, "generic": true, "goto": true, "if": true,
	"in": true, "interface": true, "is": true, "limited": true, "loop": true,
	"mod": true, "new": true, "not": true, "null": true, "of": true, "or": true,
	"others": true, "out": true, "overriding": true, "package": true, "pragma": true,
	"private": true, "procedure": true, "protected": true, "raise": true,
	"range": true, "record": true, "rem": true, "renames": true, "requeue": true,
	"return": true, "reverse": true, "select": true, "separate": true, "some": true,
	"subtype": true, "synchronized": true, "tagged": true, "task": true,
	"terminate": true, "then": true, "type": true, "until": true, "use": true,
	"when": true, "while": true, "with": true, "xor": true,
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

// adaType: strip Vk, snake-case, and suffix _T so a type never collides with a
// record component of the same name (Vulkan members are named after their type).
func adaType(vk string) string  { return camelToSnake(strings.TrimPrefix(vk, "Vk")) + "_T" }
func adaConst(vk string) string { return strings.TrimPrefix(vk, "VK_") }

// adaIdent: snake-case + reserved-word guard (member named "range" -> "range_F").
func adaIdent(name string) string {
	id := camelToSnake(name)
	if reserved[strings.ToLower(id)] {
		id += "_F"
	}
	return id
}

// appliesToVulkan reports whether a member applies to the "vulkan" API (vs
// vulkansc-only). vk.xml gives some members dual api-tagged definitions.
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

func parseHexDec(v string) (string, bool) {
	if strings.HasPrefix(v, "0x") || strings.HasPrefix(v, "0X") {
		n, err := strconv.ParseUint(v[2:], 16, 64)
		if err != nil {
			return "", false
		}
		return strconv.FormatUint(n, 10), true
	}
	if _, err := strconv.ParseInt(v, 10, 64); err != nil {
		return "", false
	}
	return v, true
}

func enumValue(d EnumDef) (string, bool) {
	switch {
	case d.Alias != "":
		return "", false
	case d.Value != "":
		return parseHexDec(d.Value)
	case d.Bitpos != "":
		if p, err := strconv.Atoi(d.Bitpos); err == nil && p <= 30 {
			return strconv.FormatInt(int64(1)<<uint(p), 10), true
		}
	}
	return "", false
}

func bitValue(d EnumDef, width int) (string, bool) {
	switch {
	case d.Alias != "":
		return "", false
	case d.Value != "":
		return parseHexDec(d.Value)
	case d.Bitpos != "":
		if p, err := strconv.Atoi(d.Bitpos); err == nil && p >= 0 && p < width {
			return strconv.FormatUint(uint64(1)<<uint(p), 10), true
		}
	}
	return "", false
}

var cscalar = map[string]string{
	"uint8_t": "Interfaces.Unsigned_8", "uint16_t": "Interfaces.Unsigned_16",
	"uint32_t": "Interfaces.Unsigned_32", "uint64_t": "Interfaces.Unsigned_64",
	"int8_t": "Interfaces.Integer_8", "int16_t": "Interfaces.Integer_16",
	"int32_t": "Interfaces.Integer_32", "int64_t": "Interfaces.Integer_64",
	"int": "Interfaces.C.int", "float": "Interfaces.C.C_float",
	"double": "Interfaces.C.double", "char": "Interfaces.C.char",
	"size_t": "Interfaces.C.size_t",
}
var vkbase = map[string]string{
	"VkBool32": "Interfaces.Unsigned_32", "VkDeviceSize": "Interfaces.Unsigned_64",
	"VkDeviceAddress": "Interfaces.Unsigned_64", "VkFlags": "Interfaces.Unsigned_32",
	"VkFlags64": "Interfaces.Unsigned_64", "VkSampleMask": "Interfaces.Unsigned_32",
}

// memberType resolves a struct member's Ada type. ok=false => the member uses a
// feature this increment defers (pointer is fine; array/bitfield/unknown isn't).
// mapType resolves a C type (given its <type> text, surrounding text, and any
// array-dim enum) to an Ada type. ok=false => a feature deferred to a later
// increment (pointer is fine; fixed array / bitfield / unknown isn't).
func mapType(cType, text, enumDim string, known map[string]string) (string, bool) {
	switch {
	case strings.Contains(text, "*"):
		return "System.Address", true
	case strings.Contains(text, "[") || enumDim != "":
		return "", false // fixed array
	case strings.Contains(text, ":"):
		return "", false // bitfield
	}
	if a, ok := cscalar[cType]; ok {
		return a, true
	}
	if a, ok := vkbase[cType]; ok {
		return a, true
	}
	if a, ok := known[cType]; ok {
		return a, true
	}
	if strings.HasPrefix(cType, "PFN_") {
		return "System.Address", true // C function pointer -> opaque address
	}
	return "", false // unknown by-value type
}

func memberType(m Member, known map[string]string) (string, bool) {
	return mapType(m.Type, m.Text, m.EnumDim, known)
}

// extractBracketNums pulls the contents of each [...] out of a member's text.
func extractBracketNums(s string) []string {
	var out []string
	for {
		i := strings.IndexByte(s, '[')
		if i < 0 {
			break
		}
		rest := s[i+1:]
		j := strings.IndexByte(rest, ']')
		if j < 0 {
			break
		}
		if inner := strings.TrimSpace(rest[:j]); inner != "" {
			out = append(out, inner)
		}
		s = rest[j+1:]
	}
	return out
}

// bitfieldWidth returns the bit width of a C bitfield member ("...:8" -> 8).
func bitfieldWidth(text string) (int, bool) {
	i := strings.LastIndex(text, ":")
	if i < 0 {
		return 0, false
	}
	n, err := strconv.Atoi(strings.TrimSpace(text[i+1:]))
	if err != nil || n < 1 || n > 64 {
		return 0, false
	}
	return n, true
}

// arrayComponent resolves a fixed-array member to (elemType, dimension sizes).
func arrayComponent(m Member, known, constants map[string]string, isStruct, isUnion map[string]bool) (string, []int, bool, bool) {
	var elem string
	composite := false // element is a struct/union (emitted in topo order, not up-front)
	switch {
	case strings.Contains(m.Text, "*"):
		elem = "System.Address"
	default:
		if a, ok := cscalar[m.Type]; ok {
			elem = a
		} else if a, ok := vkbase[m.Type]; ok {
			elem = a
		} else if a, ok := known[m.Type]; ok {
			elem = a
			if isStruct[m.Type] || isUnion[m.Type] {
				composite = true // array of struct/union by value: emit after the element type
			}
		} else {
			return "", nil, false, false
		}
	}
	var dimStrs []string
	if m.EnumDim != "" {
		v, ok := constants[m.EnumDim]
		if !ok {
			return "", nil, false, false
		}
		dimStrs = []string{v}
	} else {
		dimStrs = extractBracketNums(m.Text)
	}
	if len(dimStrs) == 0 {
		return "", nil, false, false
	}
	var sizes []int
	for _, d := range dimStrs {
		n, err := strconv.Atoi(d)
		if err != nil || n < 1 {
			return "", nil, false, false
		}
		sizes = append(sizes, n)
	}
	return elem, sizes, composite, true
}

func main() {
	if len(os.Args) < 3 {
		fmt.Fprintln(os.Stderr, "usage: vkgen <vk.xml> <out.ads>")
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

	// Name registry for member resolution: every named type -> its Ada name.
	known := map[string]string{}
	isStruct := map[string]bool{}
	isUnion := map[string]bool{}
	for _, t := range reg.Types.Type {
		if n := t.Name(); n != "" {
			switch t.Category { // only categories we actually emit go in the registry
			case "handle", "bitmask", "struct", "union":
				known[n] = adaType(n)
			}
			if t.Category == "struct" {
				isStruct[n] = true
			}
			if t.Category == "union" {
				isUnion[n] = true
			}
		}
	}
	for _, e := range reg.Enums {
		if e.Name != "" {
			known[e.Name] = adaType(e.Name)
		}
	}

	// API constants (VK_MAX_*, VK_UUID_SIZE, ...) -> integer values, for array dims.
	constants := map[string]string{}
	for _, e := range reg.Enums {
		if e.Name == "API Constants" {
			for _, d := range e.Enum {
				if d.Value != "" {
					if v, ok := parseHexDec(d.Value); ok {
						constants[d.Name] = v
					}
				}
			}
		}
	}

	// Named array component types (Ada forbids anonymous array components).
	arrayTypes := map[string]string{}
	var arrayDefs []string
	compArrayPending := map[string][]string{} // elemVk -> array decls, emitted after the element type (topo order)
	arrayName := func(elem string, sizes []int, composite bool, elemVk string) string {
		sig := elem + fmt.Sprint(sizes)
		if n, ok := arrayTypes[sig]; ok {
			return n
		}
		tag := elem
		for _, p := range []string{"Interfaces.C.", "Interfaces.", "System."} {
			tag = strings.TrimPrefix(tag, p)
		}
		tag = strings.ReplaceAll(tag, ".", "_")
		var ss, rs []string
		for _, s := range sizes {
			ss = append(ss, strconv.Itoa(s))
			rs = append(rs, fmt.Sprintf("0 .. %d", s-1))
		}
		name := "Arr_" + tag + "_" + strings.Join(ss, "x")
		arrayTypes[sig] = name
		decl := fmt.Sprintf("   type %s is array (%s) of %s\n     with Convention => C;\n", name, strings.Join(rs, ", "), elem)
		if composite {
			compArrayPending[elemVk] = append(compArrayPending[elemVk], decl) // wait for the element type
		} else {
			arrayDefs = append(arrayDefs, decl)
		}
		return name
	}

	var b strings.Builder
	seenT := map[string]bool{}
	seenC := map[string]bool{}
	skipped := 0
	typeDecl := func(name, decl string) bool {
		key := strings.ToLower(name) // Ada identifiers are case-insensitive
		if seenT[key] {
			skipped++
			return false
		}
		seenT[key] = true
		b.WriteString(decl)
		return true
	}
	constDecl := func(name, decl string) bool {
		if seenC[name] {
			return false
		}
		seenC[name] = true
		b.WriteString(decl)
		return true
	}
	section := func(title string) {
		b.WriteString("\n   ----------------------------------------------------------------\n")
		fmt.Fprintf(&b, "   --  %s\n", title)
		b.WriteString("   ----------------------------------------------------------------\n")
	}

	b.WriteString("--  GENERATED by vkgen from vk.xml -- do not edit by hand.\n")
	b.WriteString("--  The Vulkan thin binding, stamped from the Khronos registry.\n\n")
	b.WriteString("with Interfaces.C;\n")
	b.WriteString("with System;\n\n")
	b.WriteString("package Vk is\n")

	handles, flagTypes, enumTypes, consts, structs := 0, 0, 0, 0, 0

	section("Handles")
	for _, t := range reg.Types.Type {
		if t.Category == "handle" && t.Name() != "" {
			n := adaType(t.Name())
			if typeDecl(n, fmt.Sprintf("   subtype %s is System.Address;\n", n)) {
				handles++
			}
		}
	}

	section("Flag types")
	for _, t := range reg.Types.Type {
		if t.Category == "bitmask" && t.Name() != "" {
			base := "Interfaces.Unsigned_32"
			if t.Inner == "VkFlags64" {
				base = "Interfaces.Unsigned_64"
			}
			n := adaType(t.Name())
			if typeDecl(n, fmt.Sprintf("   subtype %s is %s;\n", n, base)) {
				flagTypes++
			}
		}
	}

	section("Enumerations")
	for _, e := range reg.Enums {
		if e.Type != "enum" || e.Name == "" {
			continue
		}
		tn := adaType(e.Name)
		if !typeDecl(tn, fmt.Sprintf("   type %s is new Interfaces.C.int;\n", tn)) {
			continue
		}
		enumTypes++
		for _, d := range e.Enum {
			if v, ok := enumValue(d); ok {
				if constDecl(adaConst(d.Name), fmt.Sprintf("   %s : constant %s := %s;\n", adaConst(d.Name), tn, v)) {
					consts++
				}
			}
		}
	}

	section("Flag bit value sets")
	for _, e := range reg.Enums {
		if e.Type != "bitmask" || e.Name == "" {
			continue
		}
		width, base := 32, "Interfaces.Unsigned_32"
		if e.Bitwidth == "64" {
			width, base = 64, "Interfaces.Unsigned_64"
		}
		tn := adaType(e.Name)
		if !typeDecl(tn, fmt.Sprintf("   subtype %s is %s;\n", tn, base)) {
			continue
		}
		for _, d := range e.Enum {
			if v, ok := bitValue(d, width); ok {
				if constDecl(adaConst(d.Name), fmt.Sprintf("   %s : constant %s := %s;\n", adaConst(d.Name), tn, v)) {
					consts++
				}
			}
		}
	}

	// Pre-pass: register every fixed-array component type, then emit them as
	// named types ahead of the structs (and unions) that use them.
	for _, t := range reg.Types.Type {
		if t.Category != "struct" && t.Category != "union" {
			continue
		}
		for _, m := range t.Members {
			if !appliesToVulkan(m.Api) {
				continue
			}
			if strings.Contains(m.Text, "[") || m.EnumDim != "" {
				if elem, sizes, composite, ok := arrayComponent(m, known, constants, isStruct, isUnion); ok && !composite {
					arrayName(elem, sizes, false, "")
				}
			}
		}
	}
	if len(arrayDefs) > 0 {
		section("Array component types")
		for _, d := range arrayDefs {
			b.WriteString(d)
		}
	}

	// Bitfield component types: one modular type per distinct C bitfield width,
	// so each packed field's component is exactly that many bits.
	var bitWidths []int
	bwSeen := map[int]bool{}
	for _, t := range reg.Types.Type {
		if t.Category != "struct" {
			continue
		}
		for _, m := range t.Members {
			if !appliesToVulkan(m.Api) {
				continue
			}
			if w, ok := bitfieldWidth(m.Text); ok && !bwSeen[w] {
				bwSeen[w] = true
				bitWidths = append(bitWidths, w)
			}
		}
	}
	if len(bitWidths) > 0 {
		section("Bitfield component types")
		for _, w := range bitWidths {
			b.WriteString(fmt.Sprintf("   type Bits_%d is mod 2**%d with Size => %d;\n", w, w, w))
		}
	}

	// Structs: render those whose members all resolve, in by-value dependency
	// order (a struct embedding another by value must follow it).
	section("Structs")
	render := func(t TypeDef) (string, []string, bool) {
		var fields, deps, prefix []string
		seenF := map[string]bool{}
		var ms []Member
		for _, m := range t.Members {
			if appliesToVulkan(m.Api) {
				ms = append(ms, m)
			}
		}
		bfGroup := 0
		i := 0
		for i < len(ms) {
			m := ms[i]
			// Bitfield run -> a 32-bit sub-record with a representation clause, so
			// the parent lays out naturally (no hand-computed offsets).
			if _, isBf := bitfieldWidth(m.Text); isBf {
				const wordBits = 32
				var comps, repLines []string
				bit := 0
				for i < len(ms) {
					mm := ms[i]
					w, bf := bitfieldWidth(mm.Text)
					if !bf || bit+w > wordBits {
						break
					}
					fn := adaIdent(mm.Name)
					if !seenF[strings.ToLower(fn)] {
						seenF[strings.ToLower(fn)] = true
						comps = append(comps, fmt.Sprintf("      %s : Bits_%d;", fn, w))
						repLines = append(repLines, fmt.Sprintf("      %s at 0 range %d .. %d;", fn, bit, bit+w-1))
					}
					bit += w
					i++
				}
				if len(comps) == 0 {
					continue
				}
				bfGroup++
				sub := fmt.Sprintf("%s_Bits_%d", adaType(t.Name()), bfGroup)
				prefix = append(prefix, fmt.Sprintf(
					"   type %s is record\n%s\n   end record\n     with Convention => C;\n   for %s use record\n%s\n   end record;\n   for %s'Size use %d;\n\n",
					sub, strings.Join(comps, "\n"), sub, strings.Join(repLines, "\n"), sub, wordBits))
				fields = append(fields, fmt.Sprintf("      bitfields_%d : %s;", bfGroup, sub))
				continue
			}
			fn := adaIdent(m.Name)
			if seenF[strings.ToLower(fn)] {
				i++
				continue // duplicate component name within this struct
			}
			seenF[strings.ToLower(fn)] = true
			if strings.Contains(m.Text, "[") || m.EnumDim != "" {
				elem, sizes, composite, ok := arrayComponent(m, known, constants, isStruct, isUnion)
				if !ok {
					return "", nil, false
				}
				if composite {
					deps = append(deps, m.Type) // element type must be emitted first
				}
				fields = append(fields, fmt.Sprintf("      %s : %s;", fn, arrayName(elem, sizes, composite, m.Type)))
				i++
				continue
			}
			mt, ok := memberType(m, known)
			if !ok {
				return "", nil, false
			}
			if !strings.Contains(m.Text, "*") && (isStruct[m.Type] || isUnion[m.Type]) {
				deps = append(deps, m.Type)
			}
			fields = append(fields, fmt.Sprintf("      %s : %s;", fn, mt))
			i++
		}
		if len(fields) == 0 {
			return "", nil, false
		}
		body := strings.Join(prefix, "") + fmt.Sprintf("   type %s is record\n%s\n   end record\n     with Convention => C;\n\n",
			adaType(t.Name()), strings.Join(fields, "\n"))
		return body, deps, true
	}
	// Unions -> Ada Unchecked_Union variant records (faithful C overlay; the
	// discriminant is not stored, every member is its own variant arm).
	renderUnion := func(t TypeDef) (string, []string, bool) {
		var arms, deps []string
		seenF := map[string]bool{}
		for _, m := range t.Members {
			if !appliesToVulkan(m.Api) {
				continue
			}
			fn := adaIdent(m.Name)
			if seenF[strings.ToLower(fn)] {
				continue
			}
			seenF[strings.ToLower(fn)] = true
			var mt string
			if strings.Contains(m.Text, "[") || m.EnumDim != "" {
				elem, sizes, composite, ok := arrayComponent(m, known, constants, isStruct, isUnion)
				if !ok {
					return "", nil, false
				}
				if composite {
					deps = append(deps, m.Type)
				}
				mt = arrayName(elem, sizes, composite, m.Type)
			} else {
				var ok bool
				mt, ok = memberType(m, known)
				if !ok {
					return "", nil, false
				}
				if !strings.Contains(m.Text, "*") && (isStruct[m.Type] || isUnion[m.Type]) {
					deps = append(deps, m.Type)
				}
			}
			arms = append(arms, fmt.Sprintf("            when %d =>\n               %s : %s;", len(arms), fn, mt))
		}
		if len(arms) == 0 {
			return "", nil, false
		}
		last := len(arms) - 1 // last arm must be `others` so the case is complete
		arms[last] = strings.Replace(arms[last], fmt.Sprintf("when %d =>", last), "when others =>", 1)
		body := fmt.Sprintf(
			"   type %s (Kind : Interfaces.C.unsigned := 0) is record\n"+
				"         case Kind is\n%s\n         end case;\n"+
				"   end record\n     with Unchecked_Union, Convention => C_Pass_By_Copy;\n\n",
			adaType(t.Name()), strings.Join(arms, "\n"))
		return body, deps, true
	}
	emittedS := map[string]bool{}
	for {
		progress := false
		for _, t := range reg.Types.Type {
			if (t.Category != "struct" && t.Category != "union") || t.Name() == "" || emittedS[t.Name()] {
				continue
			}
			if t.Alias != "" { // promoted/aliased type -> Ada subtype, once the target is on disk
				if !emittedS[t.Alias] {
					continue
				}
				if typeDecl(adaType(t.Name()), fmt.Sprintf("   subtype %s is %s;\n", adaType(t.Name()), adaType(t.Alias))) {
					structs++
				}
				emittedS[t.Name()] = true
				progress = true
				continue
			}
			var body string
			var deps []string
			var ok bool
			if t.Category == "union" {
				body, deps, ok = renderUnion(t)
			} else {
				body, deps, ok = render(t)
			}
			if !ok {
				continue
			}
			ready := true
			for _, d := range deps {
				if !emittedS[d] {
					ready = false
					break
				}
			}
			if !ready {
				continue
			}
			// Emit composite array types this struct/union uses (element deps are
			// already on disk), immediately before the type that uses them.
			for _, d := range deps {
				if pa := compArrayPending[d]; pa != nil {
					for _, decl := range pa {
						b.WriteString(decl)
					}
					delete(compArrayPending, d)
				}
			}
			if typeDecl(adaType(t.Name()), body) {
				structs++
			}
			emittedS[t.Name()] = true
			progress = true
		}
		if !progress {
			break
		}
	}
	structsDeferred := 0
	for _, t := range reg.Types.Type {
		if (t.Category == "struct" || t.Category == "union") && t.Name() != "" && !emittedS[t.Name()] {
			structsDeferred++
			if os.Getenv("VKGEN_DIAG") != "" {
				fmt.Fprintln(os.Stderr, "DEFER", t.Name())
			}
		}
	}

	// Commands: Import'd subprograms. Params map like struct members; pointers
	// become System.Address. Aliases and Vulkan-SC-only commands are skipped.
	section("Commands")
	cmds, cmdsDeferred := 0, 0
	seenSub := map[string]bool{}
	for _, c := range reg.Commands.Command {
		if c.Alias != "" || c.Proto.Name == "" || !appliesToVulkan(c.Api) {
			continue
		}
		var params []string
		good := true
		seenP := map[string]bool{}
		for _, p := range c.Param {
			if !appliesToVulkan(p.Api) {
				continue
			}
			pt, ok := mapType(p.Type, p.Text, p.EnumDim, known)
			if !ok {
				good = false
				break
			}
			pn := adaIdent(p.Name)
			if seenP[strings.ToLower(pn)] {
				continue
			}
			seenP[strings.ToLower(pn)] = true
			params = append(params, fmt.Sprintf("%s : %s", pn, pt))
		}
		if !good {
			cmdsDeferred++
			continue
		}
		sig := adaIdent(strings.TrimPrefix(c.Proto.Name, "vk"))
		if seenSub[strings.ToLower(sig)] {
			continue
		}
		retT, isFunc := mapType(c.Proto.Type, c.Proto.Text, "", known)
		var kind, ret string
		switch {
		case c.Proto.Type == "void" && !strings.Contains(c.Proto.Text, "*"):
			kind = "procedure"
		case isFunc:
			kind, ret = "function", " return "+retT
		default:
			cmdsDeferred++
			continue
		}
		seenSub[strings.ToLower(sig)] = true
		fmt.Fprintf(&b, "   %s %s", kind, sig)
		if len(params) > 0 {
			fmt.Fprintf(&b, "\n     (%s)", strings.Join(params, ";\n      "))
		}
		fmt.Fprintf(&b, "%s\n     with Import, Convention => C, External_Name => %q;\n\n", ret, c.Proto.Name)
		cmds++
	}

	b.WriteString("end Vk;\n")

	if err := os.WriteFile(os.Args[2], []byte(b.String()), 0o644); err != nil {
		panic(err)
	}
	fmt.Fprintf(os.Stderr,
		"vkgen: %d handles, %d flag types, %d enums, %d structs (+%d deferred), %d commands (+%d deferred), %d constants (%d dup) -> %s\n",
		handles, flagTypes, enumTypes, structs, structsDeferred, cmds, cmdsDeferred, consts, skipped, os.Args[2])
}
