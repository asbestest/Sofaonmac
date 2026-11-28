# Sofaonmac

An armchair for your Mac desktop. Drag files, folders, links or text onto it and they end up on the chair instead of cluttering the desktop. One click fans everything out, so you can open a file, put it back where it was, or drag it somewhere else.

![Sofaonmac](docs/screenshot.jpg)

- Nine seats to choose from, in three sizes that match the rugs of Rugonmac
- Everything stays in a normal folder, even while the app isn't running
- Lives in the menu bar and uses no CPU while idle
- In German when your Mac is set to German, in English otherwise

## Install

1. Download `Sofaonmac.zip` from [Releases](../../releases/latest) and unzip it.
2. Drag `Sofaonmac.app` into the Applications folder.
3. Run this once in Terminal, because the app isn't notarized:
   ```sh
   xattr -dr com.apple.quarantine /Applications/Sofaonmac.app
   ```
4. Open it.

Requires macOS 14 and a Mac with Apple silicon. Step by step: [Install.txt](Resources/Install.txt) ([Deutsch](Resources/Anleitung.txt)).

## Build

The Xcode Command Line Tools are enough.

```sh
scripts/build.sh --install        # build, copy to /Applications, start
scripts/test.sh                   # run the tests
scripts/package.sh                # tests, then dist/Sofaonmac.zip for sharing
scripts/add-sofa.sh <image> <id>  # cut out a new seat, then add it to SofaStyle.swift
```

Texts are written in English in the code; the German translations are in `Resources/de.lproj/Localizable.strings`.

## Where things are

- The files on the chair: `~/Library/Application Support/Sofaonmac/Auf dem Sofa` (Settings › Sofa folder › In Finder)
- Where each one came from: `~/Library/Application Support/Sofaonmac/sofa.json`
- Settings: the app's defaults (`io.github.asbestest.sofaonmac`)

Files dragged from another disk (USB stick, network share) are copied, like Finder does; the original stays where it was.
Nothing leaves your Mac: the app makes no network connections.

## Troubleshooting

- **A file didn't land (beep):** the app couldn't move it, for example because it's locked or you lack permission.
  The log says why:
  ```sh
  log show --last 1h --predicate 'subsystem == "io.github.asbestest.sofaonmac"' --info
  ```
  File names in it are hidden as `<private>`.
- **"Put back" puts a file on the desktop:** its original folder no longer exists.
- **`sofa.json.broken` appeared:** the list of original places couldn't be read. The files are all still on the chair;
  put back now sends them to the desktop. The old list is kept in that file.
- **Opening the app does nothing:** it lives in the menu bar (chair icon). Opening it again shows the settings.
