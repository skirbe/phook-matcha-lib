-- pHook UI example menu v1.2.1 - by puredevboss - github.com/puredevboss/pHook-UI
-- Matcha External Use Only. MIT License, see LICENSE.

--[[ THE MENU: pages, cards and rows. Everything here only uses the public functions of the library,
     so this file is also the example to copy from. Load pHook.lua first; it puts itself into _G.pHook. ]]
local Library = _G.pHook
local ui = Library.create({title = 'pHook', rainbow = 1, user = 'Player', status = 'In game', key = 'INS',
    theme = 'Dark', store = 'menu'})

-- "show this group while that switch is on"
local function on(id)
    return function() return ui.values[id] end
end
local aim = ui:addPage({id = 'aim', name = 'Aim', icon = 'aim', group = 'General'})
local players = ui:addPage({id = 'players', name = 'Players', icon = 'players', group = 'General'})
local world = ui:addPage({id = 'world', name = 'World', icon = 'world', group = 'General'})
ui:addPage({id = 'self', name = 'Self', icon = 'self', group = 'General'})
ui:addPage({id = 'skins', name = 'Skins', icon = 'skins', group = 'General'})
local settings = ui:addPage({id = 'settings', name = 'Settings', icon = 'gear', group = 'Menu'})
ui:addPage({id = 'configs', name = 'Configs', icon = 'configs', group = 'Menu'})

------- Aim -------
do
    local c = aim:card({title = 'Aimbot'})
    c:toggle({id = 'aimbot', text = 'Enable Aimbot', tip = 'Bind a key to aim.'})
    local g = c:group(on('aimbot'))
    g:dropdown({id = 'bones', text = 'Aim Bones', multi = true, options = {'Head', 'Neck', 'Chest', 'Pelvis'},
        value = {'Head', 'Neck', 'Chest', 'Pelvis'}, tip = 'Where to aim.'})
    g:slider({id = 'fov', text = 'FOV', min = 0, max = 30, value = 8.5, decimals = 1, indent = 1,
        tip = 'Aim circle in degrees.'})
    g:slider({id = 'smooth', text = 'Smooth', min = 0, max = 20, value = 8.9, decimals = 1, indent = 1,
        tip = 'Higher is slower.'})
    g:toggle({id = 'stick', text = 'Stick to Target', value = true, indent = 1, tip = 'Keeps the target.'})
    local t = aim:card({title = 'Targets', side = 'right'})
    t:dropdown({id = 'targets', text = 'Aim Targets', multi = true,
        options = {'Enemy', 'Team', 'AI', 'Corpses', 'Dummies'}, value = {'Enemy', 'AI'}})
    t:toggle({id = 'visible', text = 'Visible Only', value = true})
    t:slider({id = 'aim_distance', text = 'Aim Distance', min = 0, max = 1000, value = 300, step = 1, unit = ' m'})
    t:toggle({id = 'draw_fov', text = 'Draw FOV', value = true, colors = {{name = 'Circle', color = {99, 99, 99}}}})
    t:toggle({id = 'target_line', text = 'Target Line', colors = {{name = 'Line', color = {202, 64, 67}}}})

    -- a line you bend. curve(value, x) gives its height; live shows where the value is right now
    local k = aim:card({title = 'Aim Curve', side = 'right'})
    k:curve({id = 'aim_curve', text = 'Curve', live = function()
        return ui.values.aimbot and .5 + .5 * math.sin(os.clock() * 1.3) or nil
    end, tip = 'Left: close to the target. Right: far away. Up: pulls harder. Drag the ball.'})
end

------- Players -------
do
    local who = {'Enemy', 'Team', 'AI', 'Corpses', 'Dummies'}
    local c = players:card({title = 'Visuals', fill = true})
    c:space(5)
    c:section('GENERAL')
    c:toggle({id = 'visuals', text = 'Enable Visuals', tip = 'See players through the map.'})
    local g = c:group(on('visuals'))
    local enabled, range = ui:value('visuals_for', {true, false, true, false, true}),
        ui:value('visuals_range', {500, 500, 500, 500, 500})

    -- tabs without rows of their own: the rows below follow the tab
    g:tabs({id = 'visuals_tab', names = who, tip = 'Whose visuals to edit.'})
    local function tab() return ui.values.visuals_tab end
    g:toggle({id = 'visuals_on', text = function()
        return 'Enable ' .. who[tab()]
    end, tip = 'Visuals for this target.', read = function()
        return enabled[tab()]
    end, write = function(v)
        enabled[tab()] = v
    end})
    local m = g:group(function() return enabled[tab()] end)
    m:group(function()
        return tab() == 3 or tab() == 4
    end):toggle({id = 'include_ai', text = 'Include AI', value = true})
    m:slider({id = 'max_distance', text = 'Max Distance', min = 0, max = 500, step = 1, unit = ' m', read = function()
        return range[tab()]
    end, write = function(v)
        range[tab()] = v
    end})
    c:section('EXTRAS')
    c:toggle({id = 'chams', text = 'Chams', colors = {{name = 'Seen', color = {61, 117, 74}},
        {name = 'Behind cover', color = {118, 38, 44}}},
        tip = 'Colored body, also behind walls. Dots: seen / behind cover.'})

    -- settings() puts rows behind a gear, for things that need more than a switch
    local cs = ui.items.chams:settings()
    cs:slider({id = 'chams_opacity', text = 'Opacity', min = 5, max = 100, value = 45, step = 1, unit = ' %'})
    cs:dropdown({id = 'chams_style', text = 'Style', options = {'Flat', 'Glow', 'Outline'}})
    cs:toggle({id = 'chams_walls', text = 'Behind walls too', value = true})
    c:toggle({id = 'snaplines', text = 'Snaplines', colors = {{name = 'Line', color = {146, 146, 146}}},
        tip = 'Line to every player.'})
    ui.items.snaplines:settings():tabs({id = 'snap_from', text = 'Snapline From',
        names = {'Bottom', 'Center', 'Top'}})
    c:toggle({id = 'look', text = 'Look Direction', colors = {{name = 'Line', color = {219, 178, 77}}}})
    ui.items.look:settings():slider({id = 'look_length', text = 'Length', min = .5, max = 15, value = 3, decimals = 1,
        unit = ' m'})
    c:toggle({id = 'arrows', text = 'Offscreen Arrows', colors = {{name = 'Arrow', color = {231, 70, 77}}},
        tip = 'Arrows for unseen players.'})
    local a = ui.items.arrows:settings()
    a:slider({id = 'arrow_radius', text = 'Arrow Radius', min = 60, max = 500, value = 160, step = 1, unit = ' px'})
    a:slider({id = 'arrow_size', text = 'Arrow Size', min = 6, max = 30, value = 14, step = 1, unit = ' px'})
    a:toggle({id = 'arrow_distance', text = 'Arrow Distance', value = true})
    ui:preview(players:card({title = 'ESP Preview', side = 'right'}), {id = 'esp'})
end

------- World: the newer rows -------
do
    local c = world:card({title = 'Ranges and Fields'})
    c:range({id = 'react', text = 'Reaction', min = 0, max = 500, value = {90, 180}, step = 5, unit = ' ms',
        tip = 'Two knobs: from and to.'})
    c:range({id = 'height', text = 'Height', min = 0, max = 100, value = {20, 65}, step = 1, unit = ' m'})
    c:pad({id = 'offset', text = 'Offset', min = -10, max = 10, value = {2, 3}, step = .5, decimals = 1,
        tip = 'Two numbers at once.'})
    local l = world:card({title = 'Live', side = 'right'})
    l:graph({id = 'g_ms', text = 'Frame Time', read = function()
        return ui:stats().ms
    end, decimals = 2, unit = ' ms', min = 0})
    l:graph({id = 'g_wave', text = 'Any Number', read = function()
        return 50 + 30 * math.sin(os.clock() * 2) + 12 * math.sin(os.clock() * 5.3)
    end, min = 0, max = 100, color = {64, 192, 222}})
    l:progress({id = 'p_load', text = 'Progress', read = function() return os.clock() * .12 % 1 end})
    local s = world:card({title = 'States', side = 'right'})
    s:toggle({id = 'st_new', text = 'With a Badge', value = true, badge = 'NEW'})
    s:toggle({id = 'st_locked', text = 'Locked Row', locked = function()
        return not ui.values.st_new and 'Switch on the row above first.'
    end})
    s:button({id = 'st_reset', text = 'Ask Before Doing It',
        confirm = 'This puts the ranges and the field back to where they started.', yes = 'Reset', danger = true,
        click = function()
        for _, i in ipairs({'react', 'height', 'offset'}) do
            local r = ui.items[i]
            r:set(r.first)
        end
    end})
end

------- Settings: one of everything -------
local list = ui:keyList({x = 20, y = 20})

-- right-click a row: Show on screen
ui:pinList({x = 20, y = 360})
local session = ui:addWidget({id = 'session', title = 'Session', on = false, x = 20, y = 120, rows = function()
    local t, n = math.floor(os.clock()), 0
    for _, r in ipairs(ui.order) do
        if r.k == 'toggle' and r:get() then n = n + 1 end
    end
    return {{left = 'Time', right = math.floor(t / 60) .. ':' .. string.format('%02d', t % 60),
        color = ui.draw.colors.text}, {left = 'Rows switched on', right = tostring(n)},
        {left = 'Volume', right = math.floor(ui.values.volume + .5) .. ' %', bar = ui.values.volume / 100},
        {left = 'Menu', right = string.format('%.2f ms', ui:stats().ms), graph = function()
        return ui:stats().ms
    end}}
end})
do
    local c = settings:card({title = 'Controls', fill = true})
    c:space(5)
    c:section('KEYS AND COLORS')
    c:toggle({id = 'two_keys', text = 'Two Keys', keys = {{key = 'F', mode = 'toggle'}, {key = 'MB4', mode = 'hold'}},
        tip = 'F switches it. MB4 makes it work only while held.'})
    c:toggle({id = 'three_colors', text = 'Three Colors', value = true,
        colors = {{name = 'Seen', color = {96, 196, 116}}, {name = 'Hidden', color = {232, 78, 84}},
        {name = 'Outline', color = {232, 184, 82}}},
        tip = 'Click a dot to change it. Right-click the row for all of them.'})
    c:toggle({id = 'both', text = 'Keys + Colors', keys = {'G'},
        colors = {{name = 'Fill', color = {64, 192, 222}}, {name = 'Glow', color = {172, 122, 255}}}})
    c:section('LISTS')
    c:dropdown({id = 'weapon', text = 'Weapon', tip = 'One choice. Type to search.',
        options = {'AK-74M', 'AKM', 'AS VAL', 'ASh-12', 'DVL-10', 'FN SCAR-H', 'HK 416', 'HK G36', 'M1A', 'M4A1',
        'MCX', 'MDR', 'Mosin', 'MP5', 'MP7', 'MP-153', 'P90', 'PP-19', 'RPK-16', 'RSASS', 'Saiga-12', 'SKS', 'SR-25',
        'SVD', 'UMP 45', 'Vector', 'VSS'}})
    c:dropdown({id = 'parts', text = 'Body Parts', multi = true, tip = 'As many as you like.',
        options = {'Head', 'Neck', 'Chest', 'Stomach', 'Pelvis', 'Left Shoulder', 'Right Shoulder', 'Left Arm',
        'Right Arm', 'Left Hand', 'Right Hand', 'Left Leg', 'Right Leg', 'Left Foot', 'Right Foot'},
        value = {'Head', 'Chest'}})
    c:dropdown({id = 'quality', text = 'Quality', options = {'Low', 'Medium', 'High'}, value = 'High'})
    c:section('NUMBERS AND TEXT')
    c:slider({id = 'volume', text = 'Volume', min = 0, max = 100, value = 60, step = 1, unit = ' %',
        tip = 'Drag it, or click the number and type.'})
    c:slider({id = 'speed', text = 'Speed', min = 0, max = 5, value = 1.25, decimals = 2, unit = 'x'})
    c:textbox({id = 'nick', text = 'Nickname', placeholder = 'Type here', max = 24})
    c:label({id = 'hello', text = function()
        return ui.values.nick ~= '' and 'Hello, ' .. ui.values.nick .. '.' or 'This text follows the box above.'
    end, color = function()
        return ui.values.nick ~= '' and ui.draw.accent() or ui.draw.colors.low
    end})
    c:label({id = 'note', edit = true, text = 'Click this text to change it'})
    local words, w, b = {'Change the Text', 'It changed', 'And again', 'Fades every time'}, 1, nil
    b = c:button({id = 'words', text = words[1], click = function()
        w = w % #words + 1
        b:setText(words[w])
    end})
    c:space(6)
    local o = settings:card({tabs = {'Widgets', 'Notifications'}, side = 'right'})
    local wi, no = o.tab[1], o.tab[2]
    wi:toggle({id = 'w_keys', text = 'Keybind List', value = true, read = function()
        return list.on
    end, write = function(v)
        list:show(v)
    end, tip = 'Drag it anywhere. It stays when the menu is closed.'})
    wi:toggle({id = 'w_mark', text = 'Watermark', value = true, read = function()
        return ui.mark.on
    end, write = function(v)
        ui.mark:show(v)
    end})
    wi:toggle({id = 'w_session', text = 'Session Info', read = function()
        return session.on
    end, write = function(v)
        session:show(v)
    end})
    wi:section('MAKE YOUR OWN')
    wi:textbox({id = 'w_title', text = 'Title', value = 'My Widget', max = 24})
    wi:textbox({id = 'w_text', text = 'Text', value = 'Anything you like', max = 60})

    -- widgets the user makes are kept in a value of our own, so they are back after a reload
    local made, mine = ui:value('my_widgets', {}), {}

    local function make(m, i)
        local w = ui:addWidget({id = m.id, title = m.title, rows = {m.text}, x = 20 + (i - 1) % 4 * 24,
            y = 240 + (i - 1) % 6 * 30})
        table.insert(mine, w)
        return w
    end
    for i, m in ipairs(made) do make(m, i) end
    wi:button({text = 'Create Widget', click = function()
        local m = {id = 'my_' .. math.floor(tick()) .. '_' .. #made, title = ui.values.w_title,
            text = ui.values.w_text}
        table.insert(made, m)
        make(m, #made):show()
        ui:notify({title = 'Widget created', text = 'Drag it to where you want it.', kind = 'ok'})
    end})
    wi:group(function()
        return #mine > 0
    end):button({text = 'Remove Mine', click = function()
        while #made > 0 do table.remove(made) end
        for _, m in ipairs(mine) do m:remove() end
        mine = {}
    end})
    wi:space(6)
    no:textbox({id = 'n_title', text = 'Title', value = 'Hello', max = 30})
    no:textbox({id = 'n_text', text = 'Text', value = 'This one closes by itself.', max = 120})
    no:space(2)
    no:tabs({id = 'n_kind', names = {'Info', 'Done', 'Careful', 'Error'}})
    no:slider({id = 'n_time', text = 'Time', min = 1, max = 15, value = 5, step = .5, decimals = 1, unit = ' s'})
    no:button({text = 'Show Notification', click = function()
        ui:notify({title = ui.values.n_title, text = ui.values.n_text,
            kind = ({'info', 'ok', 'warn', 'bad'})[ui.values.n_kind], time = ui.values.n_time * 1000})
    end})
    no:toggle({id = 'n_keys', text = 'Tell Me About Keys', value = true, read = function()
        return ui.keyNotes
    end, write = function(v)
        ui.keyNotes = v
    end, tip = 'A message when a key switches something.'})
    local s = settings:card({title = 'Tabs in a Card', side = 'right'})
    s:space(4)
    local t = s:tabs({id = 'sub', names = {'Look', 'Sound', 'Other'}})
    local one, two, three = t[1], t[2], t[3]
    one:toggle({id = 's_glow', text = 'Glow', value = true, colors = {{name = 'Glow', color = {214, 112, 145}}}})
    one:slider({id = 's_width', text = 'Width', min = 1, max = 10, value = 2, step = 1, unit = ' px'})
    two:toggle({id = 's_hit', text = 'Hit Sound', value = true})
    two:dropdown({id = 's_sound', text = 'Sound', options = {'Click', 'Bell', 'Pop', 'Wood', 'None'}})
    two:slider({id = 's_level', text = 'Level', min = 0, max = 100, value = 40, step = 1, unit = ' %'})
    three:label('Every tab has rows of its own, and the card changes its height to fit them.')
end
ui.onOpen = function(open)
    if not open then
        ui:notify({title = 'Menu hidden', text = 'Press ' .. ui.key .. ' to open it again.', tag = 'menu',
            time = 3000})
    end
end
