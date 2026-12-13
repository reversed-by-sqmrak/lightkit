#!/usr/bin/env bash
# imports the prebuilt webkit port into build/engine. the app compiles against its headers and
# links the frameworks, so a missing or single-slice port must fail here, not at link time
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
dest="${LIGHTKIT_ENGINE:-${root}/build/engine}"
source_arg="${1:-${LIGHTKIT_REFERENCE_IPA:-}}"
tc="${LIGHTKIT_TC:-${THEOS:+${THEOS}/toolchain/linux/iphone/bin}}"

if [[ -n "${tc}" ]]; then
    lipo="${tc}/lipo"
else
    lipo="$(command -v lipo || true)"
fi
[[ -n "${lipo}" && -x "${lipo}" ]] || {
    printf 'no lipo: set LIGHTKIT_TC to the theos toolchain bin directory\n' >&2
    exit 1
}

frameworks=(WebKitLegacy.framework/WebKitLegacy WebCore.framework/WebCore
    JavaScriptCore.framework/JavaScriptCore libLegacyIOSRuntime.dylib
    libPAL.dylib libWTF.dylib libbmalloc.dylib)

is_macho() {
    case "$(od -An -tx1 -N4 -- "$1" 2>/dev/null | tr -d ' \n')" in
        feedface|feedfacf|cefaedfe|cffaedfe|cafebabe|cafebabf|bebafeca|bfbafeca) return 0 ;;
    esac
    return 1
}

# every mach-o the app loads has to hold both cpu slices, a thin framework links on one
# architecture and the app then dies before main on the other
verify_engine() {
    local dir="$1" binary slice_info missing=0 machos=0
    for binary in "${frameworks[@]}"; do
        [[ -f "${dir}/${binary}" ]] || {
            printf 'engine is incomplete: %s is missing under %s\n' "${binary}" "${dir}" >&2
            missing=1
            continue
        }
    done
    [[ "${missing}" -eq 0 ]] || return 1
    while IFS= read -r -d '' binary; do
        is_macho "${binary}" || continue
        machos=$((machos + 1))
        slice_info="$("${lipo}" -info "${binary}" 2>&1)" || {
            printf 'engine: %s is not a mach-o file\n' "${binary}" >&2
            return 1
        }
        for slice in armv7 arm64; do
            case " ${slice_info} " in
                *" ${slice} "*) ;;
                *) printf 'engine: %s has no %s slice\n' "${binary}" "${slice}" >&2; return 1 ;;
            esac
        done
    done < <(find "${dir}" -type f -print0)
    [[ "${machos}" -gt 0 ]] || {
        printf 'engine: no mach-o files under %s\n' "${dir}" >&2
        return 1
    }
    printf 'engine: %s mach-o files under %s, armv7 and arm64 in every one\n' "${machos}" "${dir}"
}

if [[ -d "${dest}/Frameworks" ]] && verify_engine "${dest}/Frameworks" >/dev/null 2>&1; then
    printf 'engine already imported into %s, armv7 and arm64 verified\n' "${dest}/Frameworks"
    exit 0
fi

[[ -n "${source_arg}" ]] || {
    printf 'no reference input: pass an ipa or a Frameworks directory, or set LIGHTKIT_REFERENCE_IPA\n' >&2
    exit 1
}

rm -rf "${dest}"
mkdir -p "${dest}"

if [[ -d "${source_arg}" ]]; then
    printf 'engine: copying %s\n' "${source_arg}"
    mkdir -p "${dest}/Frameworks"
    cp -a "${source_arg}/." "${dest}/Frameworks/"
elif [[ -f "${source_arg}" ]]; then
    printf 'engine: extracting Frameworks from %s\n' "${source_arg}"
    unzip -q "${source_arg}" 'Payload/LightKit.app/Frameworks/*' -d "${dest}"
    [[ -d "${dest}/Payload/LightKit.app/Frameworks" ]] || {
        printf '%s: no Payload/LightKit.app/Frameworks directory\n' "${source_arg}" >&2
        rm -rf "${dest}"
        exit 1
    }
    mv "${dest}/Payload/LightKit.app/Frameworks" "${dest}/Frameworks"
    rm -rf "${dest}/Payload"
else
    printf 'no reference input at %s\n' "${source_arg}" >&2
    exit 1
fi

verify_engine "${dest}/Frameworks"
