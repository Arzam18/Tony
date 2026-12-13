#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

VERSION="2.1"
NETWORK_FILE="${TONY_NETWORK_FILE:-netv5.tnns}"
OUTPUT="${TONY_OUTPUT:-dist/tony-${VERSION}-android-arm64}"
LUA_BIN="${LUA_BIN:-lua5.4}"

if ! command -v "$LUA_BIN" >/dev/null 2>&1; then
  if command -v lua >/dev/null 2>&1; then
    LUA_BIN=lua
  else
    echo "ERROR: Lua 5.4 or newer is required to run Tony's compiler (t.lua)." >&2
    exit 1
  fi
fi

"$LUA_BIN" -e 'local v=tonumber((_VERSION or ""):match("Lua (%d+%.%d+)")); assert(v and v >= 5.4, "Lua 5.4 or newer is required")'

if [[ ! -f "$NETWORK_FILE" ]]; then
  echo "ERROR: NNUE network not found: $NETWORK_FILE" >&2
  echo "Download Tony 2.1 netv5.tnns from the official release before building." >&2
  exit 1
fi

# tony.t declares GÖMÜLÜ_AĞ * GÖMÜLÜ_BAYT + 64 bytes.
python3 - "$NETWORK_FILE" <<'PY'
import os
import sys

path = sys.argv[1]
expected_size = 175_727_808
with open(path, "rb") as f:
    magic = f.read(8)
size = os.path.getsize(path)
if size != expected_size:
    raise SystemExit(f"ERROR: NNUE size mismatch: expected {expected_size}, got {size}")
if magic != b"TYKTNNS8":
    raise SystemExit(f"ERROR: invalid NNUE marker: {magic!r}; expected b'TYKTNNS8'")
print(f"Validated Tony 2.1 NNUE: {size} bytes, marker {magic.decode('ascii')}.")
PY

mkdir -p "$(dirname -- "$OUTPUT")"
rm -f "$OUTPUT"

echo "==> Generating Android Bionic ARM64 executable with Tony's own Lua compiler"
echo "    Target: AArch64 / Android API 24 / Bionic"
echo "    Baseline: ARMv8-A NEON"
echo "    Optional runtime kernels: DotProd and i8mm"
echo "    PGO: disabled for cross-target output (the compiler's PGO runner executes its target binary)"

"$LUA_BIN" t.lua tony.t \
  --arch android \
  --cpu arm64 \
  --instruction neon \
  --gom "$NETWORK_FILE" \
  --output "$OUTPUT"

chmod 755 "$OUTPUT"

# Prefer the NDK's LLVM inspection tools. No C/C++ cross-compilation is done:
# t.lua emits the AArch64 machine code and Android ELF directly.
LLVM_BIN="${LLVM_BIN:-}"
OBJDUMP="${OBJDUMP:-}"
if [[ -z "$OBJDUMP" && -n "$LLVM_BIN" && -x "$LLVM_BIN/llvm-objdump" ]]; then
  OBJDUMP="$LLVM_BIN/llvm-objdump"
elif [[ -z "$OBJDUMP" ]] && command -v llvm-objdump >/dev/null 2>&1; then
  OBJDUMP="$(command -v llvm-objdump)"
fi
if [[ -z "$OBJDUMP" || ! -x "$OBJDUMP" ]]; then
  echo "ERROR: llvm-objdump is required for ARM64 instruction verification." >&2
  exit 1
fi

# Validate ELF class/type/machine, Android interpreter, Bionic dependencies,
# imported startup/errno symbols, and page-size-compatible PT_LOAD alignment.
python3 - "$OUTPUT" <<'PY'
import os
import struct
import sys

path = sys.argv[1]
data = open(path, "rb").read()
if data[:4] != b"\x7fELF" or data[4] != 2 or data[5] != 1:
    raise SystemExit("ERROR: output is not a little-endian ELF64 file")
(
    e_type, e_machine, _e_version, entry, e_phoff, _e_shoff, _e_flags,
    _e_ehsize, e_phentsize, e_phnum, _e_shentsize, _e_shnum, _e_shstrndx,
) = struct.unpack_from("<HHIQQQIHHHHHH", data, 16)
if e_type != 3:
    raise SystemExit(f"ERROR: expected ET_DYN PIE, got e_type={e_type}")
if e_machine != 183:
    raise SystemExit(f"ERROR: expected AArch64 ELF (e_machine=183), got {e_machine}")
if e_phentsize != 56:
    raise SystemExit(f"ERROR: unexpected program-header size {e_phentsize}")

phdrs = []
for i in range(e_phnum):
    p = struct.unpack_from("<IIQQQQQQ", data, e_phoff + i * e_phentsize)
    phdrs.append({
        "type": p[0], "flags": p[1], "offset": p[2], "vaddr": p[3],
        "filesz": p[5], "memsz": p[6], "align": p[7],
    })

interp = next((p for p in phdrs if p["type"] == 3), None)
if not interp:
    raise SystemExit("ERROR: Android PT_INTERP is missing")
interpreter = data[interp["offset"]:interp["offset"] + interp["filesz"]].rstrip(b"\0").decode()
if interpreter != "/system/bin/linker64":
    raise SystemExit(f"ERROR: wrong Android ELF interpreter: {interpreter}")

loads = [p for p in phdrs if p["type"] == 1]
exec_loads = [p for p in loads if p["flags"] & 1]
if not exec_loads:
    raise SystemExit("ERROR: executable PT_LOAD segment is missing")
entry_segment = next((p for p in exec_loads if p["vaddr"] <= entry < p["vaddr"] + p["filesz"]), None)
if entry_segment is None:
    raise SystemExit("ERROR: ELF entry point is outside the executable PT_LOAD segment")
entry_offset = entry_segment["offset"] + (entry - entry_segment["vaddr"])
entry_words = struct.unpack_from("<12I", data, entry_offset)
if entry_words[0:2] != (0x910003e0, 0xaa1f03e1):
    raise SystemExit("ERROR: Android Bionic entry does not receive raw SP and null onexit arguments")
if 0xd63f0200 not in entry_words or 0xd4200000 not in entry_words:
    raise SystemExit("ERROR: Android entry is missing the __libc_init indirect call/trap sequence")
for p in loads:
    if p["align"] < 0x4000:
        raise SystemExit(f"ERROR: PT_LOAD alignment is below 16 KiB: {p['align']:#x}")
    if p["offset"] % p["align"] != p["vaddr"] % p["align"]:
        raise SystemExit("ERROR: PT_LOAD offset/address alignment is incongruent")

# Translate a virtual address in a file-backed PT_LOAD to a file offset.
def va_to_offset(va, size=1):
    for p in loads:
        if p["vaddr"] <= va and va + size <= p["vaddr"] + p["filesz"]:
            return p["offset"] + (va - p["vaddr"])
    raise SystemExit(f"ERROR: dynamic table address is not file-backed: {va:#x}")

dyn = next((p for p in phdrs if p["type"] == 2), None)
if not dyn:
    raise SystemExit("ERROR: PT_DYNAMIC is missing")
tags = {}
for off in range(dyn["offset"], dyn["offset"] + dyn["filesz"], 16):
    tag, value = struct.unpack_from("<qQ", data, off)
    if tag == 0:
        break
    tags.setdefault(tag, []).append(value)
else:
    raise SystemExit("ERROR: unterminated dynamic table")

strtab_va = tags.get(5, [None])[0]
strsz = tags.get(10, [None])[0]
if strtab_va is None or strsz is None:
    raise SystemExit("ERROR: dynamic string table is missing")
strtab_off = va_to_offset(strtab_va, strsz)
strtab = data[strtab_off:strtab_off + strsz]
def cstr(offset):
    end = strtab.find(b"\0", offset)
    if offset < 0 or end < 0:
        raise SystemExit("ERROR: malformed dynamic string table")
    return strtab[offset:end].decode("utf-8", "replace")

needed = [cstr(v) for v in tags.get(1, [])]
if "libc.so" not in needed:
    raise SystemExit(f"ERROR: Bionic libc dependency missing: {needed}")
if any(name.endswith(".so.6") for name in needed):
    raise SystemExit(f"ERROR: glibc dependency found in Android binary: {needed}")

# The compiler emits a SysV DT_HASH table; nchain gives the dynamic symbol count.
symtab_va = tags.get(6, [None])[0]
sym_ent = tags.get(11, [24])[0]
hash_va = tags.get(4, [None])[0]
if symtab_va is None or hash_va is None or sym_ent != 24:
    raise SystemExit("ERROR: dynamic symbol/hash table is incomplete")
hash_off = va_to_offset(hash_va, 8)
_nbuckets, nchain = struct.unpack_from("<II", data, hash_off)
symtab_off = va_to_offset(symtab_va, nchain * sym_ent)
imports = set()
for i in range(nchain):
    off = symtab_off + i * sym_ent
    st_name, _st_info, _st_other, st_shndx, _st_value, _st_size = struct.unpack_from("<IBBHQQ", data, off)
    if st_shndx == 0 and st_name:
        imports.add(cstr(st_name))
for bad in ("__libc_start_main", "__errno_location"):
    if bad in imports:
        raise SystemExit(f"ERROR: glibc-only startup/errno import found: {bad}")
for required in ("__libc_init", "__errno", "getauxval"):
    if required not in imports:
        raise SystemExit(f"ERROR: expected Bionic import is missing: {required}")

print("Validated Android AArch64 ELF64 PIE.")
print(f"  Interpreter: {interpreter}")
print(f"  NEEDED: {', '.join(needed)}")
print(f"  PT_LOAD alignment: {min(p['align'] for p in loads):#x} or greater (16 KiB compatible)")
print(f"  Dynamic imports: {len(imports)}; Bionic startup/errno/HWCAP symbols present")
print(f"  Executable PT_LOAD: {exec_loads[0]['filesz']} bytes")
PY

# Add a temporary .text section header so objdump scans the executable code
# only, not the embedded 175 MB NNUE payload in the data segment.
TEMP_ELF="$(mktemp)"
TEMP_DISASM="$(mktemp)"
trap 'rm -f "$TEMP_ELF" "$TEMP_DISASM"' EXIT
python3 - "$OUTPUT" "$TEMP_ELF" <<'PY'
import struct
import sys

source, destination = sys.argv[1:]
b = bytearray(open(source, "rb").read())
if b[:4] != b"\x7fELF" or b[4] != 2:
    raise SystemExit("ERROR: cannot add text section to non-ELF64 file")
phoff = struct.unpack_from("<Q", b, 32)[0]
phentsize, phnum = struct.unpack_from("<HH", b, 54)
code = None
for i in range(phnum):
    p_type, p_flags, p_offset, p_vaddr, _paddr, p_filesz, _memsz, _align = struct.unpack_from(
        "<IIQQQQQQ", b, phoff + i * phentsize
    )
    if p_type == 1 and (p_flags & 1):
        code = (p_offset, p_vaddr, p_filesz)
        break
if code is None:
    raise SystemExit("ERROR: executable PT_LOAD not found for disassembly")

shstr = b"\0.text\0.shstrtab\0"
shstr_off = len(b)
b.extend(shstr)
while len(b) % 8:
    b.append(0)
shoff = len(b)
null = bytes(64)
text = struct.pack("<IIQQQQIIQQ", 1, 1, 6, code[1], code[0], code[2], 0, 0, 4, 0)
shstrtab = struct.pack("<IIQQQQIIQQ", 7, 3, 0, 0, shstr_off, len(shstr), 0, 0, 1, 0)
b.extend(null + text + shstrtab)
struct.pack_into("<Q", b, 40, shoff)
struct.pack_into("<HHH", b, 58, 64, 3, 2)
with open(destination, "wb") as f:
    f.write(b)
PY

"$OBJDUMP" -d --triple=aarch64-linux-android --mattr=+dotprod "$TEMP_ELF" > "$TEMP_DISASM"
for mnemonic in cnt addv; do
  if ! grep -Eq "[[:space:]]${mnemonic}[[:space:]]" "$TEMP_DISASM"; then
    echo "ERROR: expected ARM64 NEON instruction '$mnemonic' was not found in executable code." >&2
    exit 1
  fi
done
# Tony's DotProd/i8mm kernels are runtime-selected code blobs stored in the
# generated data area. Check that their emitted 64-byte signatures are present.
python3 - "$ROOT/t.lua" "$OUTPUT" <<'PY'
import re
import sys

source_path, binary_path = sys.argv[1:]
source = open(source_path, encoding="utf-8").read()
needles = {}
for name in ("sparse_indis_dotprod", "sparse_indis_i8mm"):
    match = re.search(r"local\s+" + re.escape(name) + r"='([0-9a-f ]+)'", source)
    if not match:
        raise SystemExit(f"ERROR: Tony compiler runtime kernel is missing: {name}")
    needles[name] = bytes.fromhex(match.group(1))[:64]

found = {name: False for name in needles}
carry = b""
with open(binary_path, "rb") as f:
    while chunk := f.read(1024 * 1024):
        block = carry + chunk
        for name, needle in needles.items():
            if not found[name] and needle in block:
                found[name] = True
        if all(found.values()):
            break
        carry = block[-max(map(len, needles.values())):]
missing = [name for name, ok in found.items() if not ok]
if missing:
    raise SystemExit("ERROR: runtime SIMD kernel blob(s) not found in output: " + ", ".join(missing))
print("Verified embedded runtime SIMD kernels: NEON baseline + DotProd + i8mm dispatch payloads.")
PY

NNUE_SHA256="$(sha256sum "$NETWORK_FILE" | awk '{print $1}')"
BIN_SHA256="$(sha256sum "$OUTPUT" | awk '{print $1}')"
cat > "${OUTPUT}.BUILD-INFO.txt" <<INFO
Tony 2.1 — Android Bionic ARM64
================================
Target: aarch64-linux-android (Android API 24)
ELF: ELF64 PIE, interpreter /system/bin/linker64
C runtime: Android Bionic (libc.so / libm.so)
Baseline ISA: ARMv8-A NEON
Runtime-selected kernels: NEON, DotProd, i8mm (HWCAP/HWCAP2 detection)
Compiler: Tony's t.lua native-code generator (Lua 5.4+ build host)
PGO: omitted for cross-target build; Tony's PGO mode executes the generated target binary
NNUE: netv5.tnns (embedded)
NNUE size: 175727808 bytes
NNUE SHA-256: ${NNUE_SHA256}
Executable SHA-256: ${BIN_SHA256}
INFO

file "$OUTPUT"
echo "NEON executable-code instruction checks:"
for mnemonic in cnt addv; do
  count="$(grep -Ec "[[:space:]]${mnemonic}[[:space:]]" "$TEMP_DISASM")"
  echo "  $mnemonic: $count"
done
echo "Build output: $OUTPUT"
echo "Build information: ${OUTPUT}.BUILD-INFO.txt"
