"""Rebuild the R3000 patch header with GNU MIPS binutils."""

import argparse
from pathlib import Path
import struct
import subprocess
import tempfile


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("binutils", type=Path, help="directory containing MIPS binutils")
parser.add_argument("--prefix", default="mipsel-none-elf-")
args = parser.parse_args()
source = Path(__file__).resolve().parent


def run(tool, *argv):
    path = args.binutils / (args.prefix + tool)
    if not path.is_file():
        path = path.with_suffix(path.suffix + ".exe")
    return subprocess.check_output([path.resolve(), *argv], cwd=source)


with tempfile.TemporaryDirectory() as temp:
    obj = Path(temp) / "geometry.o"
    elf = obj.with_suffix(".elf")
    binary = obj.with_suffix(".bin")
    run("as", "-EL", "-mips1", "geometry.S", "-o", obj)
    run("ld", "-EL", "-T", "geometry.ld", "-e", "spyro_frame", obj, "-o", elf)
    run("objcopy", "-O", "binary", "-j", ".text", elf, binary)
    code = binary.read_bytes()
    symbols = {}
    for line in run("nm", elf).decode("ascii").splitlines():
        address, _, name = line.split()
        # Some MIPS nm builds sign-extend 32-bit virtual addresses.
        value = int(address, 16)
        if 0xFFFFFFFF80000000 <= value <= 0xFFFFFFFFFFFFFFFF:
            value &= 0xFFFFFFFF
        if not 0 <= value <= 0xFFFFFFFF:
            raise ValueError(f"{name} is outside the R3000 address space")
        symbols[name] = value

# GNU binutils can pad the text section past the hook. Ship only its instructions.
size = symbols["spyro_frame_end"] - symbols["spyro_frame"]
if not 0 < size <= len(code) or size % 4:
    raise ValueError("Invalid Spyro frame hook size")
words = struct.unpack("<" + "I" * (size // 4), code[:size])
lines = ["/* Made by build.py from geometry.S: do not edit. */",
         f"#define SPYRO_GEOMETRY_CODE 0x{symbols['spyro_frame']:08X}u"]
for name in ("spyro_geometry_param", "spyro_winding_budget", "spyro_winding_max",
             "spyro_arena_first", "spyro_arena_second", "spyro_arena_size",
             "spyro_quad", "spyro_triangle", "spyro_centre", "spyro_centres",
             *(f"spyro_pack_{i}" for i in range(8))):
    lines.append(f"#define {name.upper()} 0x{symbols[name]:08X}u")
lines.append("static const uint32_t spyro_geometry_code[] = {")
for i in range(0, len(words), 6):
    lines.append("   " + " ".join(f"0x{word:08X}u," for word in words[i:i + 6]))
lines.extend(["};", ""])
(source / "geometry_code.h").write_text("\n".join(lines), encoding="ascii", newline="\n")
