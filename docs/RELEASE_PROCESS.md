# Release Process

This is the maintainer release checklist.

## 1. Confirm Version Targets

Check:

- `CHANGELOG.md`
- `README.md`
- `NOTICE`
- `Vendor/apple-container/<version>/README.md`
- `Scripts/build-app.sh`
- `Scripts/prepare-vendor-cli.sh`

## 2. Run Checks

```sh
./Scripts/check-oss-ready.sh
./Scripts/smoke-gui-refresh.sh
```

The GUI smoke test launches the built app and records the real bundled `container` CLI calls. It must pass before publishing a zip so Dashboard refresh cannot regress into unavailable machine-plugin calls or invalid `--format json` flag combinations.

## 3. Build the Artifact

```sh
./Scripts/release-zip.sh
```

The zip appears under `Build/`.

## 4. Inspect the App

Confirm:

- app icon is present
- bundled CLI exists at `Contents/Resources/container-cli/bin/container`
- `container --version` reports the expected version
- `Info.plist` contains `CFBundleIconFile`

## 5. Sign and Notarize

Until signing is implemented, release notes must clearly state that the artifact is unsigned and not notarized.

See [SIGNING_AND_NOTARIZATION.md](SIGNING_AND_NOTARIZATION.md).

## 6. Publish

Example:

```sh
gh release create v<version> Build/AppleContainerDesktop-<version>.zip \
  --title "Apple Container Desktop v<version>" \
  --notes-file RELEASE_NOTES.md
```

## 7. Verify GitHub Release

```sh
gh release view v<version> --json tagName,name,url,assets
```

Confirm the artifact is attached and downloadable.
