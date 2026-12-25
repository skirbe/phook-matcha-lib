# pHook UI documentation

## Load it

`main.lua` is the library and the example menu in one file. `pHook.lua` is the library alone.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/skirbe/phook-matcha-lib/refs/heads/main/pHook.lua"))()
local pHook = _G.pHook   -- Matcha drops what loadstring returns, so the library keeps itself here
```

Running a script again closes the old menu first. Only one menu runs at a time, and each `pHook.create` needs a freshly loaded `pHook.lua`.

## Make it your own

Everything is in `pHook.lua`, laid out to be read and changed.

| To change | Do this |
|---|---|
| The name | `local NAME = 'pHook'` at the top of `pHook.lua`. It names the global (`_G.pHook`), the save folder and the messages. Then use the new name in `local Library = _G.pHook` in `menu.lua` |
| The name on the screen | `title` in `create` |
| Colors | `colors = {text = {220, 220, 220}}` in `create`. The names are in section 1 LOOK, table `K` |
| Themes | `themes = {{'Mint', {8, 12, 11}, {90, 220, 170}}}`: name, background, accent. One with a known name replaces it. Later: `pHook.addTheme(name, background, accent)` |
| Speed and corners | `motion = {open = 200, rPanel = 4}`. The names are in section 1 LOOK, table `T` |
| What keys are called | `keyNames = {F13 = 'LT'}` |
| Icons | `node tools/icon.js mine "M4 4L20 4L12 20Z"` makes the line to paste into `icons` in `pHook.lua`. It takes the path of a filled 24x24 SVG; outline (stroke) icons come out empty or filled in |
| One file | `python tools/build.py` joins `pHook.lua` and `menu.lua` into `main.lua` again |

## A complete small menu

```lua
local ui = pHook.create({title = 'pHook', user = 'Player', key = 'INS', store = 'mygame'})

local page = ui:addPage({name = 'Aim', icon = 'aim', group = 'General'})
local card = page:card({title = 'Aimbot'})

card:toggle({id = 'aimbot', text = 'Enable Aimbot', keys = {{key = 'MB4', mode = 'hold'}}})
local more = card:group(function() return ui.values.aimbot end)   -- only visible while aimbot is on
more:slider({id = 'fov', text = 'FOV', min = 0, max = 30, value = 8.5, decimals = 1})
more:dropdown({id = 'bones', text = 'Aim Bones', multi = true, options = {'Head', 'Neck', 'Chest'}, value = {'Head'}})

-- in your own loop:
if ui.items.aimbot:active() then   -- switched on, and its hold key is down
  local fov = ui.values.fov
  if ui.values.bones.Head then end   -- multi: a table of chosen names
end
```

## pHook.create

| Option | Default | Meaning |
|---|---|---|
| `title` | `'Menu'` | Name in the sidebar and watermark. Text or function. In the sidebar it has its own drawn letters: `A-Z a-z 0-9 - . _`; other signs use the normal font |
| `rainbow` | `0` | How many of the first letters of the title change color |
| `user`, `status` | `'Player'`, `''` | Account popup. Text or function |
| `avatar` | nothing | The account picture: the bytes of a PNG, or a function that returns them |
| `key` | `'INS'` | Opens and closes the menu. The player can change it |
| `theme` | `'Dark'` | Dark, Midnight, Ocean, Forest, Amethyst, Crimson, Sunset, Mono |
| `accent` | from the theme | `{r, g, b}`, 0 to 255 |
| `scale` | `1` | 0.5 to 1.5. Scales everything in the menu, text and all. The player types a percentage in Menu Settings → Scale (click the avatar). The grip at the bottom right corner resizes the menu itself: right widens it, down makes it taller. Menu Settings → Reset Size returns both to default. In a small game window the menu shrinks to fit |
| `themes`, `colors`, `motion`, `keyNames` | nothing | See Make it your own |
| `opacity` | `true` | `false` removes the opacity bar from the color picker |
| `folder` | `'pHook'` | The folder for the save file |
| `store` | nothing | Saves everything to `<folder>/<store>.json`. Without it nothing is saved |
| `cfg` | a new table | Your own table to hold the values |
| `block` | `true` | The game gets no input while the menu is open |
| `noteY` | `56` | Where notifications start, from the top |
| `font` | measured guesses | `{id, size, width, base}`, see Text below |

What was saved wins over what you pass, so your values are first-run defaults.

An error in one of your own functions never stops the menu. It is printed once and kept in `ui.err`.

## Pages and cards

- `ui:addPage({name, icon, group, id})`. Without an `id` it is made from the name: `My Page` becomes `my_page`. Pages with the same `group` sit under one heading. Icons: `aim players world self skins gear configs search crosshair sliders filter warning bomb bolt`. `ui.groupColors['Danger'] = {235, 86, 86}` colors a heading.
- `page:card({title, side = 'left' or 'right', open = true, fill = true})`. Without `side` it goes left. `fill` makes the card as tall as the page, with its own scrolling.
- `page:card({title, side = 'wide', fill = true})` stands below both columns and is as wide as both. Here `fill` means: down to the end of the page. A `curve`, `pad` or `graph` with `fill = true` in it takes the height that is left, and grows when a card above is folded. A page with a wide card scrolls as one.
- `page:card({tabs = {'One', 'Two'}})` puts tabs in the header. Add rows to `card.tab[1]`, `card.tab[2]`.
- The arrow in a header folds the card. From code: `card:fold(true)` folds, `card:fold(false)` opens, `card:fold()` swaps.
- `card:setTitle(text)`, `ui:setPage(id)`, `ui:go(id)` jumps to a row, opens its card and tab, and flashes it. If a switch hides the row, it shows that switch.
- Drag a card by its dots to move it to the other column or change its order. While dragged, the card is drawn above everything else on the page (below popups), its header stays inside the menu, and its body is cut off at the menu edge. The sub-tab underline follows the card; switching tabs still slides it into place.

## Rows

Every row takes one table and returns an item. Shared options: `id`, `text` (text or function), `tip` (tooltip), `indent` (0, 1, 2; not for labels, buttons and tabs), `badge` (a small tag like `NEW`), `locked` (`true`, or a text that says why, or a function that returns one: the row is grey and cannot be used).

**Always give an `id`.** It is the key in `ui.values` and in the save file. Without one it is made from the text, so renaming the row would lose the saved value.

| Row | Its own options | Value |
|---|---|---|
| `toggle` | `value`, `keys`, `colors` | boolean |
| `slider` | `value`, `min` (0), `max` (100), `step`, `decimals` (0; only what is shown, `step` rounds the value), `unit` (added as it is: `' m'`), `format(v)` | number |
| `dropdown` | `options`, `value` (the first option; none with `multi`), `multi`, `search`, `width` (75; 60 to 150) | the option, or with `multi` a table `{Head = true}` |
| `textbox` | `value`, `placeholder`, `max` (80), `numeric`, `wide`, `enter(text)` (typing ended, by Enter or a click elsewhere) | text, also with `numeric` |
| `label` | `text`, `color`, `edit`, `max` | with `edit` the player can change the text |
| `button` | `text`, `click(item)`, `confirm` (a question to ask first), `yes`, `danger` | none |
| `keys` | `keys`, `click(item, name)`, `single` (exactly one key, which you must give in `keys`; Escape puts the first one back), `rekey(name, item)` (a `single` key was changed) | none: keys without a switch. `click` runs for `toggle` keys; for `hold` keys ask `item:active()` |
| `colors` | `colors` | none: colors without a switch |
| `range` | `value` (`{low, high}`), `min` (0), `max` (100), `step`, `decimals`, `unit`, `format(v)` | `{low, high}`: two knobs on one bar |
| `pad` | `value` (`{x, y}`), `min` (0), `max` (1), `step`, `decimals` (2), `h` (110), `fill` (in a wide card) | `{x, y}`: a field with one knob |
| `curve` | `value` (`{x, y}`), `names` (`{'Pull', 'Distance'}`), `presets` (`{{'Soft', .5, .25}, ...}`), `live()`, `h` (132), `fill` (in a wide card) | `{x, y}`: where the ball is, 0 to 1 |
| `progress` | `read()` gives 0 to 1, `format(v)`, `color` | none |
| `graph` | `read()` gives a number, `every` (0.1 seconds), `min`, `max`, `unit`, `decimals`, `color`, `h` (64), `fill` (in a wide card) | none |
| `section('NAME')` | | a small heading |
| `space(6)` | | an empty gap |
| `custom` | `h`, `draw(x, y, w, h, item)` | draw it yourself with `ui.draw`. `x` and `w` are the whole card; other rows use `x + 15` and `w - 30` |

Any row with a value also takes:

- `change = function(value, item)`: called after every change, for text boxes on every letter. Colors call `recolor = function(i, color)` instead.
- `read = function() return x end` and `write = function(v) x = v end`: keep the value in your own variable. Such a value is not saved and not in `ui.values`; use `item:get()`. Not for labels.

Details worth knowing:

- Ctrl+Z takes back the last change made in the menu, Ctrl+Y brings it back, Ctrl+F opens the search. If a row changes more than its own value, give it `snap = function() local old = other return function() other = old end end`, so undo can put that back too.
- Dropdowns with more than 6 options get a search box. `search = true` or `false` decides it yourself.
- Click a slider's number to type a value. It is limited to `min` and `max` and jumps to the nearest `step`.
- Matcha cannot read the mouse wheel. Scroll with the bar, by holding the wheel button and moving the mouse, or by holding Page Up, Page Down or an arrow key.
- The color picker shows the color as a hex code. Click it to type one: 3, 6 or 8 digits, where 8 also set the opacity.

### Aim curve

```lua
local row = card:curve({id = 'aim_curve', text = 'Curve', live = function() return distance end})
local pull = pHook.curve(row:get(), 0.4)   -- how high the line is at 0.4; both are 0 to 1
```

The player drags the ball and the line bends with it. It always goes from corner to corner and never turns back. `live` is optional: it returns where the value is right now, 0 to 1, and a small ring runs along the line. Return nothing and the ring is gone.

### Rows behind a gear

```lua
local chams = card:toggle({id = 'chams', text = 'Chams', colors = {{name = 'Seen', color = {61, 117, 74}}}})
chams:settings():slider({id = 'chams_opacity', text = 'Opacity', min = 5, max = 100, value = 45, unit = ' %'})
```

Only rows with something behind it get a gear. Keys and colors do not need one: they are on the row itself, and a right-click shows them all.

### Rows inside rows

```lua
local g = card:group(function() return ui.values.aimbot end)   -- slides open and shut
g:toggle({id = 'stick', text = 'Stick to Target'})

local t = card:tabs({id = 'sub', names = {'Look', 'Sound'}})   -- sub tabs; ui.values.sub is the number of the open one
t[1]:toggle({id = 'glow', text = 'Glow'})
t[2]:toggle({id = 'hit', text = 'Hit Sound'})
```

### Item methods

| Method | Does |
|---|---|
| `item:get()`, `item:set(v, quiet)` | read or change; `quiet` skips `change` |
| `item:active()` | toggles: on, and a hold key is down if it has any. `keys` rows: any key is down |
| `item:pick(name)` | dropdown: choose, or with `multi` swap one option |
| `item:setText(t)`, `item:setTip(t)`, `item:setOptions(list)` | change it later |
| `item:show(true / false)` | show or hide the row |
| `item:addKey('F', 'toggle' or 'hold')` | one more key |
| `item:addColor('Name', {r, g, b, a})` | one more color; `a` is 0 to 1 |
| `item:settings()` | rows of its own behind a gear |
| `item:lock(why)`, `item:lock(false)` | grey and out of use, and back |
| `item:setBadge('NEW')` | the small tag, `nil` takes it off |
| `item:getColor(i)` | returns a `Color3` and the opacity |

`ui.items.<id>` finds an item again later.

## Keys and colors

```lua
card:toggle({id = 'visuals', text = 'Visuals',
  keys = {{key = 'F', mode = 'toggle'}, {key = 'MB4', mode = 'hold'}},
  colors = {{name = 'Seen', color = {96, 196, 116}}, {name = 'Hidden', color = {232, 78, 84}}}})
```

- `toggle` (called Switch in the menu) flips the switch and shows a short message; `ui.keyNotes = false` turns those off. `hold` makes the row active only while the key is down. With both kinds, the switch must be on and the hold key down. Use `item:active()` to respect it; `item:get()` is the switch alone.
- The player clicks a dot for the color picker, a key to change it, and right-clicks the row for all of them. There they can add and remove keys.
- A row cannot use the menu key, or the same key twice. Escape while choosing removes the key. In code, never give a row the menu key: it would only open the menu.
- Key names: `A` to `Z`, `0` to `9`, `F1` to `F24`, `INS DEL HOME END PGUP PGDN SPACE TAB CAPS ENTER BACK UP DOWN LEFT RIGHT LSHIFT RSHIFT LCTRL RCTRL LALT RALT NUM0` to `NUM9`, `RMB MMB MB4 MB5`, the signs of a US keyboard, and `NUM* NUM+ NUM- NUM. NUM/`.

## Widgets

Small panels that stay when the menu is closed. The player drags them while it is open.

```lua
ui:keyList({x = 20, y = 20})   -- every key that is set, lit while active

ui:pinList({x = 20, y = 400})  -- right-click a row, Show on screen, and its value stays here

local w = ui:addWidget({id = 'info', title = 'Info', x = 20, y = 200, rows = function()
  return {
    {left = 'Target', right = 'Nobody'},
    {left = 'Health', right = '75', bar = 0.75},
    {left = 'Frame time', graph = function() return ui:stats().ms end},
    {text = 'Plain text'},
  }
end})
w:show(false)
```

- `rows` is a table or a function that is asked every frame. A row may have `color`, and `on = false` greys out a left/right row. A row may also be just a text.
- `graph` draws the last values of the function, with `min`, `max` and `every` if you like.
- A dragged widget snaps to edges, the middle and other widgets. `ui.snapOn = false` turns that off.
- Negative `x` or `y` counts from the right or bottom edge. `w = 200` fixes the width. `on = false` starts it hidden; what was saved wins. `when` is a function: the widget is only there while it returns true.
- Methods: `show(on)`, `setTitle`, `setRows`, `move(x, y)`, `remove`. Give an `id` to save its place.
- The watermark is `ui.mark`: `ui.mark:show(false)`, and `ui.mark.parts` is its list of texts, or functions that return one.

## Notifications

```lua
ui:notify({title = 'Saved', text = 'Config 1', kind = 'ok', time = 3000, tag = 'save'})
```

`kind`: `info ok warn bad off`, default `info`. `time` is in ms, default 5000. At most 5 show at once. Just a text works too. A second one with the same `tag` replaces the first. Hovering pauses it, a click closes it. It returns an object with `close()` and `set({...})`.

## ESP preview

`ui:preview(card, {id = 'esp', on = {'box', 'name', 'health'}})` fills a card with a player box. Parts can be dragged to any side, right-click opens their colors. The preview is centered when its card is wider than 279 px (a stretched menu).

A part's colors can be paired with a toggle. When the preview id is `<name>` and the toggle id is `<name>_toggle_<part>`, changing a color on either one changes it on the other. For example, `esp_box` pairs with `esp_toggle_box`. The pairing is applied when a color is picked, when Back to default is pressed, and by undo.

```lua
local esp = ui.values.esp
local box = esp.on.box      -- true while Box is on: box skeleton name weapon distance health ammo flags
local left = esp.side.left  -- the parts on that side in order, also those that are off, so check esp.on too. Flags are f0 to f5
local color, opacity = ui.items.esp_box:getColor()
```

## Other calls

| Call | Does |
|---|---|
| `ui:ask({title, text, yes, no, danger, ok = function, cancel = function})` | a question in the middle of the menu. One of the two functions always runs |
| `ui:undo()`, `ui:redo()`, `ui:clearUndo()` | what Ctrl+Z and Ctrl+Y do. Call `clearUndo` after your own code loaded a config; `ui:import` does it by itself |
| `ui:setOpen(on)`, `ui.onOpen = function(on) end` | open or close, and hear about it |
| `ui:setTheme(name)`, `ui:setAccent({r, g, b})` | change the look. A theme brings its own accent, so set yours after it |
| `pHook.themes`, `pHook.colors`, `pHook.motion`, `pHook.icons`, `pHook.keys` | the tables behind the look, and all key names |
| `ui:value(id, first)`, `ui:write()` | keeps a value of your own in `ui.values[id]` and returns it. Call `ui:write()` after changing it |
| `ui:export()`, `ui:import(t)` | everything as a table, and back. `import` calls `change` where a value is set. For config files use `HttpService:JSONEncode` and `JSONDecode` with `writefile` and `readfile` |
| `ui:stop()` | removes everything and gives the game its input back |
| `ui:stats()` | `made` drawings and `writes` since the start, average `ms` per frame |
| `ui.err` | the last error inside the menu, or nil |

`ui.draw` for `custom` rows, called with a dot: `ui.draw.fill(...)`. A color is `{r, g, b}`, 0 to 255. The `y` of a text is the bottom of its capitals.

`fill(x, y, w, h, radius, color, alpha)`, `text(t, x, y, size, color, alpha)`, `textR` (`x` is the right edge), `textC` (`x` is the middle), `line(x0, y0, x1, y1, color, alpha, thickness)`, `disc(x, y, r, color, alpha)`, `quad(x0, y0, x1, y1, x2, y2, x3, y3, color, alpha)` (Lua only, corners clockwise from the top left), `width(t, size)`, `hot(x, y, w, h)`, `press(hot)`, `drag(id, hot)`, `tween(id, target, ms)`, `accent()`, `panel(x, y, w, h, radius, inside, border, alpha)`, `ring(x, y, r, color, alpha, thickness)`, `icon(name, x, y, size, color, alpha)`, `say(hot, tip)`, `mix(a, b, t)`, `pushClip(x, y, w, h)`, `popClip()`, `pushA(alpha)`, `popA()`, and `colors`: `bg item line track text mid dim low white ok warn bad`.

`drag(id, hot)` lets people move something you drew. It returns `'start'`, `'move'` or `'drop'` and the cursor position in the units you draw in, or nothing while the part is not held (Lua: `local state, x, y = ui.draw.drag('part', hot)`, web: `[state, x, y]` or `null`). A drag that is broken off, by switching windows for example, ends without `'drop'`.

A `custom` row must make the same drawing calls in the same order every frame. To hide something, draw it with alpha 0. Otherwise shapes swap places.

## Text

Matcha cannot measure text, so widths come from a table in `FONT` at the top of the script. If text sits too high, too low, or runs into things, change it in one place:

```lua
pHook.create({font = {base = .93, width = .82, size = 1.1, id = 2}})
```

`base` moves text up and down, `width` is how wide letters are taken to be, `size` scales them, `id` is the Matcha font.
