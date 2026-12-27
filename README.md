# Smoke and Signal

A Napoleonic battle game where every order travels by flag. Made with Godot 4.8.

![Smoke and Signal](game/art/splash.png)

![The main menu](docs/main_menu.jpg)

![A farmland battlefield](docs/farmland.jpg)

![The end of a battle](docs/end_screen.jpg)

![The order wheel](docs/order_wheel.jpg)

## Play
Download `SignalAndSmoke.exe` from [Releases](../../releases) and run it. You need nothing else.

See [what is new](CHANGELOG.md).

## Work on it
1. Get the files: green **Code** button > **Download ZIP**, or GitHub Desktop.
2. In Godot, choose **Import** and pick `game/project.godot`.
3. Press F5.

## What is where
| Folder | Contents |
|---|---|
| `game/` | The Godot project. Its own [README](game/README.md) explains the rules and which file does what |
| `game/blender/` | The Blender file with all models, and the script that exports them to the game |
| `game/test/` | Automatic tests and practice battles |
| `tools/models/` | Python code that builds the models. `nations.py` says what every army wears |
| `tools/art/` | Python code that draws the flags |
| `tools/sounds/` | Python code that builds the sounds |
| `docs/` | Pictures |

## For developers
Run a test: `godot --headless --path game res://test/func.tscn`
Simulate a battle: `godot --headless --path game res://test/sim.tscn -- ai 1`
Build the exe: `godot --headless --path game --export-release "Signal and Smoke" SignalAndSmoke.exe`
Rebuild models: `pip install bpy`, then `python tools/models/make_blend.py` and `run_export.py`.
`make_blend.py` overwrites the .blend, so don't run it if you have edited the models by hand.
Rebuild sounds: needs numpy, scipy and ffmpeg, then `python tools/sounds/make_sounds.py`.
