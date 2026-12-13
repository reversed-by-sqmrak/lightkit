#!/usr/bin/env python3
"""compare the string literals of a built LightKit binary with the reference fixture.

the fixture holds the `__TEXT,__cstring` and `__TEXT,__ustring` literals of the shipped
binary, filtered to the strings a person or a protocol reads: ui text, log formats, urls,
plist and environment keys, notification names and selector names. compiler encodings, debug
paths and the symbol table are not part of it.

missing literals fail the check. new literals are reported for review but do not fail: a
compiler may merge or spell a constant differently without changing behaviour.

usage: check_strings.py [--otool PATH] [--arch armv7|arm64] [--binary PATH]
       [--reference PATH] [--quiet]
"""

import argparse
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_REFERENCE = os.path.join(HERE, "reference-strings.json")
ENCODING = re.compile(r"^[Tt][@A-Za-z{(^]")


def section_bytes(otool, arch, binary, section):
    output = subprocess.run([otool, "-arch", arch, "-s", "__TEXT", section, binary],
                            check=True, capture_output=True, text=True).stdout
    data = bytearray()
    for line in output.splitlines():
        match = re.match(r"^[0-9a-f]{8,16}\s+(.*)$", line)
        if not match:
            continue
        for token in match.group(1).split():
            if re.fullmatch(r"[0-9a-f]{8}", token):
                data += int(token, 16).to_bytes(4, "little")
    return bytes(data)


def literals(otool, arch, binary):
    found = set()
    for match in re.finditer(rb"[ -~]{4,}", section_bytes(otool, arch, binary, "__cstring")):
        found.add(match.group().decode())
    data = section_bytes(otool, arch, binary, "__ustring")
    index = 0
    while index + 1 < len(data):
        chars = []
        cursor = index
        while cursor + 1 < len(data) and data[cursor + 1] == 0 and 32 <= data[cursor] < 127:
            chars.append(chr(data[cursor]))
            cursor += 2
        if len(chars) >= 4:
            found.add("".join(chars))
        index = cursor if cursor > index else index + 1
    return found


def keep(value):
    if len(value) < 5:
        return False
    if value.startswith(("/Users", "/Volumes", "/usr", "/System", "/tmp", "../")):
        return False
    if ENCODING.match(value):
        return False
    if re.search(r"@0:|\^?\d+@\d+:", value):
        return False
    if re.fullmatch(r"[A-Za-z0-9+/=]{20,}", value):
        return False
    if not re.search(r"[a-z]{2}", value):
        return False
    if re.match(r"^(GCC_except_table|__|_)", value):
        return False
    if ".o" in value and "/" in value:
        return False
    return True


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--otool", default=os.environ.get("LIGHTKIT_OTOOL"))
    parser.add_argument("--arch", default="armv7")
    parser.add_argument("--binary", default="build/fat/LightKit")
    parser.add_argument("--reference", default=DEFAULT_REFERENCE)
    parser.add_argument("--quiet", action="store_true")
    args = parser.parse_args()

    otool = args.otool
    if not otool:
        toolchain = os.environ.get("LIGHTKIT_TC")
        if toolchain:
            otool = os.path.join(toolchain, "otool")
    if not otool or not os.path.exists(otool):
        raise SystemExit("set --otool or LIGHTKIT_OTOOL (the theos toolchain otool)")
    if not os.path.exists(args.binary):
        raise SystemExit(f"no binary at {args.binary}")

    with open(args.reference) as handle:
        fixture = json.load(handle)
    expected = set(fixture[args.arch] if args.arch in fixture else fixture)

    actual = literals(otool, args.arch, args.binary)
    missing = sorted(expected - actual)
    extra = sorted(value for value in actual - expected if keep(value))
    if missing:
        for value in missing:
            print(f"missing literal: {value!r}")
        print(f"{len(missing)} missing string literals on {args.arch}")
        return 1
    if not args.quiet:
        print(f"{args.arch}: string literals match the reference ({len(expected)} checked)")
        if extra:
            print(f"{args.arch}: {len(extra)} new non-reference literals, review them")
    return 0


if __name__ == "__main__":
    sys.exit(main())
