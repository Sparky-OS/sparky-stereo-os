#!/usr/bin/env python3
"""Write the two WebAssembly modules of row 820's WebAssembly page, assembled by hand (no toolchain).

add.wasm:  (func (export "add") (param i32 i32) (result i32) local.get 0 local.get 1 i32.add)  -> add(2, 40) = 42
simd.wasm: (func (export "simd") (result i32)
             v128.const i32x4 1 2 3 4  v128.const i32x4 10 20 30 40  i32x4.add  i32x4.extract_lane 3)  -> 44
Opcodes from the WebAssembly Core Specification 2.0, 5.4 (instructions) and 5.4.8 (vector instructions):
v128.const 0xFD 12, i32x4.extract_lane 0xFD 27 lane, i32x4.add 0xFD 174 (LEB128 0xAE 0x01).
Usage: make-wasm.py OUTDIR
"""
import struct
import sys
from pathlib import Path

HEADER = b"\x00asm\x01\x00\x00\x00"


def section(sid, body):
    assert len(body) < 128
    return bytes([sid, len(body)]) + body


def module(functype, name, code):
    types = section(1, b"\x01" + functype)
    funcs = section(3, b"\x01\x00")
    exports = section(7, b"\x01" + bytes([len(name)]) + name + b"\x00\x00")
    body = b"\x00" + code + b"\x0b"
    assert len(body) < 128
    codes = section(10, b"\x01" + bytes([len(body)]) + body)
    return HEADER + types + funcs + exports + codes


add = module(b"\x60\x02\x7f\x7f\x01\x7f", b"add", b"\x20\x00\x20\x01\x6a")
v1 = struct.pack("<4i", 1, 2, 3, 4)
v2 = struct.pack("<4i", 10, 20, 30, 40)
simd = module(b"\x60\x00\x01\x7f", b"simd", b"\xfd\x0c" + v1 + b"\xfd\x0c" + v2 + b"\xfd\xae\x01" + b"\xfd\x1b\x03")
out = Path(sys.argv[1])
(out / "add.wasm").write_bytes(add)
(out / "simd.wasm").write_bytes(simd)
print("add.wasm", len(add), "bytes; simd.wasm", len(simd), "bytes")
