#!/usr/bin/env python3
"""compare the objective-c metadata of a built LightKit binary with the reference fixture.

the reference was extracted from the shipped ipa with otool -ov. this script parses the same
otool output for the built binary and compares class names, superclasses, ivars (name and
offset), properties, protocol conformances and method selectors per class. method type
encodings are not compared: clang and the original sdk differ in harmless spellings.

usage: verify_metadata.py [--otool PATH] [--arch armv7|arm64] [--binary PATH]
       [--reference PATH] [--quiet]
"""

import argparse
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_REFERENCE = os.path.join(HERE, "reference-metadata.json")


def indent_of(line):
    return len(line) - len(line.lstrip())


def parse_metadata(text):
    classes = {}
    protocols = {}
    lines = text.splitlines()

    class_start = None
    class_end = len(lines)
    for index, line in enumerate(lines):
        match = re.match(r"Contents of \(__DATA,__(\w+)\)", line.strip())
        if not match:
            continue
        if match.group(1) == "objc_classlist":
            class_start = index
        elif match.group(1) == "objc_classrefs" and class_start is not None:
            class_end = index
    if class_start is None:
        raise SystemExit("no __objc_classlist in otool output")

    for index in range(class_start, class_end):
        line = lines[index]
        if indent_of(line) != 0:
            continue
        match = re.match(r"[0-9a-f]+ 0x[0-9a-f]+ _OBJC_CLASS_\$_(\w+)$", line.strip())
        if not match:
            continue
        entry = {"super": None, "size": None, "start": None, "ivars": [], "props": [],
                 "methods": [], "protocols": []}
        classes[match.group(1)] = entry
        for offset in range(index + 1, min(index + 4, len(lines))):
            found = re.match(r"superclass\s+\S+\s+_OBJC_CLASS_\$_(\w+)", lines[offset].strip())
            if found:
                entry["super"] = found.group(1)
            if "_OBJC_CLASS_RO_" in lines[offset]:
                break

    for index, line in enumerate(lines):
        match = re.search(r"__OBJC_CLASS_RO_\$_(\w+)$", line.strip())
        if match:
            name = match.group(1)
            for offset in range(index + 1, min(index + 8, len(lines))):
                found = re.match(r"instanceSize\s+(\d+)", lines[offset].strip())
                if found and name in classes:
                    classes[name]["size"] = int(found.group(1))
                found = re.match(r"instanceStart\s+(\d+)", lines[offset].strip())
                if found and name in classes:
                    classes[name]["start"] = int(found.group(1))

    current = None
    index = 0
    while index < len(lines):
        stripped = lines[index].strip()
        base = indent_of(lines[index])
        match = re.search(r"__OBJC_\$_INSTANCE_METHODS_(\w+)", stripped)
        kind = "methods"
        if not match:
            match = re.search(r"__OBJC_\$_CLASS_METHODS_(\w+)", stripped)
            kind = "methods"
        if not match:
            match = re.search(r"__OBJC_CLASS_PROTOCOLS_\$_(\w+)$", stripped)
            if match and match.group(1) in classes:
                index += 1
                while index < len(lines) and indent_of(lines[index]) > base:
                    if indent_of(lines[index]) == base + 4:
                        found = re.search(r"__OBJC_PROTOCOL_\$_(\w+)$", lines[index].strip())
                        if found:
                            classes[match.group(1)]["protocols"].append(found.group(1))
                    index += 1
                continue
            match = re.search(r"__OBJC_\$_INSTANCE_VARIABLES_(\w+)$", stripped)
            if match and match.group(1) in classes:
                current = ("ivars", match.group(1))
                index += 1
                while index < len(lines) and indent_of(lines[index]) == base + 4:
                    found = re.match(r"offset\s+0x[0-9a-f]+\s+_OBJC_IVAR_\$_\w+\.(\S+)\s+(\d+)$",
                                     lines[index].strip())
                    if found:
                        classes[current[1]]["ivars"].append([found.group(1), int(found.group(2))])
                        index += 3
                        continue
                    index += 1
                continue
            match = re.search(r"__OBJC_\$_PROP_LIST_(\w+)$", stripped)
            if match and match.group(1) in classes:
                index += 1
                while index < len(lines) and indent_of(lines[index]) == base + 4:
                    found = re.match(r"name\s+0x[0-9a-f]+\s+(\S+)$", lines[index].strip())
                    if found:
                        classes[match.group(1)]["props"].append(found.group(1))
                        index += 2
                        continue
                    index += 1
                continue
            match = re.search(r"__OBJC_\$_PROTOCOL_INSTANCE_METHODS_(\w+)", stripped)
            if match:
                owner = match.group(1)
                optional = owner.startswith("OPT_")
                if optional:
                    owner = owner[4:]
                entry = protocols.setdefault(owner, {"methods": [], "optional": [], "props": []})
                index += 1
                while index < len(lines) and indent_of(lines[index]) == base + 4:
                    found = re.match(r"name\s+0x[0-9a-f]+\s+(\S+)$", lines[index].strip())
                    if found:
                        (entry["optional"] if optional else entry["methods"]).append(found.group(1))
                        index += 2
                        continue
                    index += 1
                continue
            match = re.search(r"__OBJC_\$_PROP_LIST_(\w+)$", stripped)
            if match and match.group(1) in protocols:
                index += 1
                while index < len(lines) and indent_of(lines[index]) == base + 4:
                    found = re.match(r"name\s+0x[0-9a-f]+\s+(\S+)$", lines[index].strip())
                    if found:
                        protocols[match.group(1)]["props"].append(found.group(1))
                        index += 2
                        continue
                    index += 1
                continue
            index += 1
            continue
        name = match.group(1)
        index += 1
        while index < len(lines) and indent_of(lines[index]) == base + 4:
            found = re.match(r"name\s+0x[0-9a-f]+\s+(\S+)$", lines[index].strip())
            if found:
                if name in classes:
                    classes[name]["methods"].append(found.group(1))
                index += 2
                continue
            index += 1
        continue
    return classes, protocols


def protocol_property_names(reference, actual_protocols):
    names = set()
    for proto in actual_protocols.values():
        names.update(proto["props"])
    for proto in reference.get("protocols", {}).values():
        names.update(proto.get("props", []))
    return names


def is_protocol_accessor(selector, property_names):
    if not property_names:
        return False
    if selector in property_names:
        return True
    for name in property_names:
        if selector == "set" + name[0].upper() + name[1:] + ":" and len(name) > 1:
            return True
        if selector == "is" + name[0].upper() + name[1:] and len(name) > 1:
            return True
    return False


def compare(reference, actual, actual_protocols):
    problems = []
    # clang emits the properties of adopted protocols into the class property list, and the
    # sdk the class is built against decides which protocol properties exist, so only the
    # class's own properties are comparable
    protocol_properties = protocol_property_names(reference, actual_protocols)
    ref_classes = reference["classes"]
    act_classes = actual

    for name in sorted(ref_classes):
        if name not in act_classes:
            problems.append(f"missing class {name}")
            continue
        ref = ref_classes[name]
        act = act_classes[name]
        if ref["super"] != act["super"]:
            problems.append(f"{name}: super {ref['super']} != {act['super']}")
        # superclass sizes come from the sdk the class was compiled against, so only the
        # layout after instanceStart is comparable. the runtime slides the ivars otherwise.
        if ref.get("own") is not None and act["start"] is not None and act["size"] is not None:
            own = act["size"] - act["start"]
            if ref["own"] != own:
                problems.append(f"{name}: own ivar size {ref['own']} != {own}")
        want = {tuple(pair) for pair in ref["ivars"]}
        have = {tuple([pair[0], pair[1] - act["start"]]) for pair in act["ivars"]}
        for pair in sorted(want - have):
            problems.append(f"{name}: missing ivar {pair[0]} at +{pair[1]}")
        for pair in sorted(have - want):
            problems.append(f"{name}: extra ivar {pair[0]} at +{pair[1]}")
        want_methods = set(ref["methods"])
        have_methods = set(act["methods"])
        for selector in sorted(want_methods - have_methods):
            problems.append(f"{name}: missing method {selector}")
        for selector in sorted(have_methods - want_methods):
            if not is_protocol_accessor(selector, protocol_properties):
                problems.append(f"{name}: extra method {selector}")
        want_props = set(ref["props"])
        have_props = set(act["props"])
        for prop in sorted(want_props - have_props):
            problems.append(f"{name}: missing property {prop}")
        for prop in sorted(have_props - want_props):
            if prop not in protocol_properties:
                problems.append(f"{name}: extra property {prop}")
        want_protocols = set(ref["protocols"])
        have_protocols = set(act["protocols"])
        for proto in sorted(want_protocols - have_protocols):
            problems.append(f"{name}: missing protocol {proto}")
        for proto in sorted(have_protocols - want_protocols):
            problems.append(f"{name}: extra protocol {proto}")

    ref_protocols = reference["protocols"]
    for name in sorted(ref_protocols):
        if name not in actual_protocols:
            problems.append(f"missing protocol {name}")
            continue
        ref = ref_protocols[name]
        act = actual_protocols[name]
        for selector in sorted(set(ref["methods"]) - set(act["methods"])):
            problems.append(f"protocol {name}: missing method {selector}")
        for selector in sorted(set(act["methods"]) - set(ref["methods"])):
            problems.append(f"protocol {name}: extra method {selector}")
        for selector in sorted(set(ref["optional"]) - set(act["optional"])):
            problems.append(f"protocol {name}: missing optional method {selector}")
    return problems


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

    output = subprocess.run([otool, "-arch", args.arch, "-ov", args.binary],
                            check=True, capture_output=True, text=True).stdout
    classes, protocols = parse_metadata(output)
    with open(args.reference) as handle:
        fixture = json.load(handle)
    reference = fixture[args.arch] if args.arch in fixture else fixture
    problems = compare(reference, classes, protocols)
    if problems:
        for problem in problems:
            print(problem)
        print(f"{len(problems)} metadata problems on {args.arch}")
        return 1
    if not args.quiet:
        print(f"{args.arch}: metadata matches the reference "
              f"({len(classes)} classes, {len(protocols)} protocols)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
