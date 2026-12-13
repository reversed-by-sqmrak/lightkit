#!/usr/bin/env bash
# flattens the bundle resources into one directory. ios looks up icons, launch images, toolbar
# images and html pages by name in the bundle root, not in the source subdirectories
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
stage="${1:-${root}/build/stage/LightKit.app}"

cd "${root}"

rm -rf "${stage}"
mkdir -p "${stage}"
cp resources/icons/*.png resources/launch/*.png resources/ui/*.png resources/html/*.html "${stage}/"
cp packaging/Info.plist "${stage}/"

# names the plist, uikit and the launch image lookup ask for. a rename here ships a bundle
# without the image it was meant to carry, and nothing at build time would catch it
expected=(Icon.png Icon@2x.png Icon-72.png Icon-72@2x.png
    Default.png Default@2x.png Default-568h@2x.png Default-667h@2x.png
    Default-Portrait~ipad.png Default-Portrait@2x~ipad.png Default-Portrait-736h@3x.png
    Default-Landscape~ipad.png Default-Landscape@2x~ipad.png Default-Landscape-736h@3x.png
    URL@2x~iphone.png URLInactive@2x~iphone.png URLProgress@2x~iphone.png
    URL~ipad.png URLInactive~ipad.png URLProgress~ipad.png
    LightKitStartPage.html RepositorySmokeTest.html Info.plist)

missing=0
for name in "${expected[@]}"; do
    [[ -f "${stage}/${name}" ]] || {
        printf 'staged bundle is missing %s\n' "${name}" >&2
        missing=1
    }
done
[[ "${missing}" -eq 0 ]] || exit 1

printf 'staged %s files into %s\n' "$(find "${stage}" -type f | wc -l)" "${stage}"
