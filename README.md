# lightkit

a webkit browser for classic ios, reconstructed from `LightKit-universal.ipa`
(`org.webkit.LightweightBrowser`).

the app source is a binary reconstruction: the objective-c metadata and string literals of the
shipped binary are the acceptance fixtures (`tests/reference-metadata.json`,
`tests/reference-strings.json`). the webkit port ships as prebuilt dylibs from that same ipa and
is not built here.

## slices

- armv7: deployment target ios 4.3
- arm64: deployment target ios 7.0
- one fat binary for iphone and ipad, bundle id `org.webkit.LightweightBrowser`, `lightkit` url
  scheme

## layout

- `app/`: one header and one implementation per class
- `vendor/LegacyIOSWebKit/Headers/`: the api of the prebuilt port
- `resources/`: icons, launch images, toolbar images, start page and smoke test page
- `packaging/`: `Info.plist` and the `ldid` entitlement file
- `scripts/`: engine import and bundle staging
- `tests/`: the reference metadata fixture and the comparison script
- `meow.toml`: the only build entry point

## build

the engine frameworks are imported once from the reference ipa, then every build is `make ipa`:

```sh
scripts/import_engine.sh ~/dev/LightKit-universal.ipa
make ipa
make verify
```

`make verify` checks the built binary against those fixtures. `make ipa` writes
`build/ios/LightKit-v0.1.ipa`. it compiles both slices with `-fno-objc-arc`,
links `WebKitLegacy` and `WebCore` from the imported engine, lipos the slices, signs the universal
binary with `ldid -S packaging/entitlements.plist` and packs the bundle with the framework tree at
`Payload/LightKit.app/Frameworks`.

toolchain, sdks and the engine directory are overrideable with `LIGHTKIT_TC`, `LIGHTKIT_SDK_V7`,
`LIGHTKIT_SDK_V64` and `LIGHTKIT_ENGINE`. setting `LIGHTKIT_REFERENCE_IPA` lets `make ipa` import
the engine in the same run.

the ipa is signed with ldid and installs on a jailbroken device. it is not signed with an apple
identity.

built with meow by sqmrak, https://github.com/sqmrak/meow

reversed by sqmrak :P
