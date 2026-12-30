# PC Games

One folder per game, all built with [Godot](https://godotengine.org) (free, no royalties).
The Godot version for every game is in `GODOT_VERSION`.

| Folder | What it is |
| --- | --- |
| `takht-ya-tabut` | A dynasty game set in Mughal India: from servant to emperor, from 1522. In development. |
| `test-game` | A tiny game that proves the build and download path. Not a real game. |

## Playing

Games are built for Windows only, for now. Download the zip from the Releases page and unzip it. You don't need Godot.
The builds are not signed, because signing certificates cost money, so the first
launch shows a warning: choose "More info", then "Run anyway".

## Each game folder

- `project.godot`: the game. `config/version` in it is the version number.
- `export_presets.cfg`: build settings, with a preset named `Windows`.
- `DESIGN.md`: the one design doc, updated after every agreed change.
- `CREDITS.md`: every asset's source and licence.
- `tests/run_tests.gd`: automatic checks of the rules.

## Builds

GitHub tests and builds every game on each push, then starts the build on a real Windows
machine. On the default branch, a game whose `config/version` has no release yet
gets one, named `<folder>-v<version>`. To release a new version, raise that number.
