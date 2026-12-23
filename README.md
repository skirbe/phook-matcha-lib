# pHook UI (Matcha External Use Only)

![pHook UI](preview.png)

A menu library for your own scripts. Free to use, change, rename and share.

## Use

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/puredevboss/pHook-UI/main/main.lua"))()
```

This runs the example menu. INS opens and closes it. How to build your own: [DOCS.md](DOCS.md)

## Make it yours

- Name: change `NAME` at the top of `pHook.lua`, `local Library = _G.pHook` in `menu.lua` and `title`
- Colors, themes, speed, icons: options, see [DOCS.md](DOCS.md#make-it-your-own)
- `python tools/build.py` puts your version into one file again

| File | What |
|---|---|
| `pHook.lua` | the library |
| `menu.lua` | the example menu, a good start for your own |
| `main.lua` | both in one file |
| `tools/` | build script and icon maker |

## Features

- Aim curve you bend by dragging a ball
- Several keybinds and colors per toggle, extra rows behind a gear
- Color picker with hex codes
- Multiselect dropdowns with search and scrolling
- Sliders you can type into
- Ranges with two knobs, 2D fields, live graphs, progress bars
- Text boxes and changeable text
- Tabs and sub tabs
- Folding cards
- Undo and redo
- Questions before risky buttons, locked rows, badges
- Widgets that snap: keybind list, watermark, pinned rows, your own
- Notifications
- Menu search
- ESP preview
- 8 themes, own accent, resizable
- Saves everything

## License

[MIT](LICENSE)
