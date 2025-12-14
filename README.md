# wellMean — SDL Todo (Linux)

This is a small todo GUI app implemented using SDL2 + SDL2_ttf so it runs on Linux without SwiftUI.

Prerequisites
- Install development packages for SDL2 and SDL2_ttf. On Debian/Ubuntu:

```bash
sudo apt update
sudo apt install libsdl2-dev libsdl2-ttf-dev
```

- Ensure you have a TTF font installed (e.g. DejaVu). The app tries common font paths.

Build & Run

Prerequisites (Debian/Ubuntu example):

```bash
sudo apt update
sudo apt install build-essential pkg-config libsdl2-dev libsdl2-ttf-dev
```

Build and run the app:

```bash
swift build
swift run MyCLI
```

If pkg-config does not find SDL2/SDL2_ttf, ensure `pkg-config` is installed and that the SDL2 dev packages are installed in standard locations. You can also set `PKG_CONFIG_PATH` to help pkg-config find the libraries.

Notes
- The package declares system library targets for `CSDL2` and `CSDL2_ttf` which rely on your system's SDL2 headers/libraries (pkg-config).
- Todos are saved to `~/.local/share/wellMean/todos.json`.

Controls
- Keyboard:
	- Up/Down: navigate items
	- Space: toggle done/undone
	- a: enter add mode (type then Enter to add)
	- d: delete selected
	- q: quit
- Mouse / On-screen buttons:
	- Click a list item to select it
	- Click the checkbox area (left of item) to toggle done
	- Use the on-screen buttons at the bottom:
		- `Add`: enter add mode (also available with `a`)
		- `Toggle`: toggle the selected item's done state
		- `Delete`: delete the selected item
		- `Quit`: exit the app

Notes about text entry: when in add mode, the app starts SDL text-input. Type the todo title and press Enter to add; press Escape to cancel.

If you want a GTK (ADwaita) version instead, I can switch to GTK bindings (libadwaita) — tell me which UI style you prefer.
