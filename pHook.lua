-- pHook UI v1.2.1 - by puredevboss - github.com/puredevboss/pHook-UI
-- Matcha External Use Only. MIT License, see LICENSE.

--[[ ===========================================================================
  pHook UI - a menu library for Matcha. Free to use, change, rename and share (MIT, see LICENSE).

  To rename it, change NAME below. That one word is used for the global (_G.pHook), for the folder
  the settings are saved in, and in front of printed messages. Then use the new name in 'local Library = _G.pHook' in menu.lua.

   1 LOOK      colours, corner sizes, animation times, themes
   2 HELPERS   maths and colour conversion
   3 DRAWING   a pool of Drawing objects that is only written to when something changed
   4 MOTION    the few ways things are allowed to move
   5 INPUT     mouse, keys, and who is under the cursor
   6 TYPING    one text editor shared by every field
   7 CONTROLS  toggle, slider, dropdown, text box, label, button, tabs, keys, colours
   8 CARDS     folding, header tabs, columns, pages
   9 POPUPS    row settings, list with search, colour picker, account
  10 OVERLAYS  watermark, widgets, notifications, tooltip
  11 PREVIEW   the ESP preview with parts you can drag
  12 WINDOW    sidebar, top bar, one frame
  13 PUBLIC    what your own code may call

  Plain Lua 5.1 style on purpose: no +=, no continue, no type notes.
============================================================================ ]]
local NAME = 'pHook'

-- If the Lua VM was restarted while the menu was open, the previous run was unloaded without
-- running its cleanup: setrobloxinput(false) is still in effect and nothing is left to undo it.
-- Give input back on every load; the menu blocks it again itself while it is open
pcall(setrobloxinput, true)

local Library = (function()

    ---- 1 LOOK --------------------------------------------------------------------
    -- Greys are 0-255. SURF are the surfaces: a theme moves all of them together.
    local SURF = {bg = 9, line = 23, soft = 18.6, pill = 11, band = 10, field = 11, track = 23, rowHot = 14,
        item = 15, chipOff = 14, chipHot = 16, chipOn = 23, dots = 80, grip = 53, sep = 61}
    local K = {text = {200, 200, 200}, lift = {190, 190, 190}, mid = {179, 179, 179}, dim = {154, 154, 154},
        mut = {113, 113, 113}, navIcon = {114, 114, 114}, val = {102, 102, 102}, icon = {100, 100, 100},
        low = {99, 99, 99}, head = {81, 81, 81}, hot = {216, 216, 216}, white = {255, 255, 255}, black = {0, 0, 0},
        knob = {200, 199, 202}, ok = {96, 196, 116}, warn = {232, 184, 82}, bad = {232, 78, 84}}

    -- name, background, accent
    local THEMES = {{'Dark', {9, 9, 9}, {214, 112, 145}}, {'Midnight', {10, 12, 20}, {112, 142, 255}},
        {'Ocean', {7, 13, 17}, {64, 192, 222}}, {'Forest', {8, 13, 9}, {112, 204, 124}},
        {'Amethyst', {13, 10, 19}, {172, 122, 255}}, {'Crimson', {15, 8, 9}, {236, 82, 82}},
        {'Sunset', {15, 11, 8}, {255, 152, 72}}, {'Mono', {9, 9, 9}, {225, 225, 225}}}

    -- times in ms; names ending in K are speeds: the rest of the way shrinks by e^(-K * seconds)
    local T = {toggle = 122, switchK = 14.5, gearK = 8.14, gearFade = 116, knobK = 17, hover = 140, text = 150,
        open = 300, close = 220, cardK = 15.5, swap = 240, pageOut = 115, pageIn = 300, pageStagger = 50,
        pillLead = 270, pillTrail = 370, popIn = 120, popOut = 106, popGrace = 123, pickIn = 125, pop = 150,
        tip = 100, tipDelay = 350, setOpen = 240, setClose = 165, ripple = 450, menu = 160, note = 5000, noteIn = 240,
        noteOut = 170, rPanel = 8, rBox = 6, rItem = 4, rChip = 4, rField = 5, rSmall = 4}

    -- Matcha cannot measure text, so widths come from this table (letters 32-126, thousandths of the size).
    -- size: how much larger than in the design; width: how wide the letters really are; base: where the baseline lies.
    local FONT = {id = 2, size = 1.1, width = .82, base = .93,
        adv = {248, 308, 395, 643, 649, 843, 662, 213, 393, 393, 543, 672, 295, 465, 290, 378, 666, 480, 621, 651,
        665, 632, 648, 587, 645, 648, 290, 295, 672, 672, 672, 544, 999, 723, 657, 743, 724, 607, 585, 754, 743, 274,
        560, 676, 566, 906, 740, 774, 643, 775, 650, 649, 659, 733, 723, 1006, 690, 704, 652, 393, 378, 393, 481, 468,
        497, 574, 630, 577, 630, 592, 377, 625, 612, 260, 260, 568, 260, 897, 609, 607, 624, 624, 396, 549, 379, 608,
        575, 837, 562, 575, 561, 393, 357, 393, 672}}

    ---- 2 HELPERS -----------------------------------------------------------------
    -- helpers that are shared by the sections
    local F = {}
    local floor, ceil, abs, max, min, exp, sqrt, sin, cos = math.floor, math.ceil, math.abs, math.max, math.min,
        math.exp, math.sqrt, math.sin, math.cos
    local insert, remove, concat = table.insert, table.remove, table.concat

    local function clamp(v, a, b)
        a = a or 0
        b = b or 1
        if v < a then return a end
        if v > b then return b end
        return v
    end
    local function round(v) return floor(v + .5) end
    local function mix(a, b, t) return a + (b - a) * t end

    local function mixc(a, b, t)
        return {a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t}
    end
    local E = {lin = function(t)
        return t
    end, outQuad = function(t)
        return 1 - (1 - t)^2
    end, outCubic = function(t)
        return 1 - (1 - t)^3
    end, outQuart = function(t)
        return 1 - (1 - t)^4
    end, outQuint = function(t)
        return 1 - (1 - t)^5
    end, inCubic = function(t)
        return t^3
    end, inOutCubic = function(t)
        if t < .5 then return 4 * t^3 end
        return 1 - (2 - 2 * t)^3 / 2
    end}

    function F.hsv2rgb(h, s, v)
        local function f(n)
            local k = (n + h * 6) % 6
            return 255 * (v - v * s * max(0, min(k, 4 - k, 1)))
        end
        return {f(5), f(3), f(1)}
    end

    function F.rgb2hsv(c)
        local r, g, b = c[1] / 255, c[2] / 255, c[3] / 255
        local m = max(r, g, b)
        local d, h = m - min(r, g, b), 0
        if d > 0 then
            if m == r then h = ((g - b) / d) % 6 elseif m == g then h = (b - r) / d + 2 else h = (r - g) / d + 4 end
        end
        return h / 6, m > 0 and d / m or 0, m
    end
    function F.hex(c) return string.format('#%02X%02X%02X', round(c[1]), round(c[2]), round(c[3])) end

    function F.unhex(t)
        t = tostring(t):gsub('[^%x]', '')
        if #t == 3 then t = t:gsub('.', '%0%0') end
        if #t ~= 6 and #t ~= 8 then return nil end
        local o8 = #t == 8 and round(tonumber(t:sub(7), 16) / 2.55) / 100 or nil
        return {tonumber(t:sub(1, 2), 16), tonumber(t:sub(3, 4), 16), tonumber(t:sub(5, 6), 16), o8}
    end

    -- runs a function of yours. An error is printed once, kept in ui.err, and never stops the menu
    function F.try(f, ...)
        local ok, v = pcall(f, ...)
        if ok then return v end
        F.oops = tostring(v)
    end

    -- a text may be a function; asked now and then (10 Hz) so pcall-wrapped getters do not run every frame
    local strCache = setmetatable({}, {__mode = 'k'})
    local function str(v)
        if type(v) == 'function' then
            local t0 = os.clock()
            local c = strCache[v]
            if c and t0 - c.t < .1 then return c.v end
            local t = F.try(v)
            if t == nil then t = '' end
            strCache[v] = {t = t0, v = t}
            return t
        end
        return v
    end

    local function copy(v)
        if type(v) ~= 'table' then return v end
        local t = {}
        for k, x in pairs(v) do t[k] = copy(x) end
        return t
    end

    local function same(a, b)
        if type(a) ~= 'table' or type(b) ~= 'table' then return a == b end
        for k, x in pairs(a) do
            if not same(x, b[k]) then return false end
        end
        for k in pairs(b) do
            if a[k] == nil then return false end
        end
        return true
    end

    local function index(t, v)
        for i = 1, #t do
            if t[i] == v then return i end
        end
    end

    local function assign(t, ...)
        for _, o in ipairs({...}) do
            for k, v in pairs(o) do t[k] = v end
        end
        return t
    end

    local function num(v, d)
        local s = string.format('%.' .. (d or 0) .. 'f', v)
        if not s:find('[1-9]') then s = s:gsub('^%-', '') end
        return s
    end

    ---- 3 DRAWING -----------------------------------------------------------------
    -- Every frame asks for all shapes again. A scope (a row, a card, a popup) hands its shapes out in a fixed
    -- order, so the same line of code gets the same Drawing object every time and only changes are written.
    local V2 = Vector2.new

    -- number of the frame
    local tick = 0

    -- origin, scale and opacity of what is being drawn
    local gx, gy, sc, alpha = 0, 0, 1, 1
    local ASSET
    local clip = {-1e5, -1e5, 1e5, 1e5}
    local clips, alphas, offs, stack, scopes, free = {}, {}, {}, {}, {}, {}

    -- the open scope
    local cur = nil

    -- counters; base: lowest ZIndex in use
    local R = {made = 0, live = 0, writes = 0, base = 1000, log = nil, pics = {}}

    local function write(o, k, v)
        local c = o.c
        if c[k] ~= v then
            c[k] = v
            R.writes = R.writes + 1
            o.d[k] = v
        end
    end

    local function writeV(o, k, x, y)
        local c = o.c
        if c[k .. 'x'] ~= x or c[k .. 'y'] ~= y then
            c[k .. 'x'] = x
            c[k .. 'y'] = y
            R.writes = R.writes + 1
            o.d[k] = V2(x, y)
        end
    end

    local function writeC(o, c)
        local r, g, b = round(c[1]), round(c[2]), round(c[3])
        local q = r * 65536 + g * 256 + b
        if o.c.col ~= q then
            o.c.col = q
            R.writes = R.writes + 1
            o.d.Color = Color3.fromRGB(r, g, b)
        end
    end

    local function take(kind)
        local f = free[kind]
        if f and #f > 0 then return remove(f) end
        local o = {kind = kind, c = {}, d = Drawing.new(kind)}
        R.made = R.made + 1
        write(o, 'Visible', false)
        if kind == 'Text' then
            write(o, 'Font', FONT.id)
            pcall(function()
                o.d.Outline = false
                o.d.Center = false
            end)
        end
        if kind == 'Circle' then write(o, 'NumSides', 28) end
        return o
    end
    local function hide(o) write(o, 'Visible', false) end

    local function release(o)
        hide(o)
        local f = free[o.kind]
        if not f then
            f = {}
            free[o.kind] = f
        end
        insert(f, o)
    end

    -- z: where the scope lies; shapes inside of it stack in the order they are drawn
    local function begin(id, z)
        local s = scopes[id]
        if not s then
            s = {list = {}, n = 0}
            scopes[id] = s
        end
        if s.tick ~= tick then
            s.tick = tick
            s.n = 0
        end
        s.z = R.base + z
        insert(stack, cur or false)
        cur = s
    end
    local function finish() cur = remove(stack) or nil end

    -- a: opacity; an invisible shape keeps its place but is not touched
    local function slot(kind, a)
        local s = cur
        s.n = s.n + 1
        local o = s.list[s.n]
        if o and o.kind ~= kind then
            release(o)
            o = nil
        end
        if a <= .004 then
            if o then hide(o) else s.list[s.n] = false end
            return nil
        end
        if not o then
            o = take(kind)
            s.list[s.n] = o
        end
        write(o, 'ZIndex', s.z + s.n)
        write(o, 'Transparency', floor(min(a, 1) * 200 + .5) / 200)
        write(o, 'Visible', true)
        return o
    end

    -- after the frame: hide everything that was not asked for
    function F.sweep()
        for id, s in pairs(scopes) do
            if s.tick ~= tick then
                if s.tick then
                    for i = 1, #s.list do
                        if s.list[i] then release(s.list[i]) end
                    end
                    scopes[id] = nil
                end
            else
                for i = s.n + 1, #s.list do
                    if s.list[i] then hide(s.list[i]) end
                end
            end
        end
    end
    local function px(v) return floor(v + .5) end

    -- [shapes]
    -- a filled box in local units, cut at the clip
    local function fill(x, y, w, h, r, c, a)
        a = (a or 1) * alpha
        local X, Y, X1, Y1 = px(x * sc + gx), px(y * sc + gy), px((x + w) * sc + gx), px((y + h) * sc + gy)
        -- a line is equally thick everywhere
        local e = max(1, px(sc))
        if w == 1 then X1 = X + e elseif X1 <= X and w > 0 then X1 = X + 1 end
        if h == 1 then Y1 = Y + e elseif Y1 <= Y and h > 0 then Y1 = Y + 1 end
        local l, t, q, b = max(X, clip[1]), max(Y, clip[2]), min(X1, clip[3]), min(Y1, clip[4])
        if q <= l or b <= t or w <= 0 or h <= 0 then a = 0 end
        local o = slot('Square', a)
        if not o then return end
        local k = (l > X or t > Y or q < X1 or b < Y1) and 0 or min(px((r or 0) * sc), floor(min(q - l, b - t) / 2))
        if o.c.Filled == nil then write(o, 'Filled', true) end
        if o.c.k ~= k then
            o.c.k = k
            pcall(function() o.d.Corner = k end)
            pcall(function() o.d.Rounding = k end)
        end
        writeV(o, 'Position', l, t)
        writeV(o, 'Size', q - l, b - t)
        writeC(o, c)
    end

    -- box with a 1 px border: the border colour first, the inside on top. That stays right when it is cut
    local function panel(x, y, w, h, r, inside, edge, a)
        a = a or 1
        fill(x, y, w, h, r, edge, a)
        local e = max(1, px(sc)) / sc
        fill(x + e, y + e, w - 2 * e, h - 2 * e, max(0, r - 1), inside, a)
    end

    -- a square frame of four thin boxes, for places where the inside must stay visible
    local function frameBox(x, y, w, h, c, a)
        local e = max(1, px(sc)) / sc
        fill(x, y, w, e, 0, c, a)
        fill(x, y + h - e, w, e, 0, c, a)
        fill(x, y + e, e, h - 2 * e, 0, c, a)
        fill(x + w - e, y + e, e, h - 2 * e, 0, c, a)
    end

    -- how much of something between y and y+h can be seen; text and circles cannot be cut, so they fade at an edge
    local function seen(X, Y, w, h)
        if X + w <= clip[1] or X >= clip[3] then return 0 end
        local v = (min(Y + h, clip[4]) - max(Y, clip[2])) / h
        if v >= 1 then return 1 end
        return v < .5 and 0 or (v * 2 - 1)
    end

    local function circle(cx, cy, r, c, a, bw)
        local X, Y, q = cx * sc + gx, cy * sc + gy, r * sc
        a = (a or 1) * alpha * seen(X - q, Y - q, 2 * q, 2 * q)
        local o = slot('Circle', a)
        if not o then return end
        write(o, 'Filled', bw == nil)
        if bw then write(o, 'Thickness', max(1, bw * sc)) end
        writeV(o, 'Position', floor(X * 4 + .5) / 4, floor(Y * 4 + .5) / 4)
        write(o, 'Radius', floor(q * 4 + .5) / 4)
        writeC(o, c)
    end
    local function disc(cx, cy, r, c, a) circle(cx, cy, r, c, a) end
    local function ring(cx, cy, r, c, a, bw) circle(cx, cy, r - .5, c, a, bw or 1) end

    local function line(x0, y0, x1, y1, c, a, bw)
        local X0, Y0, X1, Y1 = x0 * sc + gx, y0 * sc + gy, x1 * sc + gx, y1 * sc + gy
        a = (a or 1) * alpha * seen(min(X0, X1), min(Y0, Y1), max(1, abs(X1 - X0)), max(1, abs(Y1 - Y0)))
        local o = slot('Line', a)
        if not o then return end
        writeV(o, 'From', X0, Y0)
        writeV(o, 'To', X1, Y1)
        write(o, 'Thickness', max(1, (bw or 1) * sc))
        writeC(o, c)
    end

    -- four corners, clockwise from the top left
    local function quad(x0, y0, x1, y1, x2, y2, x3, y3, c, a)
        local X0, Y0, X1, Y1, X2, Y2, X3, Y3 = x0 * sc + gx, y0 * sc + gy, x1 * sc + gx, y1 * sc + gy, x2 * sc + gx,
            y2 * sc + gy, x3 * sc + gx, y3 * sc + gy
        local l, t = min(X0, X1, X2, X3), min(Y0, Y1, Y2, Y3)
        a = (a or 1) * alpha * seen(l, t, max(1, max(X0, X1, X2, X3) - l), max(1, max(Y0, Y1, Y2, Y3) - t))
        local o = slot('Quad', a)
        if not o then return end
        if o.c.Filled == nil then
            write(o, 'Filled', true)
            write(o, 'Thickness', 0)
        end
        writeV(o, 'PointA', X0, Y0)
        writeV(o, 'PointB', X1, Y1)
        writeV(o, 'PointC', X2, Y2)
        writeV(o, 'PointD', X3, Y3)
        writeC(o, c)
    end

    -- there are no gradients in Matcha: thin slices. steps: how many
    local function gradH(x, y, w, h, c0, a0, c1, a1, steps)
        steps = steps or 12
        for i = 0, steps - 1 do
            local t, l, q = (i + .5) / steps, px(x * sc + gx + w * sc * i / steps),
                px(x * sc + gx + w * sc * (i + 1) / steps)
            fill((l - gx) / sc, y, (q - l) / sc, h, 0, mixc(c0, c1, t), mix(a0, a1, t))
        end
    end

    local function gradV(x, y, w, h, c0, a0, c1, a1, steps)
        steps = steps or 6
        for i = 0, steps - 1 do
            local t, l, q = (i + .5) / steps, px(y * sc + gy + h * sc * i / steps),
                px(y * sc + gy + h * sc * (i + 1) / steps)
            fill(x, (l - gy) / sc, w, (q - l) / sc, 0, mixc(c0, c1, t), mix(a0, a1, t))
        end
    end

    -- fades out to the right and keeps its round corners: stacked boxes of growing width
    function F.glowH(x, y, w, h, r, c, a)
        for i = 1, 8 do fill(x, y, w * i / 8, h, r, c, a / 8) end
    end

    local function shadow(x, y, w, h, r, soft, a)
        soft = (soft or 16) * .5
        a = a or .29
        for i = 4, 1, -1 do
            local d = soft * i / 4
            fill(x - d, y - d * .7, w + 2 * d, h + 2 * d, r + d, K.black, a * .32)
        end
    end

    local function pushClip(x, y, w, h)
        insert(clips, clip)
        clip = {max(clip[1], px(x * sc + gx)), max(clip[2], px(y * sc + gy)), min(clip[3], px((x + w) * sc + gx)),
            min(clip[4], px((y + h) * sc + gy))}
    end
    local function popClip() clip = remove(clips) end

    local function pushA(a)
        insert(alphas, alpha)
        alpha = alpha * a
    end
    local function popA() alpha = remove(alphas) end

    local function pushO(x, y)
        insert(offs, {gx, gy, sc})
        gx = gx + x * sc
        gy = gy + y * sc
    end

    local function popO()
        local o = remove(offs)
        gx, gy, sc = o[1], o[2], o[3]
    end

    -- leave the current origin and draw from a screen position
    local function pushScreen(X, Y, s)
        insert(offs, {gx, gy, sc})
        gx, gy, sc = X, Y, s
    end

    -- [text]
    local tw, text, textR, textC, fitText, wrap
    do
        -- text: s is the size in the design, y the baseline
        local function real(s) return max(8, px(s * FONT.size * sc)) end
        local widths, widthN = {}, 0
        tw = function(t, s, ls)
            t = tostring(t)
            local z = real(s)
            local k = z .. t
            local v = widths[k]
            if not v then
                v = 0
                for i = 1, #t do
                    local b = t:byte(i)
                    if b < 128 then v = v + (FONT.adv[b - 31] or 600) elseif b >= 192 then v = v + 600 end
                end
                v = v / 1000 * z * FONT.width
                widthN = widthN + 1
                if widthN > 3000 then
                    widths = {}
                    widthN = 0
                end
                widths[k] = v
            end
            return v / sc + (ls and ls * max(0, #t - 1) or 0)
        end
        text = function(t, x, y, s, c, a, ls)
            t = tostring(t)
            if ls then
                for i = 1, #t do
                    text(t:sub(i, i), x, y, s, c, a)
                    x = x + tw(t:sub(i, i), s) + ls
                end
                return x - ls
            end
            a = a or 1
            local z, w = real(s), tw(t, s)
            local X, Y = px(x * sc + gx), px(y * sc + gy - FONT.base * z)
            local q = a * alpha * seen(X, Y + z * .2, w * sc, z * .8)
            local full = x + w
            while q > 0 and t ~= '' and X + tw(t, s) * sc > clip[3] + 1 do t = t:sub(1, -2) end
            if t == '' then q = 0 end
            if R.log and q > .02 then insert(R.log, {t = t, x = X, y = Y + z * .6, w = w * sc}) end
            local o = slot('Text', q)
            if not o then return full end
            write(o, 'Text', t)
            write(o, 'Size', z)
            writeV(o, 'Position', X, Y)
            writeC(o, c)
            return full
        end
        textR = function(t, x, y, s, c, a) return text(t, x - tw(t, s), y, s, c, a) end
        textC = function(t, x, y, s, c, a) return text(t, x - tw(t, s) / 2, y, s, c, a) end
        fitText = function(t, s, w)
            t = tostring(t)
            if tw(t, s) <= w then return t end
            while #t > 0 and tw(t .. '...', s) > w do t = t:sub(1, -2) end
            return t .. '...'
        end
        -- a word longer than a line is cut
        wrap = function(t, w, s)
            local out = {}
            for part in (tostring(t) .. '\n'):gmatch('(.-)\n') do
                local l = ''
                for word in part:gmatch('[^ ]+') do
                    local q = l ~= '' and l .. ' ' .. word or word
                    if tw(q, s) <= w then
                        l = q
                    else
                        if l ~= '' then insert(out, l) end
                        l = ''
                        for ch in word:gmatch('.') do
                            if l ~= '' and tw(l .. ch, s) > w then
                                insert(out, l)
                                l = ''
                            end
                            l = l .. ch
                        end
                    end
                end
                insert(out, l)
            end
            return out
        end
    end

    -- [pictures]
    local picture, icon
    do
        -- pictures. Matcha cannot tint an image, so an icon is written as a small PNG in the colour that is needed
        ASSET = {icons = {crosshair = '000000000003ff300000000000000000000003ff300000000000000000000003ff300000000000000000000003ff300000000000000000000048bb840000000000000000006dffffffd6000000000000000afffebbefffa0000000000000affc400004cffa000000000006ffa00000000aff60000000000dfc0000000000cfd0000000004ff400000000004ff4000033338fe000000000000ef83333ffffbfb000000000000bfbffffffffbfb000000000000bfbffff33338fe000000000000ef8333300004ff400000000004ff4000000000dfc0000000000cfd00000000006ffa00000000aff600000000000affc400004cffa0000000000000afffebbefffa0000000000000006dffffffd600000000000000000048bb840000000000000000000003ff300000000000000000000003ff300000000000000000000003ff300000000000000000000003ff300000000000', sliders = '0000000000000000000000000000000000000000000000000000000000000000004bc81000000000000000000005ffffc000000009aaaaaaaaaa6dfffff6aaaa900effffffffff9ffffff8ffffe00788888888884cfffff588887000000000000004efffb00000000000000000000028a600000000000000013200000000000000000000006effa000000000000000011113fffff8111111111111100efff8fffffdafffffffffffe00efff8fffffdafffffffffffe0011113fffff8111111111111100000006effa0000000000000000000000132000000000000000000000000000000028a60000000000000000000003efffb00000007777777777775bfffff6777700efffffffffffadfffff8fffe009aaaaaaaaaaa6bfffff6aaa90000000000000004ffffd1000000000000000000004bc910000000000000000000000000000000000000000000000000000000000', warning = '000000000000000000000000000000000000001100000000000000000000000077000000000000000000000001ee100000000000000000000009ff90000000000000000000003ffff300000000000000000000bffffb00000000000000000004ffffff4000000000000000000dffffffd000000000000000006ffebbeff60000000000000001effc00cffe1000000000000008fffc00cfff800000000000002ffffc00cffff2000000000000affffc00cffffa000000000003fffffc00cfffff30000000000cfffffc00cfffffc0000000005ffffffd33dffffff500000000dffffffffffffffffd00000007fffffffebbefffffff7000001efffffffc00cfffffffe100009ffffffffc00cffffffff90002ffffffffffddffffffffff200bffffffffffffffffffffffb03cddddddddddddddddddddddc30000000000000000000000000000000000000000000000000000', bomb = '000000000000000000000000000000000000000000000000000000000000000000000000012000000000000000000000001bd20000000000000000000001bfe4000000000000000000001bfe4000000000001467630001bfe4000000000029ffffffe719fe400000000005efffffffffd4c400000000006ffffffffffffe300000000003ffffffffffffffd1000000000cfffffffffffffff8000000003ffffffffffffffffe000000008fffffffffffffffff40000000bfffffffffffffffff70000000cfffffffffffffffff80000000cfffffffffffffffff800000009fffffffffffffffff600000006fffffffffffffffff200000001efffffffffffffffb0000000007fffffffffffffff30000000000bfffffffffffff7000000000001bfffffffffff8000000000000007efffffffd5000000000000000016addca50000000000000000000000000000000000000', bolt = '00000000000000100000000000000000000000028000000000000000000000001d800000000000000000000000af700000000000000000000006ff60000000000000000000003fff5000000000000000000001dfff400000000000000000000bffff400000000000000000007fffff30000000000000000004ffffff2000000000000000002effffffbbbbbbb90000000000cffffffffffffff40000000009ffffffffffffff70000000005ffffffffffffffa00000000009999999affffffd1000000000000000003fffffe20000000000000000005fffff500000000000000000008ffff800000000000000000000afffb000000000000000000000cffd1000000000000000000000eff30000000000000000000002ff600000000000000000000004f9000000000000000000000006c000000000000000000000000720000000000000000000000001000000000000000', filter = '00000000000000000000000000000000000000000000000000000000000000000000000000000007bbbbbbbbbbbbbbbbbbbbbb7001cffffffffffffffffffffc10002dffffffffffffffffffd2000003effffffffffffffffe300000005ffffffffffffffff50000000007ffffffffffffff7000000000009ffffffffffff90000000000000bffffffffffb000000000000001dffffffffd10000000000000002effffffe2000000000000000003ffffff30000000000000000000bffffb00000000000000000000bffffb00000000000000000000bffffb00000000000000000000bffffb00000000000000000000bffffb00000000000000000000bffffb000000000000000000008ffffb0000000000000000000005dffb000000000000000000000018fb0000000000000000000000002700000000000000000000000000000000000000000000000000000000000000', aim = '00000000000270000000000000000000000002fb100000000000000000000003ffd30000000000000000000006fffe400000000000000000000affffe30000000000000000002ffffffd1000000000000000009fffffff800000000000000005ffffffffe0000000000000004efffffffff300000000000004effffffffff50000000000005ffffffffffff4000000000003fffffffffffff100000000000dffffffffffffa000000000005fffffffffffff200000000000affffffffffff7003800000000efffffffffffa006fd00000000fffffffffffc36cfff00000000ffffffffffffffffff00000000dffffffffffffffffd000000009ffffffffffffffffa000000004ffffffffffffffff4000000000bffffffffffffffc00000000002effffffffffffe2000000000003effffffffffe300000000000002bffffffffb2000000000000000039ceec93000000000', players = '000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000003689986300000000000000018dffffffffd81000000000006effffffffffffe6000000001bffffffffffffffffb1000001cfffffffebbefffffffc10000cfffffff700018fffffffb0009fffffff70000008fffffff904fffffffe00000001efffffff4cfffffffb00000000bfffffffccfffffffb00000000bfffffffc4fffffffe00000001efffffff409fffffff80000008fffffff9000cfffffff810018fffffffb00001cfffffffebbefffffffc1000001bffffffffffffffffa1000000006effffffffffffe60000000000018dffffffffd710000000000000003689986300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000', world = '000000000000000003b100000033333333333000003efc100000ffffffffffc00003efffc10000ffffffffffc0003efffffc1000ffffffffffc003efffffffc100ffffffffffc03efffffffffc10ffffffffffc3efffffffffffc1ffffffffffcefffffffffffffbffffffffffc5ffffffffffffe3ffffffffffc05ffffffffffe30ffffffffffc005ffffffffe300ffffffffffc0005ffffffe30008888888888600005ffffe3000000000000000000005ffe300000000000000000000005e3000000bccccccccc9006cccccccccc30ffffffffffc008ffffffffff30ffffffffffc008ffffffffff30ffffffffffc008ffffffffff30ffffffffffc008ffffffffff30ffffffffffc008ffffffffff30ffffffffffc008ffffffffff30ffffffffffc008ffffffffff30ffffffffffc008ffffffffff30ffffffffffc008ffffffffff30efffffffffb008ffffffffff30', self = '00000000006bddb60000000000000000002dffffffd20000000000000002effffffffe200000000000000affffffffffa00000000000002ffffffffffff20000000000005ffffffffffff50000000000007ffffffffffff70000000000006ffffffffffff60000000000002ffffffffffff20000000000000bffffffffffb000000000000002effffffffe20000000000000003dffffffd30000000000000000017cffc710000000000000000000000000000000000000000000000000000000000000000036666666666666666300000008ffffffffffffffffff8000002ffffffffffffffffffff200005ffffffffffffffffffff500005ffffffffffffffffffff500002ffffffffffffffffffff200000bffffffffffffffffffb0000002effffffffffffffffe200000002dffffffffffffffd200000000018effffffffffe81000000000000159bdeedb9510000000', skins = '0000000000000000005beeb400000000000000000009ffffff8000000000000000008ffffffff500000000000000007ffffffffc00000000000000701effffffff00000000000009f506ffffffff1000000000009ffd109ffffffd000000000009ffffa009fffff700000000009ffffff9006effb00000000009ffffffffa1018a10000000009ffffffffffd40000000000009fffffffffffff800000000009fffffffffffffb10000000009fffffffffffffb10000000009fffffffffffffb10000000007fffffffffffffb10000000002fffffffffffffb100000000009ffffffffffffb100000000000efffffffffffb1000000000004fffffffffffb10000000000009ffffffffffb10000000000000efffffffffb100000000000004fffffffffa1000000000000009fffffffa40000000000000000dffffb610000000000000000007eb61000000000000000000000', gear = '0000000003eeeeee30000000000000000006ffffff60000000000000000008ffffff8000000000000000000affffffa000000000002eb5019ffffffff9105be20000afffeeffffffffffeefffa0003ffffffffffffffffffffff300cffffffffffffffffffffffc06ffffffffffb88cffffffffff66ffffffffe400004effffffff504effffff40000004ffffffe40002dffffb00000000cffffd200000bffff8000000008ffffb000000bffff8000000008ffffa000002dffffb00000000cffffd20004effffff40000004ffffffe406ffffffffe400004effffffff66ffffffffffc88cffffffffff50cffffffffffffffffffffffc003ffffffffffffffffffffff3000afffeeffffffffffeefff900002eb5019ffffffff9105be100000000000affffffa0000000000000000008ffffff80000000000000000006ffffff50000000000000000003eeeeee2000000000', configs = '000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000001aeeeeeeeeeeeeeee700000000affffdcccccccccdff40000000fffff30000000006ffe2000000fffff3000004ee46fffc000000fffff3000005ff56ffff900000fffff3000005ff56ffffc00000fffff3000005ff56ffffc00000fffff3000005ff56ffffc00000fffff3000003aa36ffffc00000fffff9111111111bffffc00000ffffffffffffffffffffc00000ffffffffffffffffffffc00000ffffffffffffffffffffc00000ffffffffffffffffffffc00000ffffffffffffffffffffc00000ffffffffffffffffffffc00000ffffffffffffffffffffc00000ffffffffffffffffffffc00000ffffffffffffffffffffc00000ffffffffffffffffffffc00000bfffffffffffffffffff8000001bffffffffffffffffe9000000', search = '000000059ceeda610000000000000006dffffffffe81000000000001affffffefffffd30000000001cfffc620014afffe300000000afff6000000003dffd10000005fff400000000001dff9000000dff70000000000003fff200004ffd000000000000009ff800008ff7000000000000002ffc0000bff3000000000000000eff0000cff1000000000000000cff1000cff1000000000000000cff2000bff3000000000000000dff00008ff7000000000000002ffc00004ffc000000000000008ff800000dff60000000000002eff3000005ffe300000000001cffa0000000bffe5000000002cfff100000001cfffb5100039fffff9000000001bfffffddeffffefff90000000007efffffffff916fff900000000016adffeb720006fff900000000000000000000006fff900000000000000000000006fff900000000000000000000006ffe000000000000000000000006c6'}, white = 'iVBORw0KGgoAAAANSUhEUgAAALQAAAB4CAYAAABb59j9AAADj0lEQVR42u3S4coYAhhA4U9EiIhFJiJENCJCRIgIEaIJESEiZBEiRISIEE2ICBEiQkSICJGFiBAhIkTkeMtN+PGcSzg9C/3XP9Xf1V/Vn9Uf1e/Vb9Wv1S/Vz9VP1Y/VD9X31XfVt9U31dfVV9WX1RfV59Vn1afVJ9XH1UfViurD6oPq/eq96t3qnert6q3qzeqN6vXqterV6pXq5eql6sXqher56rnq2eqZ6unqqerJ6onq8eqx6tHqkerh6qHqweqB6v7qvure6p7q7uquanl1Z3VHdXt1W3VrdUt1c3VTdWN1Q3V9dV11bXVNdXV1VXVldUV1eXXZTL60umQ+XzyfL5rPF87nC+bzsvl8fnXefD53Pp8zn8+ez2fN5zPn8xnV6fP5tPl86nw+ZT6fXJ00n0+sTpjPx8/n4+bzsfN5aXXMfD66Omo+Hzmfj5jPh8/nw6pD5/Mh8/ng+XzQfD5wPh8wn/ev9pvP+87nfebz3vN5r/m853zeo9p9Pu82n3edz7vM553n807zecdqh/m8/XxeMp+3m8/bVtvM562rrebzlvN5i/m8+XzerNp0Pm9SbTyfF8/njebzhvN5g2rRfF5/Pq83n9edz+vM57Xn81rVmvN5jfm8+nxebT6vOp9Xmc8rVyvN54UFoIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYaaKCBBhpooIEGGmiggQYa6P8X6H8BLUs56/R/X1IAAAAASUVORK5CYII=', black = 'iVBORw0KGgoAAAANSUhEUgAAALQAAAB4CAYAAABb59j9AAABuklEQVR42u3DgWYQAAAA0ZNEkiSRJEkkSRLJJIkkSSJJkkiSJJJkJjKTJJIkiSRJIkmSSJIkkiSJJEkiSZIxk/qPc48HicyEVpSJrSiTWlEmt6JMaUWZ2ooyrRVleivKjFaUma0os1pRZreizGlFmduKMq8VZX4ryoJWlIWtKItaURa3oixpRVnairKsFWV5K8qKVpSVrSgDrSirWlFWt6KsaUVZ24qyrhVlfSvKhlaUja0om1pRNreibGlF2dqKsq0VZXsryo5WlJ2tKLtaUXa3ouxpRdnbirKvFWV/K8qBVpSDrSiHWlEOt6IcaUU52opyrBVlsBVlqBXleCvKiVaU4VaUkVaUk60op1pRTreinGlFOduKcq4V5XwryoVWlIutKJdaUS63olxpRbnainKtFeV6K8qNVpSbrSi3WlFut6LcaUW524pyrxXlfivKg1aUh60oj1pRHreiPGlFedqK8qwV5XkryotWlJetKK9aUV63orxpRXnbivKuFeV9K8qHVpSPrSifWlE+t6J8aUX52oryrRXleyvKj1aUn60ov1pRfrei/GlFGW1FGWtFGW9F+duK8q+1/A9PaAhHrMXIjwAAAABJRU5ErkJggg=='}
        local P = {}
        P.xor = (bit32 and bit32.bxor) or (bit and bit.bxor) or function(a, b)
            local r, p = 0, 1
            while a > 0 or b > 0 do
                local x, y = a % 2, b % 2
                if x ~= y then r = r + p end
                a = (a - x) / 2
                b = (b - y) / 2
                p = p * 2
            end
            return r
        end
        function P.crc(s)
            if not P.tab then
                P.tab = {}
                for i = 0, 255 do
                    local c = i
                    for _ = 1, 8 do
                        if c % 2 == 1 then c = P.xor(3988292384, floor(c / 2)) % 4294967296 else c = floor(c / 2) end
                    end
                    P.tab[i] = c
                end
            end
            local c = 4294967295
            for i = 1, #s do c = P.xor(P.tab[P.xor(c % 256, s:byte(i)) % 256], floor(c / 256)) % 4294967296 end
            return P.xor(c, 4294967295) % 4294967296
        end
        function P.u32(v)
            return string.char(floor(v / 16777216) % 256, floor(v / 65536) % 256, floor(v / 256) % 256, v % 256)
        end
        function P.chunk(k, d) return P.u32(#d) .. k .. d .. P.u32(P.crc(k .. d)) end
        -- mask: hex digits (0-f = opacity), n x n
        function P.png(mask, n, c)
            local col = string.char(round(c[1]), round(c[2]), round(c[3]))
            return F.png(n, n, function(x, y)
                local at = y * n + x + 1
                return col .. string.char(tonumber(mask:sub(at, at), 16) * 17)
            end)
        end
        -- a picture of w x h dots; dot(x,y) gives four bytes: red, green, blue, opacity
        function F.png(w, h, dot)
            local t = {}
            for y = 0, h - 1 do
                t[#t + 1] = '\0'
                for x = 0, w - 1 do t[#t + 1] = dot(x, y) end
            end
            local raw = concat(t)
            local a, b = 1, 0
            for i = 1, #raw do
                a = (a + raw:byte(i)) % 65521
                b = (b + a) % 65521
            end
            local l = #raw
            return '\137PNG\r\n\26\n' .. P.chunk('IHDR', P.u32(w) .. P.u32(h) .. '\8\6\0\0\0')
                .. P.chunk('IDAT', '\120\1\1' .. string.char(l % 256, floor(l / 256), 255 - l % 256,
                255 - floor(l / 256)) .. raw .. P.u32(b * 65536 + a)) .. P.chunk('IEND', '')
        end
        picture = function(key, x, y, w, h, a, make, r)
            a = (a or 1) * alpha
            local X, Y = x * sc + gx, y * sc + gy
            a = a * seen(X, Y, w * sc, h * sc)
            -- at most one new picture per frame, so nothing stutters
            local fresh = R.pics[key] == nil
            if fresh and R.picT == tick then a = 0 end
            local o = slot('Image', a)
            if not o then return false end
            if fresh then
                R.picT = tick
                R.pics[key] = true
            end
            if o.c.key ~= key then
                o.c.key = key
                o.d.Data = make()
                R.writes = R.writes + 1
            end
            writeV(o, 'Position', px(X), px(Y))
            writeV(o, 'Size', px(w * sc), px(h * sc))
            local q = px((r or 0) * sc)
            if (o.c.k or 0) ~= q then
                o.c.k = q
                pcall(function() o.d.Rounding = q end)
            end
            return o.d.IsLoaded ~= false
        end
        -- grey icons are one white picture with less opacity; only the accent needs pictures of its own
        local ICONN = 26
        icon = function(name, cx, cy, size, c, a)
            local m = ASSET.icons[name]
            if not m then
                slot('Image', 0)
                return
            end
            local g = max(c[1], c[2], c[3])
            local tint = g - min(c[1], c[2], c[3]) > 12
            local col, al = {255, 255, 255}, g / 255
            if tint then
                col = {px(c[1] / 12) * 12, px(c[2] / 12) * 12, px(c[3] / 12) * 12}
                for i = 1, 3 do col[i] = min(255, col[i]) end
                al = 1
            end
            local key = name .. '|' .. F.hex(col)
            P.cache = P.cache or {}
            picture(key, cx - size / 2, cy - size / 2, size, size, (a or 1) * al, function()
                if not P.cache[key] then
                    P.n = (P.n or 0) + 1
                    if P.n > 120 then
                        P.cache = {}
                        P.n = 1
                    end
                    P.cache[key] = P.png(m, ICONN, col)
                end
                return P.cache[key]
            end)
        end
    end

    ---- 4 MOTION ------------------------------------------------------------------
    -- every moving value has a name; these functions remember it between frames
    local dt, now = 0, 0
    local AN = {}

    local function an(id)
        local a = AN[id]
        if not a then
            a = {}
            AN[id] = a
        end
        return a
    end

    -- fixed time with a curve
    local function tween(id, to, ms, ease)
        local a = an(id)
        if a.to == nil then
            a.to = to
            a.v = to
            a.from = to
            a.t = ms
        end
        if a.to ~= to then
            a.from = a.v
            a.to = to
            a.t = 0
        end
        a.t = a.t + dt * 1000
        if a.t >= ms then a.v = to else a.v = mix(a.from, to, (ease or E.outCubic)(a.t / ms)) end
        return a.v
    end

    -- constant speed
    local function linear(id, to, ms)
        local a = an(id)
        if a.v == nil then a.v = to end
        local s = dt * 1000 / ms
        if a.v < to then a.v = min(to, a.v + s) else a.v = max(to, a.v - s) end
        return a.v
    end

    -- fast at first, then slower and slower
    local function expo(id, to, k)
        local a = an(id)
        if a.v == nil then a.v = to end
        a.v = to + (a.v - to) * exp(-k * dt)
        if abs(a.v - to) < 1e-3 then a.v = to end
        return a.v
    end

    function F.settle(id, to, k)
        local a = an(id)
        if a.to == nil then
            a.to = to
            a.v = to
            a.t = 9
        end
        if a.to ~= to then
            a.to = to
            a.t = 0
        end
        a.t = a.t + dt
        if a.t > 2.2 then a.v = to else a.v = to + (a.v - to) * exp(-k * dt) end
        return a.v
    end

    local function jump(id, v)
        local a = an(id)
        a.v = v
        a.to = v
        a.from = v
        a.t = 1e9
    end

    -- text that may change: old and new cross-fade. Text that changes all the time (a counter) is simply replaced
    local function liveText(id, t, x, y, s, c, a, ls)
        t = tostring(t)
        a = a or 1
        local q = an('tx' .. id)
        if q.s == nil then
            q.s = t
            q.k = 1e9
            q.c = 1e9
        end
        if q.s ~= t then
            if q.c > 400 then
                q.old = q.s
                q.k = 0
            end
            q.s = t
            q.c = 0
        end
        q.k = q.k + dt * 1000
        q.c = q.c + dt * 1000
        local f = E.outCubic(clamp(q.k / T.swap))
        if not ls then text(q.old or '', x, y, s, c, f < 1 and a * (1 - f) or 0) end
        return text(t, x, y, s, c, a * f, ls)
    end

    ---- 5 INPUT -------------------------------------------------------------------
    -- M: mouse in screen pixels. press/release/rpress/dbl live for one frame. cap: who owns the mouse while a button is held
    local M = {x = -999, y = -999, down = false, press = false, release = false, rpress = false, dbl = false,
        wheel = 0}

    -- filled in further down
    local ui, ed, listen, save, notify
    local cap, layer, topL, topW, used, tip, ghost = nil, 0, 0, nil, false, nil, 0
    local W, H = 1920, 1080

    -- what lies on top of what
    local LAY = {widget = -1, menu = 0, acct = 1, row = 2, list = 3, pick = 4, ask = 5, note = 9}
    local function mx() return (M.x - gx) / sc end
    local function my() return (M.y - gy) / sc end

    local function inside(x, y, w, h)
        local X, Y = x * sc + gx, y * sc + gy
        return M.x >= X and M.x < X + w * sc and M.y >= Y and M.y < Y + h * sc and M.x >= clip[1] and M.x < clip[3]
            and M.y >= clip[2] and M.y < clip[4]
    end

    -- under the cursor and nothing on top of it
    local function hot(x, y, w, h)
        return not cap and ghost == 0 and layer == topL and alpha > .5 and inside(x, y, w, h)
    end

    local function press(h)
        if h and M.press then
            used = true
            return true
        end
        return false
    end

    -- moving something of your own: 'start' when h is pressed, then 'move' every frame, 'drop' when the button goes up. Also where the cursor is, in the units you draw in
    function F.dragging(id, h)
        local k = 'dr' .. id
        if press(h) then
            cap = k
            return 'start', mx(), my()
        end
        if cap == k then return M.down and 'move' or 'drop', mx(), my() end
    end

    local function rpress(h)
        if h and M.rpress then
            M.rpress = false
            return true
        end
        return false
    end

    local function say(h, t)
        if h and t then tip = str(t) end
    end
    function F.inRect(r) return r and M.x >= r[1] and M.x < r[1] + r[3] and M.y >= r[2] and M.y < r[2] + r[4] end

    -- keys have short names: A, 7, F4, INS, LSHIFT, RMB, MB4 ...
    local VK = {LMB = 1, RMB = 2, MMB = 4, MB4 = 5, MB5 = 6, BACK = 8, TAB = 9, ENTER = 13, CAPS = 20, ESC = 27, SPACE = 32,
        PGUP = 33, PGDN = 34, END = 35, HOME = 36, LEFT = 37, UP = 38, RIGHT = 39, DOWN = 40, INS = 45, DEL = 46,
        ['NUM*'] = 106, ['NUM+'] = 107, ['NUM-'] = 109, ['NUM.'] = 110, ['NUM/'] = 111, LSHIFT = 160, RSHIFT = 161,
        LCTRL = 162, RCTRL = 163, LALT = 164, RALT = 165, [';'] = 186, ['='] = 187, [','] = 188, ['-'] = 189,
        ['.'] = 190, ['/'] = 191, ['`'] = 192, ['['] = 219, ['\\'] = 220, [']'] = 221, ["'"] = 222}
    local CHAR = {SPACE = {' ', ' '}, ['NUM*'] = {'*', '*'}, ['NUM+'] = {'+', '+'}, ['NUM-'] = {'-', '-'},
        ['NUM.'] = {'.', '.'}, ['NUM/'] = {'/', '/'}, [';'] = {';', ':'}, ['='] = {'=', '+'}, [','] = {',', '<'},
        ['-'] = {'-', '_'}, ['.'] = {'.', '>'}, ['/'] = {'/', '?'}, ['`'] = {'`', '~'}, ['['] = {'[', '{'},
        ['\\'] = {'\\', '|'}, [']'] = {']', '}'}, ["'"] = {"'", '"'}}
    do
        for i = 65, 90 do
            local c = string.char(i)
            VK[c] = i
            CHAR[c] = {c:lower(), c}
        end
        local s = ')!@#$%^&*('
        for i = 0, 9 do
            VK[tostring(i)] = 48 + i
            VK['NUM' .. i] = 96 + i
            CHAR[tostring(i)] = {tostring(i), s:sub(i + 1, i + 1)}
            CHAR['NUM' .. i] = {tostring(i), tostring(i)}
        end
        for i = 1, 24 do VK['F' .. i] = 111 + i end
    end

    -- held: names of the keys that are down; wait: when a held key repeats while typing
    local held, wait = {}, {}

    local keyFn, rbxFn
    do
        local ok, v = pcall(function() return iskeypressed end)
        if ok and type(v) == 'function' and pcall(v, 65) then keyFn = v end
        local ok2, v2 = pcall(function() return isrbxactive end)
        if ok2 and type(v2) == 'function' then rbxFn = v2 end
    end
    function F.isDown(vk)
        if not keyFn then return false end
        return keyFn(vk) and true or false
    end

    -- a key was pressed: bind, open the menu or run a toggle's key, in that order
    function F.keyDown(name)
        if listen then
            local r, b, fresh = listen.r, listen.b, listen.fresh
            listen = nil
            -- the menu key belongs to the menu alone, and a row has a key only once
            local own, user = r.k ~= 'menukey' and ui.keys[r.id] or nil, nil
            if not own then
                for id, l in pairs(ui.keys) do
                    for _, q in ipairs(l) do
                        if q.key == name and ui.items[id] then user = ui.items[id] end
                    end
                end
            end
            local twice = false
            for _, q in ipairs(own or {}) do
                if q ~= b and q.key == name then twice = true end
            end
            if name ~= 'ESC' and (user or twice or (own and name == ui.key)) then
                notify({title = str(r.text), text = F.keyName(name)
                    .. (user and ' is already used by ' .. str(user.text) .. '.' or twice
                    and ' is already a key of this row.' or ' opens the menu. Choose another key.'), kind = 'warn',
                    tag = 'clash'})
                return
            end
            if name == 'ESC' and r.single then
                local k = r.firstKeys[1] and r.firstKeys[1].key
                if k ~= ui.key then b.key = k end
            elseif name == 'ESC' then
                if r.k == 'menukey' then return end
                local a = ui.keys[r.id]
                local i = index(a, b)
                if i then remove(a, i) end
                if not fresh and b.key then
                    notify({title = str(r.text), text = 'Key ' .. F.keyName(b.key) .. ' removed.'})
                end
            else
                b.key = name
                if r.k == 'menukey' then ui.key = name end
            end
            if r.rekey then F.try(r.rekey, b.key, r) end
            save()
            return
        end
        if name == ui.key then
            ui:setOpen(not ui.open)
            return
        end
        if ed then return end
        for id, list in pairs(ui.keys) do
            local r = ui.items[id]
            if r and not F.locked(r) then
                for _, b in ipairs(list) do
                    if b.key == name and b.mode ~= 'hold' then
                        if r.k == 'button' then
                            F.push(r, name)
                        elseif r.k == 'keys' then
                            if r.click then F.try(r.click, r, name) end
                        elseif r.k == 'toggle' then
                            r:set(not r:get())
                            if ui.keyNotes then
                                local on = r:get()
                                notify({title = str(r.text), text = (on and 'Switched on with '
                                    or 'Switched off with ') .. F.keyName(name) .. '.', kind = on and 'ok' or 'off',
                                    time = 2200, tag = 'key' .. id})
                            end
                        end
                        break
                    end
                end
            end
        end
    end

    ---- 6 TYPING ------------------------------------------------------------------
    -- ed is the one text being typed: s text, a..b selection (b is the caret), ok(text) when done, live(text) on every change
    function F.stopEdit(keep)
        local e = ed
        if not e then return end
        ed = nil
        if keep then
            if e.ok then e.ok(e.s) end
        else
            if e.live then e.live(e.first) end
            if e.cancel then e.cancel() end
        end
    end

    function F.startEdit(id, s, o)
        F.stopEdit(true)
        s = tostring(s)
        o = o or {}
        ed = assign({id = id, s = s, first = s, a = o.all and 0 or #s, b = #s, t = 0, scroll = 0, max = 80}, o)
        return ed
    end
    function F.editing(id) return ed ~= nil and ed.id == id end

    function F.typeText(t)
        local e = ed
        if not e then return end
        local lo, hi = min(e.a, e.b), max(e.a, e.b)
        local keep = {}
        for ch in tostring(t):gmatch('.') do
            if ch >= ' ' and (not e.filter or ch:match(e.filter)) then insert(keep, ch) end
        end
        t = concat(keep):sub(1, max(0, e.max - #e.s + hi - lo))
        e.s = e.s:sub(1, lo) .. t .. e.s:sub(hi + 1)
        e.a = lo + #t
        e.b = e.a
        e.t = 0
        if e.live then e.live(e.s) end
    end

    -- true when the key was used
    function F.typeKey(k, ctrl, shift)
        local e = ed
        if not e then return false end
        if e.onKey and e.onKey(k) then return true end
        local n, sel = #e.s, e.a ~= e.b
        local function word(d)
            local i = e.b
            if d < 0 then
                while i > 0 and e.s:sub(i, i) == ' ' do i = i - 1 end
                while i > 0 and e.s:sub(i, i) ~= ' ' do i = i - 1 end
            else
                while i < n and e.s:sub(i + 1, i + 1) ~= ' ' do i = i + 1 end
                while i < n and e.s:sub(i + 1, i + 1) == ' ' do i = i + 1 end
            end
            return i
        end
        local function go(i)
            e.b = clamp(i, 0, n)
            if not shift then e.a = e.b end
            e.t = 0
        end
        if k == 'BACK' then
            if not sel then e.a = ctrl and word(-1) or max(0, e.b - 1) end
            F.typeText('')
            return true
        elseif k == 'DEL' then
            if not sel then e.a = ctrl and word(1) or min(n, e.b + 1) end
            F.typeText('')
            return true
        elseif k == 'LEFT' then
            go((sel and not shift and not ctrl) and min(e.a, e.b) or ctrl and word(-1) or e.b - 1)
            return true
        elseif k == 'RIGHT' then
            go((sel and not shift and not ctrl) and max(e.a, e.b) or ctrl and word(1) or e.b + 1)
            return true
        elseif k == 'HOME' or k == 'UP' then
            go(0)
            return true
        elseif k == 'END' or k == 'DOWN' then
            go(n)
            return true
        elseif k == 'ENTER' or k == 'TAB' then
            F.stopEdit(true)
            return true
        elseif k == 'ESC' then
            F.stopEdit(false)
            return true
        end
        if ctrl and k == 'A' then
            e.a = 0
            e.b = n
            return true
        end
        if ctrl and (k == 'C' or k == 'X') then
            local lo, hi = min(e.a, e.b), max(e.a, e.b)
            if hi > lo then
                pcall(function() setclipboard(e.s:sub(lo + 1, hi)) end)
                if k == 'X' then F.typeText('') end
            end
            return true
        end
        -- only when Matcha offers it
        if ctrl and k == 'V' then
            local ok, v = pcall(function() return getclipboard() end)
            if ok and type(v) == 'string' then F.typeText((v:gsub('%s+', ' '))) end
            return true
        end
        return false
    end

    -- the text while it is typed: selection, caret, and scrolling when it is longer than w. rx,ry,rw,rh is the part that takes clicks
    function F.drawEdit(x, y, w, size, c, right, rx, ry, rw, rh)
        local e = ed
        e.seen = true
        local full, cx = tw(e.s, size), tw(e.s:sub(1, e.b), size)
        e.t = e.t + dt * 1000
        e.rect = {rx * sc + gx, ry * sc + gy, rw * sc, rh * sc}
        -- whole letters: text cannot be cut
        local a0 = 0
        if full > w then
            a0 = min(e.scroll, #e.s)
            while a0 > 0 and tw(e.s:sub(a0 + 1), size) < w - 6 do a0 = a0 - 1 end
            if e.b < a0 then a0 = e.b end
            while tw(e.s:sub(a0 + 1, e.b), size) > w - 2 do a0 = a0 + 1 end
        end
        e.scroll = a0
        local off = tw(e.s:sub(1, a0), size)
        local ox = (right and full <= w) and x + w - full or x - off
        local function at()
            local m, i, p = mx() - ox, 0, 0
            for j = 1, #e.s do
                local q = tw(e.s:sub(j, j), size)
                if m < p + q / 2 then break end
                p = p + q
                i = j
            end
            return i
        end
        local hv = hot(rx, ry, rw, rh)
        if press(hv) then
            if M.dbl then
                e.a = 0
                e.b = #e.s
            else
                e.a = at()
                e.b = e.a
                cap = 'ed'
            end
            e.t = 0
        elseif cap == 'ed' and M.down then
            e.b = at()
        end
        pushClip(x - 1, y - size, w + 3, size + 6)
        local lo, hi = min(e.a, e.b), max(e.a, e.b)
        local s0, s1 = tw(e.s:sub(1, lo), size), tw(e.s:sub(1, hi), size)
        fill(ox + s0 - 1, y - size + 1, s1 - s0 + 2, size + 3, 2, ui.now, hi > lo and .38 or 0)
        text(e.s:sub(a0 + 1), ox + off, y, size, c)
        fill(ox + cx, y - size + 1, 1, size + 2, 0, K.white, e.t % 1060 < 530 and .9 or 0)
        popClip()
    end

    ---- 7 CONTROLS ----------------------------------------------------------------
    -- the accent colour of this frame
    local acc = {214, 112, 145}
    local saved = {}

    -- one row of a card, and what your code gets back
    local Item = {}
    Item.__index = Item

    function Item:get()
        if self.read then
            local t0 = os.clock()
            if not self._rt or t0 - self._rt >= .05 then
                self._rt = t0
                self._rv = F.try(self.read)
            end
            local v = self._rv
            if v == nil then return self.first end
            return v
        end
        return ui.values[self.id]
    end

    -- undo: what the player changed in the menu, newest last. Everything one press does (F.act counts them) is one step, also a long drag.
    -- what: 'v' the value, 'c' color i, 'k' the keys. A row may bring snap(): it returns a function that puts back what the row changes besides its value
    local steps, redo = {}, {}
    F.act = 0

    function F.entry(r, what, old, i)
        local e = {r = r, what = what, i = i, old = copy(old)}
        if what == 'v' and r.snap then e.back = F.try(r.snap) end
        -- a row that follows a tab needs that tab again
        if r.read and r.home then
            e.tabs = {}
            for _, q in ipairs(ui.order) do
                if q.k == 'tabs' and q.home and q.home.card == r.home.card then insert(e.tabs, {q, q:get()}) end
            end
        end
        return e
    end

    function F.log(r, what, old, i)
        if not F.live or F.quietLog or r.k == 'preview' or r.k == 'part' then return end
        local l = steps[#steps]
        redo = {}
        if not l or l.act ~= F.act then
            l = {act = F.act}
            insert(steps, l)
            if #steps > 60 then remove(steps, 1) end
        end
        for _, e in ipairs(l) do
            if e.r == r and e.what == what and e.i == i then return end
        end
        insert(l, F.entry(r, what, old, i))
    end

    function F.now(e)
        if e.what == 'c' then
            return (ui.colors[e.r.id] or {})[e.i]
        elseif e.what == 'k' then
            return ui.keys[e.r.id]
        end
        return e.r:get()
    end

    local function alike(a, b)
        if type(a) ~= 'table' or type(b) ~= 'table' then return a == b end
        for k, v in pairs(a) do
            if not alike(v, b[k]) then return false end
        end
        for k in pairs(b) do
            if a[k] == nil then return false end
        end
        return true
    end

    function F.undo(back)
        local from, to = back and steps or redo, back and redo or steps
        local name = nil
        F.quietLog = true
        while not name and #from > 0 do
            local l, o = remove(from), {act = -1}
            for i = #l, 1, -1 do
                local e = l[i]
                local r = e.r
                for _, q in ipairs(e.tabs or {}) do
                    if q[1]:get() ~= q[2] then q[1]:set(q[2]) end
                end
                if not F.locked(r) and (e.back or not alike(F.now(e), e.old)) then
                    insert(o, F.entry(r, e.what, F.now(e), e.i))
                    name = name or r
                    if e.what == 'c' then
                        ui.colors[r.id][e.i] = copy(e.old)
                        if r.recolor then F.try(r.recolor, e.i, ui.colors[r.id][e.i]) end
                        F.mirrorColor(r, e.i, ui.colors[r.id][e.i])
                    elseif e.what == 'k' then
                        local a = ui.keys[r.id]
                        while #a > 0 do remove(a) end
                        for _, b in ipairs(copy(e.old)) do insert(a, b) end
                        if r.rekey and a[1] then F.try(r.rekey, a[1].key, r) end
                    else
                        r:set(copy(e.old))
                        if e.back then F.try(e.back) end
                    end
                    an('fl' .. r.uid).t = 1.2
                end
            end
            if #o > 0 then insert(to, o) end
        end
        F.quietLog = false
        save()
        if not name then
            notify({title = back and 'Nothing to undo' or 'Nothing to redo', kind = 'off', time = 1500, tag = 'undo'})
            return
        end
        notify({title = back and 'Undone' or 'Done again', text = str(name.text), time = 1800, tag = 'undo'})
    end

    function F.forgetSteps()
        while #steps > 0 do remove(steps) end
        redo = {}
    end

    function F.pair(r, v)
        local function fit(q, lo, hi)
            q = clamp(tonumber(q) or lo, lo, hi)
            if r.step then
                q = clamp(tonumber(string.format('%.12g', lo + round((q - lo) / r.step) * r.step)), lo, hi)
            end
            return q
        end
        -- two numbers inside their limits
        v = type(v) == 'table' and v or {}
        if r.k == 'pad' or r.k == 'curve' then return {fit(v[1], r.min, r.max), fit(v[2], r.min, r.max)} end
        local a, b = fit(v[1], r.min, r.max), fit(v[2] or r.max, r.min, r.max)
        return {min(a, b), max(a, b)}
    end

    function Item:set(v, quiet)
        if self.k == 'range' or self.k == 'pad' or self.k == 'curve' then
            v = F.pair(self, v)
            local o = self:get()
            if type(o) == 'table' and o[1] == v[1] and o[2] == v[2] then return self end
        end
        if self.k == 'tabs' then v = clamp(floor(tonumber(v) or 1), 1, #self.pages) end
        if self.k == 'slider' then
            v = clamp(tonumber(v) or 0, self.min, self.max)
            if self.step then
                v = clamp(tonumber(string.format('%.12g', self.min + round((v - self.min) / self.step) * self.step)),
                    self.min, self.max)
            end
        end
        if self.multi and v[1] ~= nil then
            local m = {}
            for _, q in ipairs(v) do m[tostring(q)] = true end
            v = m
        end
        if self.k == 'label' then self.text = v end
        if self.k == 'slider' and v == self:get() then return self end
        if self.k ~= 'label' and self.k ~= 'tabs' then F.log(self, 'v', self:get()) end
        local live = F.live
        F.live = false
        if self.write then F.try(self.write, v); self._rt = nil else ui.values[self.id] = v end
        save()
        if not quiet and self.change then F.try(self.change, v, self) end
        F.live = live
        return self
    end

    -- dropdown: choose or un-choose one option
    function Item:pick(name)
        if not self.multi then return self:set(name) end
        local v = copy(self:get())
        if v[name] then v[name] = nil else v[name] = true end
        return self:set(v)
    end

    function Item:active()
        if F.locked(self) then return false end
        if self.k == 'keys' then
            for _, b in ipairs(ui.keys[self.id] or {}) do
                if b.key and held[b.key] == true then return true end
            end
            return false
        end
        if not self:get() then return false end
        local any = false
        for _, b in ipairs(ui.keys[self.id] or {}) do
            if b.mode == 'hold' and b.key then
                if held[b.key] == true then return true end
                any = true
            end
        end
        return not any
    end

    function Item:setText(t)
        self.text = t
        if self.edit and type(t) ~= 'function' then ui.values[self.id] = t end
        return self
    end

    function Item:setTip(t)
        self.tip = t
        return self
    end

    function Item:setOptions(o)
        self.options = o
        local d = F.PO.list.open
        if d and d.key == self.id then
            d.options = F.optList(self)
            d.cur = 0
        end
        return self
    end

    function Item:show(on)
        self.off = on == false
        return self
    end

    -- a locked row is greyed out and cannot be used; a text says why
    function Item:lock(why)
        self.locked = why == nil or why
        return self
    end

    function Item:setBadge(t)
        self.badge = t
        return self
    end

    function F.locked(r)
        local l = r.locked
        if type(l) == 'function' then
            local t0 = os.clock()
            if not r._lT or t0 - r._lT >= .1 then
                r._lT = t0
                r._lV = F.try(l) or false
            end
            return r._lV
        end
        return l or false
    end

    -- a `when` function is asked now and then (10 Hz), not every frame
    function F.whenVal(o)
        local w = o.when
        if not w then return true end
        if type(w) ~= 'function' then return false end
        local t0 = os.clock()
        if not o._wT or t0 - o._wT >= .1 then
            o._wT = t0
            o._wV = F.try(w) and true or false
        end
        return o._wV
    end

    -- rows of its own behind the gear of a row: item:settings():slider({...})
    function Item:settings()
        if not self.sub then
            local st = assign({}, self.home and self.home.steps or {})
            self.sub = F.newRows(self.home and self.home.card, st)
            self.sub.row = self
            self.sub.parent = self
        end
        return self.sub
    end

    -- keys and colours added in the frame the row was made belong to its defaults; what was saved wins over them
    function Item:addKey(key, mode)
        mode = mode or 'toggle'
        local a = ui.keys[self.id]
        if not a then
            a = {}
            ui.keys[self.id] = a
        end
        if self.born == tick then
            insert(self.firstKeys, {key = key, mode = mode})
            local s = saved.keys and saved.keys[self.id]
            if s then
                if #a == 0 then
                    for i, b in ipairs(copy(s)) do a[i] = b end
                end
                return self
            end
        end
        for _, b in ipairs(a) do
            if b.key == key and b.mode == mode then return self end
        end
        insert(a, {key = key, mode = mode})
        save()
        return self
    end

    function Item:addColor(name, c)
        self.colors = assign({}, self.colors or {})
        insert(self.colors, {name = name, color = c})
        local a = ui.colors[self.id]
        if not a then
            a = {}
            ui.colors[self.id] = a
        end
        if self.born == tick then
            insert(self.firstColors, {c[1], c[2], c[3], c[4] or 1})
            local s = saved.colors and saved.colors[self.id]
            if s and s[#self.colors] then
                ui.colors[self.id] = {}
                for i = 1, #self.colors do ui.colors[self.id][i] = copy(s[i]) end
                return self
            end
        end
        insert(a, {c[1], c[2], c[3], c[4] or 1})
        return self
    end

    -- a Color3 and the opacity
    function Item:getColor(i)
        local c = (ui.colors[self.id] or {})[i or 1]
        if c then return Color3.fromRGB(round(c[1]), round(c[2]), round(c[3])), c[4] end
    end
    local uid, TAKEN, IDS = 0, {}, setmetatable({}, {__mode = 'k'})

    -- a stable number for any table
    function F.numOf(o)
        if not IDS[o] then
            uid = uid + 1
            IDS[o] = uid
        end
        return IDS[o]
    end

    function F.slug(t)
        t = tostring(str(t) or ''):lower():gsub('[^%w]+', '_'):gsub('^_+', ''):gsub('_+$', '')
        if t == '' then return 'item' end
        return t
    end

    function F.full4(list)
        local o = {}
        for i, c in ipairs(list or {}) do
            local q = c.color or c
            o[i] = {q[1], q[2], q[3], q[4] or 1}
        end
        return o
    end

    -- anything that can hold rows: a card, a group, a tab
    local Rows = {}
    Rows.__index = Rows

    -- steps: what to switch so that these rows can be seen
    function F.newRows(card, steps) return setmetatable({rows = {}, card = card, steps = steps or {}}, Rows) end

    function Rows:add(kind, o)
        local r = setmetatable(assign({k = kind, e = 1}, o or {}), Item)
        uid = uid + 1
        r.uid = uid
        r._idr, r._idre, r._idfl = 'r' .. uid, 're' .. uid, 'fl' .. uid
        r.born = tick
        r.home = self
        if not r.id then
            local base = F.slug(r.text or r.title or kind)
            local id, i = base, 2
            while TAKEN[id] do
                id = base .. '_' .. i
                i = i + 1
            end
            r.id = id
        elseif TAKEN[r.id] then
            local base, i = r.id, 2
            while TAKEN[base .. '_' .. i] do i = i + 1 end
            r.id = base .. '_' .. i
            print(NAME .. ': the id "' .. base .. '" is used twice, this row is now "' .. r.id .. '"')
        end
        TAKEN[r.id] = true
        ui.items[r.id] = r
        r.first = copy(r.value)
        r.firstKeys = {}
        for i, k in ipairs(r.keys or {}) do
            r.firstKeys[i] = type(k) == 'string' and {key = k, mode = 'toggle'}
                or {key = k.key, mode = k.mode or 'toggle'}
        end
        r.firstColors = F.full4(r.colors)
        if not r.read and r.value ~= nil then
            local v = saved.values and saved.values[r.id]
            if v ~= nil and (type(v) == type(r.value) or (kind == 'dropdown' and r.value == ''
                and type(v) == 'number')) then
                ui.values[r.id] = v
            elseif type(ui.values[r.id]) ~= type(r.value) then
                ui.values[r.id] = copy(r.value)
            end
        end
        if r.edit and type(r.text) ~= 'function' then
            if saved.values and type(saved.values[r.id]) == 'string' then r.text = saved.values[r.id] end
            ui.values[r.id] = r.text
        end
        if kind == 'toggle' or kind == 'keys' then
            ui.keys[r.id] = copy(saved.keys and saved.keys[r.id] or r.firstKeys)
        end
        if #r.firstColors > 0 then
            local c = saved.colors and saved.colors[r.id]
            ui.colors[r.id] = c and #c == #r.firstColors and c or copy(r.firstColors)
        end
        insert(self.rows, r)
        return r
    end
    local function with(d, o) return assign({}, d, o or {}) end
    function Rows:toggle(o) return self:add('toggle', with({value = false}, o)) end

    function Rows:slider(o)
        local r = self:add('slider', with({min = 0, max = 100, value = o.min or 0}, o))
        if not r.read then ui.values[r.id] = clamp(ui.values[r.id], r.min, r.max) end
        return r
    end
    function F.optName(q) return tostring(type(q) == 'table' and q.text or q) end

    -- raw: the option as it was given, a number stays a number
    function F.optList(r)
        local l = {}
        for i, q in ipairs(r.options) do
            l[i] = type(q) == 'table' and assign({}, q, {text = tostring(q.text), raw = q.text})
                or {text = tostring(q), raw = q}
        end
        return l
    end

    function Rows:dropdown(o)
        o = with({}, o)
        if o.multi then
            local v = {}
            for k, x in pairs(o.value or {}) do
                if type(k) == 'number' then v[tostring(x)] = true elseif x then v[k] = true end
            end
            o.value = v
        elseif o.value == nil then
            local q = o.options[1]
            if type(q) == 'table' then q = q.text end
            o.value = q == nil and '' or q
        end
        return self:add('dropdown', o)
    end
    function Rows:textbox(o) return self:add('textbox', with({value = ''}, o)) end
    function Rows:label(o) return self:add('label', type(o) == 'table' and o or {text = o}) end
    function Rows:button(o) return self:add('button', o) end
    function Rows:section(t) return self:add('section', type(t) == 'table' and t or {text = t}) end
    function Rows:keys(o) return self:add('keys', o) end
    function Rows:colors(o) return self:add('colors', o) end

    -- two knobs; the value is {low, high}
    function Rows:range(o)
        o = with({min = 0, max = 100}, o)
        o.value = F.pair({min = o.min, max = o.max, step = o.step}, o.value or {o.min, o.max})
        local r = self:add('range', o)
        if not r.read then ui.values[r.id] = F.pair(r, ui.values[r.id]) end
        return r
    end

    -- a field with one knob; the value is {x, y}
    function Rows:pad(o)
        o = with({min = 0, max = 1, decimals = 2, h = 110}, o)
        local m = (o.min + o.max) / 2
        o.value = o.value or {m, m}
        local r = self:add('pad', o)
        if not r.read then ui.values[r.id] = F.pair(r, ui.values[r.id]) end
        return r
    end

    -- a line you bend by its ball. The value is {x, y} of the ball, 0 to 1; F.curve(value,x) gives the height of the line at x
    function Rows:curve(o)
        o = with({min = .05, max = .95, step = .01, decimals = 2, h = 132, names = {'Pull', 'Distance'},
            presets = {{'Soft', .5, .25}, {'Straight', .5, .5}, {'Strong', .35, .7}}}, o)
        o.value = o.value or {.5, .5}
        o.picks = {}
        for i, q in ipairs(o.presets) do o.picks[i] = q[1] end
        local r = self:add('curve', o)
        if not r.read then ui.values[r.id] = F.pair(r, ui.values[r.id]) end
        return r
    end

    -- read() gives 0 to 1
    function Rows:progress(o) return self:add('progress', o) end

    -- read() gives a number, asked every 0.1 seconds
    function Rows:graph(o) return self:add('graph', with({h = 64, every = .1}, o)) end
    function Rows:space(h) return self:add('space', {h = h or 6}) end
    function Rows:custom(o) return self:add('custom', with({h = 32}, o)) end

    function Rows:group(when)
        local r = self:add('group', {when = when})
        local g = F.newRows(self.card, self.steps)
        r.rows = g.rows
        g.row = r
        return g
    end

    function Rows:tabs(o)
        local r = self:add('tabs', with({value = 1, options = o.names}, o))
        r.pages = {}
        for i = 1, #o.names do
            local st = assign({}, self.steps)
            insert(st, function() r:set(i) end)
            r.pages[i] = F.newRows(self.card, st)
            r.pages[i].row = r
        end
        if not r.read then ui.values[r.id] = clamp(floor(tonumber(ui.values[r.id]) or 1), 1, max(1, #r.pages)) end
        local a = assign({}, r.pages)
        a.row = r
        return a
    end

    ------- small parts -------
    local PO = {acct = {}, row = {}, list = {}, pick = {}, ask = {}}
    F.PO = PO
    local openRow, openPick, openList, openOptions, drawRows

    -- text brightens on hover
    local function hov(id, h) return tween('th' .. id, h and 1 or 0, T.text) end

    local function switchText(id, on, h)
        return mixc(K.dim, K.text, max(linear('tl' .. id, on and 1 or 0, T.toggle), hov(id, h)))
    end

    -- the knob and the track colour run on separate clocks; a soft dark ring follows the knob
    function F.drawSwitch(id, right, cy, on)
        local c, e = linear('tg' .. id, on and 1 or 0, T.toggle), expo('tk' .. id, on and 1 or 0, T.switchK)
        local x = right - 28
        local kx, r = x + 9 + 10 * e, 4 + 2 * e
        fill(x, cy - 9, 28, 18, 9, mixc(K.track, acc, c))
        disc(kx, cy, r + 1.5, K.black, .22)
        disc(kx, cy, r, K.knob)
    end

    function F.drawSlider(id, x, cy, w, v, lo, hi, put)
        local h = hot(x - 6, cy - 9, w + 12, 18)
        if press(h) then cap = 'sl' .. id end
        local drag = cap == 'sl' .. id
        if drag then put(lo + (hi - lo) * clamp((mx() - x) / w)) end
        local e, f = tween('sh' .. id, (h or drag) and 1 or 0, T.hover, E.outQuad),
            expo('sk' .. id, clamp((v - lo) / max(1e-9, hi - lo)), T.knobK)
        local kx = x + w * f
        fill(x, cy - 2, w, 4, 2, K.track)
        fill(x, cy - 2, w * f, 4, 2, acc)
        disc(kx, cy, 5 + 5 * e, acc, .28 * e)
        disc(kx, cy, 5 + e, K.knob)
        return drag
    end

    -- the box behind dropdowns and text boxes; e = 0..1 how lit its border is
    function F.fieldBox(x, y, w, h, e) panel(x, y, w, h, T.rField, K.field, mixc(K.soft, mixc(K.bg, acc, .6), e)) end

    -- a border that only appears on hover
    function F.hoverBox(x, y, w, h, r, e) panel(x, y, w, h, r, K.bg, K.soft, e) end

    -- choices side by side with a sliding highlight
    function F.segments(id, x, y, w, h, opts, cu, put, tipText)
        panel(x, y, w, h, T.rBox, K.bg, K.soft)
        local n = #opts
        local sw = (w - 4) / n
        local L = round(x + 2 + expo('sL' .. id, sw * (max(1, cu) - 1), 18))
        panel(L, y + 2, sw, h - 4, T.rSmall, mixc(K.bg, acc, .38), mixc(K.bg, acc, .8),
            tween('sN' .. id, cu > 0 and 1 or 0, T.hover))
        for i, o in ipairs(opts) do
            local sx = x + 2 + sw * (i - 1)
            local hv = hot(sx, y, sw, h)
            local e = tween('sg' .. id .. i, i == cu and 1 or hv and .999 or 0, T.hover, E.outQuad)
            fill(sx, y + 2, sw, h - 4, T.rSmall, K.white, hv and i ~= cu and .045 or 0)
            textC(fitText(str(o), 10, sw - 6), sx + sw / 2, y + h / 2 + 4, 10, mixc(K.low, K.text, e))
            if press(hv) then put(i) end
            say(hv, tipText)
        end
    end

    -- a wide button: border and text light up, it shrinks 1 px while held
    function F.drawButton(id, x, y, w, h, caption, live)
        local hv = live ~= false and hot(x, y, w, h)
        local hit = false
        if press(hv) then
            cap = 'bt' .. id
            an('rp' .. id).t = 0
            an('rp' .. id).x = mx() - x
        end
        local hold, rp = cap == 'bt' .. id, an('rp' .. id)
        if hold and not M.down and inside(x, y, w, h) then hit = true end
        local b, p = tween('bb' .. id, (hv or hold) and 1 or 0, T.text), linear('bp' .. id, hold and 1 or 0, 22)
        if rp.t then rp.t = rp.t + dt * 1000 end
        panel(x + p, y + p, w - 2 * p, h - 2 * p, T.rBox, mixc(K.field, K.item, b * .6),
            mixc(K.soft, mixc(K.bg, acc, .43), b))
        -- the ripple is a widening box: circles cannot be cut
        local t = clamp((rp.t or 1e9) / T.ripple)
        local rx = rp.x or 0
        local l, q = max(1, rx - w * t), min(w - 1, rx + w * t)
        fill(x + l, y + 1, max(1, q - l), h - 2, T.rBox - 1, acc, .18 * (1 - t * t))
        textC(fitText(caption == nil and '' or caption, 12, w - 16), x + w / 2, y + h / 2 + 5, 12,
            mixc(K.dim, {220, 220, 220}, b))
        return hit
    end

    -- what a key is called on the screen
    function F.keyName(k) return k and tostring(ui.keyNames[k] or k) or 'None' end

    function F.chipW(b, least)
        return max(least or 22, tw((listen and listen.b == b) and '...' or F.keyName(b.key), 10) + 12)
    end

    -- one key: shows its name, waits for a new one after a click. x = right edge; returns the width
    function F.keyChip(r, b, x, cy, least)
        local waits = listen and listen.b == b
        local lab, w = waits and '...' or F.keyName(b.key), F.chipW(b, least)
        local l = x - w
        local hv = hot(l, cy - 10, w, 20)
        local e, on = tween('kc' .. layer .. '_' .. r.uid .. '_' .. F.numOf(b), (hv or waits) and 1 or 0, T.hover,
            E.outQuad), b.key and held[b.key] == true
        panel(l, cy - 9, w, 18, T.rSmall, K.bg, mixc(K.soft, mixc(K.bg, acc, .55), e))
        textC(lab, l + w / 2, cy + 4, 10, (waits or on) and acc or mixc(K.val, K.text, e))
        if press(hv) then
            listen = nil
            if not waits then listen = {r = r, b = b, fresh = not b.key} end
        end
        say(hv and not waits, r.k == 'menukey' and 'Click, then press a key.' or r.single
            and (r.tip or 'Click, then press a key.') or (b.mode == 'hold' and 'Works while held.'
            or 'Switches on and off.') .. ' Click to change the key. Right-click for more.')
        return w
    end
    local MAXDOTS = 6

    -- preview parts and the toggles that drive them are named <name>_<part> and <name>_toggle_<part>.
    -- Their colour dots are kept in step both ways
    function F.pairColor(r)
        if r.k == 'part' then
            local pre, part = r.id:match('^(.-)_([^_]+)$')
            local t = pre and ui.items[pre .. '_toggle_' .. part]
            if t and t.k == 'toggle' then return t end
        elseif r.k == 'toggle' then
            local pre, part = r.id:match('^(.-)_toggle_([^_]+)$')
            local t = pre and ui.items[pre .. '_' .. part]
            if t and t.k == 'part' then return t end
        end
        return nil
    end

    -- copies one colour to the paired item and lets it do its own recolor work
    function F.mirrorColor(r, i, c)
        local o = F.pairColor(r)
        if not o then return end
        local arr = ui.colors[o.id]
        if not arr or not arr[i] then return end
        arr[i] = copy(c)
        if o.recolor then F.try(o.recolor, i, arr[i]) end
    end

    function F.putColor(r, i, c)
        F.log(r, 'c', ui.colors[r.id][i], i)
        ui.colors[r.id][i] = c
        save()
        if r.recolor then F.try(r.recolor, i, c) end
        F.mirrorColor(r, i, c)
    end

    -- colours with the mark [5] run through all hues, all of them together
    function F.cycle()
        local h = now * .12 % 1
        for id, l in pairs(ui.colors) do
            for i, c in ipairs(l) do
                if c[5] then
                    local _, s, v = F.rgb2hsv(c)
                    local q = F.hsv2rgb(h, max(s, .35), max(v, .35))
                    c[1] = q[1]
                    c[2] = q[2]
                    c[3] = q[3]
                    local r = ui.items[id]
                    if r and r.recolor then F.try(r.recolor, i, c) end
                    if r then F.mirrorColor(r, i, c) end
                end
            end
        end
    end

    -- the room they need at least
    function F.extrasW(r)
        local c, k = #(ui.colors[r.id] or {}), ui.keys[r.id] or {}
        return min(c, MAXDOTS) * 16 + (c > MAXDOTS and 20 or 0) + (#k > 0 and F.chipW(k[1]) + 4 + (#k > 1 and 20 or 0)
            or 0) + 10
    end

    -- colour dots and keys that belong to a row, drawn from the right; left = where the label ends
    function F.extras(r, x, cy, left)
        local cols, keys = ui.colors[r.id] or {}, ui.keys[r.id] or {}
        if #cols > MAXDOTS then
            local hv = hot(x - 18, cy - 9, 18, 18)
            textR('+' .. (#cols - MAXDOTS), x - 1, cy + 4, 10, mixc(K.low, K.text, hov('mc' .. r.uid, hv)))
            if press(hv) then openRow(r, x, cy) end
            x = x - 20
        end
        for i = min(#cols, MAXDOTS), 1, -1 do
            local cx = x - 4.5
            local hv = hot(cx - 8, cy - 9, 16, 18)
            local open = PO.pick.open and PO.pick.open.key == r.id .. i
            local e = tween('sw' .. r.uid .. i, (hv or open) and 1 or 0, T.hover, E.outQuad)
            ring(cx, cy, 4.5 + 2.5 * e, cols[i], .45 * e, 1.2)
            disc(cx, cy, 4.5, cols[i], max(.25, cols[i][4] or 1))
            if press(hv) then
                openPick(r.id .. i, cx, cy - 12, cy + 12, function()
                    return ui.colors[r.id][i]
                end, function(c)
                    F.putColor(r, i, c)
                end, false, true)
            end
            say(hv, r.colors and r.colors[i] and r.colors[i].name)
            x = x - 16
        end
        if #keys == 0 then return end
        x = floor(x)
        local room, n = x - left - 10, #keys
        local function sum()
            local s = n < #keys and 20 or 0
            for i = 1, n do s = s + F.chipW(keys[i]) + 4 end
            return s
        end
        while n > 1 and sum() > room do n = n - 1 end
        if n < #keys then
            local hv = hot(x - 18, cy - 9, 18, 18)
            textR('+' .. (#keys - n), x - 1, cy + 4, 10, mixc(K.low, K.text, hov('mk' .. r.uid, hv)))
            if press(hv) then openRow(r, x, cy) end
            x = x - 20
        end
        for i = n, 1, -1 do x = x - F.keyChip(r, keys[i], x, cy) - 4 end
    end

    -- the gear: only on rows that have rows of their own behind it (item:settings), so a gear always leads somewhere
    function F.gear(r, left, cy, at)
        if not r.sub then return 0 end
        local open = PO.row.open and PO.row.open.r == r
        local cx = floor(left - 15.9)
        local gh = hot(cx - 10, cy - 11, 20, 22)
        local e = hov('gh' .. r.uid, gh or open)
        if e > 0 then
            fill(cx - 9, cy - 10, 18, 18, T.rSmall, K.white, .05 * e)
        else
            fill(cx - 9, cy - 10, 18, 18, T.rSmall, K.white, 0)
        end
        icon('gear', cx, cy - 1, 12, mixc(K.icon, K.text, e), 1)
        if press(gh) then openRow(r, at or left + 28, cy, true) end
        say(gh, 'More settings.')
        return 1
    end

    ------- graphs -------
    -- keeps the last values of read(): s.l is the list, s.f how far the next one is
    local GN = 48

    function F.sample(s, read, every)
        if not s.l then
            s.l = {}
            s.t = every
        end
        s.t = s.t + dt
        if s.t >= every then
            s.t = min(s.t - every, every)
            local v = tonumber(type(read) == 'function' and F.try(read) or read) or 0
            insert(s.l, v)
            if #s.l > (s.n or GN) + 1 then remove(s.l, 1) end
        end
        s.f = clamp(s.t / every)
        return s.l[#s.l] or 0
    end

    -- a line with a soft area below it. The newest value enters on the right; the scale follows the values
    function F.plot(id, s, x, y, w, h, c, lo, hi)
        local l = s.l
        local n, top, low = #l, hi, lo
        if not top then
            top = 1e-9
            for _, v in ipairs(l) do top = max(top, v) end
            top = top * 1.15
        end
        if not low then
            low = 0
            for _, v in ipairs(l) do low = min(low, v) end
        end
        top = expo(id .. 'T', top, 8)
        low = expo(id .. 'L', low, 8)
        local GN = s.n or GN
        local step = w / (GN - 1)
        local function pt(i)
            local q = l[i]
            if not q then return nil end
            return x + w - (n - i + s.f - 1) * step, y + h - h * clamp((q - low) / max(1e-9, top - low))
        end
        for i = 1, GN do
            local x0, y0, x1, y1 = nil
            local a, b = n - GN + i, n - GN + i + 1
            if a >= 1 and b <= n then
                x0, y0 = pt(a)
                x1, y1 = pt(b)
            end
            local on = x0 ~= nil and x1 > x and x0 < x + w
            if on then
                if x0 < x then
                    y0 = mix(y0, y1, (x - x0) / (x1 - x0))
                    x0 = x
                end
                if x1 > x + w then
                    y1 = mix(y0, y1, (x + w - x0) / (x1 - x0))
                    x1 = x + w
                end
            else
                x0, y0, x1, y1 = x, y, x + 1, y
            end
            local f = .35 + .65 * (i / GN)
            quad(x0, y0, x1, y1, x1, y + h, x0, y + h, c, on and .13 * f or 0)
            line(x0, y0, x1, y1, c, on and f or 0, 1.4)
        end
    end

    ------- the rows -------
    local rowsH
    local stepRows

    -- how wide the card is that is being drawn; a card with side='wide' is 578
    F.cw = 279
    local ROWZ = 400
    do
        -- g: x card left, L text left, R right end, y exact top, cy middle, ty text baseline, hv hovered
        -- stop: where the text has to end
        local function label(r, g, c, stop, ty)
            local b = r.badge and tostring(str(r.badge)) or ''
            local bw = b ~= '' and tw(b, 10) + 10 or 0
            local x = liveText('lb' .. r.uid, fitText(str(r.text) or '', 12,
                stop - g.lx - (bw > 0 and bw + 6 or 0) - ((r.sub and r.k ~= 'toggle' and r.k ~= 'dropdown') and 24
                or 0)), g.lx, ty or g.ty, 12, c, r.indent and .88 or 1)
            if bw > 0 then
                local y = (ty or g.ty) - 11.5
                panel(x + 6, y, bw, 14, T.rSmall, mixc(K.bg, acc, .2), mixc(K.bg, acc, .45))
                textC(b, x + 6 + bw / 2, y + 10.5, 10, acc)
                x = x + 6 + bw
            end
            if r.sub and r.k ~= 'toggle' and r.k ~= 'dropdown' then
                F.gear(r, x + 28, (ty or g.ty) - 4.5, g.R)
                x = x + 24
            end
            return x
        end
        local function shown(r, v)
            if r.format then return tostring(F.try(r.format, v) or '') end
            return num(v, r.decimals) .. (r.unit or '')
        end
        local DRAW = {}
        function DRAW.toggle(r, g)
            local on = r:get() and true or false
            F.drawSwitch(r.uid, g.R, g.cy, on)
            local q = F.gear(r, g.R - 28, g.cy)
            local stop = label(r, g, switchText(r.uid, on, g.hv), g.R - 34.5 - 25 * q - F.extrasW(r))
            F.extras(r, g.R - 34.5 - 25 * q, g.cy, stop)
            if press(hot(g.R - 28, g.cy - 9, 28, 18)) then r:set(not on) end
            say(g.hv and not tip, r.tip)
        end
        function DRAW.slider(r, g)
            local v = r:get()
            local at = g.lx + tw(str(r.text) or '', 12) + (r.badge and tw(tostring(str(r.badge)), 10) + 16
                or 0) + (r.sub and 24 or 0) > g.x + 107 and 146 or 116
            label(r, g, mixc(K.mid, K.lift, hov(r.uid, g.hv)), g.x + at - 9)
            say(g.hv, r.tip)
            local s = F.drawSlider(r.uid, g.x + at, g.cy, F.cw - 68 - at, v, r.min, r.max, function(q) r:set(q) end)
            local id, nh = 'nu' .. r.uid, hot(g.R - 44, g.cy - 10, 48, 20)
            if F.editing(id) then
                F.fieldBox(g.R - 45, g.cy - 10, 50, 20, 1)
                F.drawEdit(g.R - 40, g.ty, 40, 12, K.white, true, g.R - 45, g.cy - 10, 50, 20)
                return
            end
            F.hoverBox(g.R - 45, g.cy - 10, 50, 20, T.rField, tween('nh' .. r.uid, nh and 1 or 0, T.hover, E.outQuad))
            textR(shown(r, v), g.R, g.ty, 12, s and acc or mixc(K.val, nh and K.text or K.dim,
                hov(r.uid .. 'v', g.hv)))
            say(nh, 'Click to type a number.')
            if press(nh) then
                F.startEdit(id, num(v, r.decimals), {all = true, max = 8, filter = '[%-0-9.,]', ok = function(t)
                    local n = tonumber((t:gsub(',', '.')))
                    if n then r:set(n) end
                end})
            end
        end
        function DRAW.dropdown(r, g)
            local w = clamp(r.width or 75, 60, 150)
            label(r, g, K.text, g.R - w - (r.sub and 30 or 8))
            local open = PO.list.open and PO.list.open.key == r.id
            local x = g.R - w
            F.gear(r, x, g.cy)
            local hv = hot(x, g.cy - 12, w, 24)
            local e = tween('fd' .. r.uid, (open or hv) and 1 or 0, T.hover, E.outQuad)
            local v, t = r:get(), nil
            if r.multi then
                local l = {}
                for _, o in ipairs(r.options) do
                    if v[F.optName(o)] then insert(l, F.optName(o)) end
                end
                t = concat(l, ', ')
            else
                t = v
            end
            F.fieldBox(x, g.cy - 12, w, 24, e)
            liveText('dv' .. r.uid, fitText((t == nil or t == '') and 'None' or tostring(t), 10, w - 23), x + 7,
                g.cy + 4, 10, (t == nil or t == '') and K.low or K.text)
            disc(x + w - 10, g.cy, 2, mixc(K.val, acc, open and 1 or 0))
            say(g.hv and not tip, r.tip)
            if press(hv) then openOptions(r, g.R - 95, g.cy - 17, g.cy + 17) end
            fill(g.L, g.Y + 40, g.R - g.L, 1, 0, K.line)
        end
        function DRAW.textbox(r, g)
            label(r, g, mixc(K.mid, K.lift, hov(r.uid, g.hv)), r.wide and g.R or g.x + 110)
            local x = r.wide and g.L or g.x + 116
            local w, id = g.R - x, 'tb' .. r.uid
            local on, hv = F.editing(id), hot(x, g.cy - 11, w, 22)
            local e, v = tween('fd' .. r.uid, (on or hv) and 1 or 0, T.hover, E.outQuad), r:get()
            F.fieldBox(x, g.cy - 11, w, 22, e)
            say(g.hv and not on, r.tip)
            if press(hv) and not on then
                F.startEdit(id, v, {max = r.max or 80, filter = r.numeric and '[%-0-9.,]' or nil, live = function(t)
                    if r.write then F.try(r.write, t) else ui.values[r.id] = t end
                    if r.change then F.try(r.change, t, r) end
                end, ok = function(t)
                    if t ~= v then F.log(r, 'v', v) end
                    r:set(t, true)
                    if r.enter then F.try(r.enter, t, r) end
                end})
                on = true
            end
            if on then
                F.drawEdit(x + 8, g.cy + 4, w - 16, 10, K.white, false, x, g.cy - 11, w, 22)
            else
                local s = v ~= '' and v or str(r.placeholder) or ''
                text(fitText(s, 10, w - 16), x + 8, g.cy + 4, 10, v ~= '' and K.text or K.low)
            end
        end
        function DRAW.label(r, g)
            local id, c = 'la' .. r.uid, r.color and str(r.color) or K.mid
            if F.editing(id) then
                F.fieldBox(g.L - 6, g.Y + 4, g.R - g.L + 12, 22, 1)
                F.drawEdit(g.L, g.Y + 19, g.R - g.L, 12, K.white, false, g.L - 6, g.Y + 4, g.R - g.L + 12, 22)
                return
            end
            local hv = r.edit and hot(g.L - 6, g.Y + 4, g.R - g.L + 12, 22)
            local e = r.edit and tween('fd' .. r.uid, hv and 1 or 0, T.hover, E.outQuad) or 0
            F.hoverBox(g.L - 6, g.Y + 4, g.R - g.L + 12, 22, T.rField, e)
            for i, l in ipairs(r.edit and {fitText(str(r.text), 12, F.cw - 30)}
                or wrapOf(r, str(r.text))) do
                liveText(id .. i, l, g.L, g.Y + 19 + 15 * (i - 1), 12, mixc(c, K.text, e))
            end
            say(hot(g.x + 9, g.y, F.cw - 19, g.h), r.tip or (r.edit and 'Click to change this text.'))
            if press(hv) then
                F.startEdit(id, str(r.text), {all = true, max = r.max or 40, ok = function(t)
                    if t ~= '' then r.text = t end
                    ui.values[r.id] = r.text
                    save()
                    if r.change then F.try(r.change, r.text, r) end
                end})
            end
        end
        function F.push(r, key)
            if not r.click then return end
            if r.confirm then
                ui:ask({title = str(r.text), text = r.confirm, yes = r.yes, danger = r.danger, ok = function()
                    F.try(r.click, r, key)
                end})
            else
                F.try(r.click, r, key)
            end
        end
        function DRAW.button(r, g)
            if F.drawButton(r.uid, g.L, g.Y + 4, g.R - g.L, 28, str(r.text)) then F.push(r) end
            say(hot(g.L, g.Y + 4, g.R - g.L, 28), r.tip)
        end
        function DRAW.section(r, g)
            local t = fitText(str(r.text) or '', 10, F.cw - 41)
            text(t, g.L, floor(g.y + .8) + 21, 10, K.low)
            local a = g.L + tw(t, 10) + 11
            fill(a, floor(g.y) + 17, g.R - a, 1, 0, K.line)
        end
        function DRAW.keys(r, g)
            local stop = label(r, g, mixc(K.mid, K.lift, hov(r.uid, g.hv)), g.R - F.extrasW(r))
            textR('None', g.R, g.ty, 10, K.low, #ui.keys[r.id] == 0 and 1 or 0)
            F.extras(r, g.R, g.cy, stop)
            say(g.hv and not tip, r.tip)
        end
        function DRAW.colors(r, g)
            local stop = label(r, g, mixc(K.mid, K.lift, hov(r.uid, g.hv)), g.R - F.extrasW(r))
            F.extras(r, g.R, g.cy, stop)
            say(g.hv and not tip, r.tip)
        end
        function DRAW.space() end
        -- two knobs on one bar; the nearer one follows the mouse
        function DRAW.range(r, g)
            local v, id = r:get(), 'sl' .. r.uid
            local ty, cy, w, span = g.Y + 20, g.Y + 34, g.R - g.L, max(1e-9, r.max - r.min)
            local tx = (r.format and shown(r, v[1]) or num(v[1], r.decimals)) .. ' - ' .. shown(r, v[2])
            local tW = tw(tx, 12)
            label(r, g, mixc(K.mid, K.lift, hov(r.uid, g.hv)), g.R - tW - 14, ty)
            local h, a = hot(g.L - 6, cy - 9, w + 12, 18), an('rg' .. r.uid)
            local q = clamp((mx() - g.L) / w)
            if press(h) then
                cap = id
                local d0, d1 = abs(q - (v[1] - r.min) / span), abs(q - (v[2] - r.min) / span)
                a.i = (d0 < d1 or d0 == d1 and q < (v[1] - r.min) / span) and 1 or 2
            end
            local drag = cap == id
            if drag then
                local n = r.min + span * q
                local z = {v[1], v[2]}
                z[a.i or 1] = n
                if z[1] > z[2] then
                    a.i = 3 - (a.i or 1)
                    z = {z[2], z[1]}
                end
                r:set(z)
                v = r:get()
            end
            local near = h and (abs(q - (v[1] - r.min) / span) <= abs(q - (v[2] - r.min) / span) and 1 or 2)
            local f0, f1 = expo('sk' .. r.uid, clamp((v[1] - r.min) / span), T.knobK),
                expo('sq' .. r.uid, clamp((v[2] - r.min) / span), T.knobK)
            fill(g.L, cy - 2, w, 4, 2, K.track)
            fill(g.L + w * f0, cy - 2, max(1, w * (f1 - f0)), 4, 2, acc)
            for i, f in ipairs({f0, f1}) do
                local e = tween('sh' .. r.uid .. i, ((drag and a.i == i) or (not drag and near == i)) and 1 or 0,
                    T.hover, E.outQuad)
                disc(g.L + w * f, cy, 5 + 5 * e, acc, .28 * e)
                disc(g.L + w * f, cy, 5 + e, K.knob)
            end
            local ed_, nh = 'nu' .. r.uid, hot(g.R - tW - 6, ty - 15, tW + 10, 20)
            if F.editing(ed_) then
                F.fieldBox(g.R - 91, ty - 15, 96, 20, 1)
                F.drawEdit(g.R - 86, ty, 86, 12, K.white, true, g.R - 91, ty - 15, 96, 20)
                return
            end
            F.hoverBox(g.R - tW - 6, ty - 15, tW + 11, 20, T.rField,
                tween('nh' .. r.uid, nh and 1 or 0, T.hover, E.outQuad))
            textR(tx, g.R, ty, 12, drag and acc or mixc(K.val, nh and K.text or K.dim, hov(r.uid .. 'v', g.hv)))
            say(g.hv, r.tip)
            say(nh, 'Click to type both numbers, like 10 - 50.')
            if press(nh) then
                F.startEdit(ed_, num(v[1], r.decimals) .. ' - ' .. num(v[2], r.decimals),
                    {all = true, max = 20, filter = '[%-0-9., ]', ok = function(t)
                    local p, q = t:match('^%s*(%-?[%d.]+)%s*,%s*(%-?[%d.]+)%s*$')
                    if p then t = p .. ' ' .. q end
                    t = t:gsub(',', '.')
                    local lo, hi = t:match('^%s*(%-?[%d.]+)%s*%-?%s+(%-?[%d.]+)')
                    if not lo then lo, hi = t:match('^%s*(%-?[%d.]+)%s*%-%s*(%-?[%d.]+)') end
                    lo, hi = tonumber(lo), tonumber(hi)
                    if lo and hi then r:set({lo, hi}) end
                end})
            end
        end
        -- a field with a knob: two values at once
        function DRAW.pad(r, g)
            local v, id, span = r:get(), 'sl' .. r.uid, max(1e-9, r.max - r.min)
            local y, w, h = g.Y + 28, g.R - g.L, F.tall(r)
            label(r, g, mixc(K.mid, K.lift, hov(r.uid, g.hv)), g.R - 90, g.Y + 20)
            textR(shown(r, v[1]) .. ', ' .. shown(r, v[2]), g.R, g.Y + 20, 12, cap == id and acc or K.val)
            local hv = hot(g.L, y, w, h)
            if press(hv) then
                if M.dbl then r:set(copy(r.first)) else cap = id end
            end
            if cap == id then
                r:set({r.min + span * clamp((mx() - g.L - 8) / (w - 16)),
                    r.max - span * clamp((my() - y - 8) / (h - 16))})
                v = r:get()
            end
            F.fieldBox(g.L, y, w, h, tween('fd' .. r.uid, (hv or cap == id) and 1 or 0, T.hover, E.outQuad))
            for i = 1, 7 do fill(g.L + floor(w * i / 8), y + 1, 1, h - 2, 0, K.white, i == 4 and .07 or .025) end
            for i = 1, 3 do fill(g.L + 1, y + floor(h * i / 4), w - 2, 1, 0, K.white, i == 2 and .07 or .025) end
            local px_, py = g.L + 8 + (w - 16) * expo('sk' .. r.uid, clamp((v[1] - r.min) / span), T.knobK),
                y + 8 + (h - 16) * (1 - expo('sq' .. r.uid, clamp((v[2] - r.min) / span), T.knobK))
            local e = tween('sh' .. r.uid, (hv or cap == id) and 1 or 0, T.hover, E.outQuad)
            fill(px_ - .5, y + 1, 1, h - 2, 0, acc, .18 + .2 * e)
            fill(g.L + 1, py - .5, w - 2, 1, 0, acc, .18 + .2 * e)
            disc(px_, py, 6 + 6 * e, acc, .28 * e)
            disc(px_, py, 5 + e, K.knob)
            say(hv, r.tip or 'Drag it. Double-click: back to the start.')
        end
        -- the aim curve and anything like it: a smooth line from corner to corner that goes through the ball
        function F.curve(v, x)
            x = clamp(x)
            local bx, by = v[1], v[2]
            if bx == by then return x end
            local d1, d2, q = by / bx, (1 - by) / (1 - bx), 1 - bx
            local a, b = 2 * q + bx, q + 2 * bx
            local m = (a + b) / (a / d1 + b / d2)
            local m0, m1 = clamp((2 * bx + q) * d1 - bx * d2, .25 * d1, 3 * d1),
                clamp((2 * q + bx) * d2 - q * d1, 0, 3 * d2)
            local x0, h, y0, y1, s0, s1 = 0, bx, 0, by, m0, m
            if x > bx then x0, h, y0, y1, s0, s1 = bx, q, by, 1, m, m1 end
            local t = (x - x0) / h
            local t2, t3 = t * t, t * t * t
            return clamp((2 * t3 - 3 * t2 + 1) * y0 + (t3 - 2 * t2 + t) * h * s0 + (3 * t2 - 2 * t3) * y1 + (t3 - t2) * h * s1)
        end
        function DRAW.curve(r, g)
            local v, id = r:get(), 'sl' .. r.uid
            local X, Y, w, h = g.L, g.Y + 28, g.R - g.L, F.tall(r)
            local CN, DN = w > 300 and 64 or 40, w > 300 and 28 or 14
            local P = 9
            local x0, y0, iw, ih = X + P, Y + h - P, w - 2 * P, h - 2 * P
            local cu = 0
            for i, q in ipairs(r.presets) do
                if abs(q[2] - v[1]) < .006 and abs(q[3] - v[2]) < .006 then cu = i end
            end
            label(r, g, mixc(K.mid, K.lift, hov(r.uid, g.hv)), g.R - 80, g.Y + 20)
            textR(cu > 0 and r.presets[cu][1] or 'Your own', g.R, g.Y + 20, 10, cap == id and acc or K.val)
            local hv, a = hot(X, Y, w, h), an('cvg' .. r.uid)
            local bx, by = x0 + iw * v[1], y0 - ih * v[2]
            if press(hv) then
                if M.dbl then
                    r:set({.5, .5})
                else
                    cap = id
                    local near = (mx() - bx)^2 + (my() - by)^2 < 196
                    a.x = near and mx() - bx or 0
                    a.y = near and my() - by or 0
                end
            end
            -- close to straight snaps to straight
            if cap == id then
                local nx, ny = (mx() - a.x - x0) / iw, (y0 - my() + a.y) / ih
                if abs(nx - ny) < .03 then
                    local q = round((nx + ny) * 50) / 100
                    nx = q
                    ny = q
                end
                r:set({nx, ny})
                v = r:get()
            end
            local on = hv or cap == id
            local e, sv = tween('sh' .. r.uid, on and 1 or 0, T.hover, E.outQuad),
                {expo('sk' .. r.uid, v[1], T.knobK), expo('sq' .. r.uid, v[2], T.knobK)}
            bx, by = x0 + iw * sv[1], y0 - ih * sv[2]
            F.fieldBox(X, Y, w, h, tween('fd' .. r.uid, on and 1 or 0, T.hover, E.outQuad))
            for i = 1, 3 do
                fill(X + floor(w * i / 4), Y + 1, 1, h - 2, 0, K.white, .03)
                fill(X + 1, Y + floor(h * i / 4), w - 2, 1, 0, K.white, .03)
            end
            for i = 0, DN - 1 do
                line(x0 + iw * (i + .15) / DN, y0 - ih * (i + .15) / DN, x0 + iw * (i + .6) / DN,
                    y0 - ih * (i + .6) / DN, K.white, .09, 1)
            end
            text(r.names[1], X + 9, Y + 16, 10, K.low, .9)
            textR(r.names[2], X + w - 9, Y + h - 8, 10, K.low, .9)
            local ys = {}
            for i = 0, CN do ys[i] = y0 - ih * F.curve(sv, i / CN) end
            local function cx(i) return x0 + iw * i / CN end
            for i = 0, CN - 1 do
                quad(cx(i), ys[i], cx(i + 1), ys[i + 1], cx(i + 1), y0, cx(i), y0, acc, .05 + .09 * (i / CN))
            end
            for i = 0, CN - 1 do line(cx(i), ys[i], cx(i + 1), ys[i + 1], acc, .10 + .06 * e, 6) end
            for i = 0, CN - 1 do line(cx(i), ys[i], cx(i + 1), ys[i + 1], mixc(acc, K.white, .12 * e), 1, 2) end
            fill(bx - .5, by, 1, max(0, y0 - by), 0, acc, .22 * e)
            fill(x0, by - .5, max(0, bx - x0), 1, 0, acc, .22 * e)
            disc(bx, by, 9 + 4 * e, acc, .12 + .10 * e)
            disc(bx, by, 6.5 + e, mixc(K.bg, acc, .55))
            disc(bx, by, 4.6 + e, K.knob)
            -- where the value is right now, if live() knows it
            local lv = r.live and tonumber(F.try(r.live))
            local z = tween('cvl' .. r.uid, lv and 1 or 0, 180)
            if lv then a.lv = clamp(lv) end
            local q = expo('cvp' .. r.uid, a.lv or 0, 20)
            local lx, ly = x0 + iw * q, y0 - ih * F.curve(sv, q)
            fill(lx - .5, ly, 1, max(0, y0 - ly), 0, K.white, .25 * z)
            ring(lx, ly, 5, K.white, .8 * z, 1.5)
            disc(lx, ly, 2.4, K.white, z)
            F.segments('cp' .. r.uid, X, Y + h + 6, w, 22, r.picks, cu, function(i)
                r:set({r.presets[i][2], r.presets[i][3]})
            end)
            say(hv, r.tip or 'Drag the ball to bend the line. Double-click: straight.')
        end
        function DRAW.progress(r, g)
            local v = clamp(tonumber(r:get()) or 0)
            local t = r.format and shown(r, v) or round(v * 100) .. '%'
            label(r, g, mixc(K.mid, K.lift, hov(r.uid, g.hv)), g.x + 107)
            fill(g.x + 116, g.cy - 2, F.cw - 184, 4, 2, K.track)
            fill(g.x + 116, g.cy - 2, max(.01, (F.cw - 184) * expo('sk' .. r.uid, v, 10)), 4, 2,
                r.color and str(r.color) or acc, v > 0 and 1 or 0)
            textR(t, g.R, g.ty, 12, K.val)
            say(g.hv, r.tip)
        end
        function DRAW.graph(r, g)
            local s = an('gr' .. r.uid)
            local v = F.sample(s, r.read, r.every)
            label(r, g, mixc(K.mid, K.lift, hov(r.uid, g.hv)), g.R - 70, g.Y + 20)
            textR(r.format and shown(r, v) or shown(r, v), g.R, g.Y + 20, 12, K.dim)
            F.fieldBox(g.L, g.Y + 28, g.R - g.L, F.tall(r) - 6, 0)
            F.plot('gr' .. r.uid, s, g.L + 1, g.Y + 30, g.R - g.L - 2, F.tall(r) - 10,
                r.color and str(r.color) or acc, r.min, r.max)
            say(g.hv, r.tip)
        end
        -- a broken drawing is switched off
        function DRAW.custom(r, g)
            local ok, e = pcall(r.draw, g.x, g.Y, F.cw, g.h, r)
            if not ok then
                r.off = true
                assert(false, e)
            end
        end
        function DRAW.tabs(r, g)
            local cu, a = clamp(r:get(), 1, #r.options), an('ts' .. r.uid)
            F.segments('tb' .. r.uid, g.L, g.Y + 4, g.R - g.L, 24, r.options, cu, function(i) r:set(i) end, r.tip)
            if a.cur == nil then a.cur = cu end
            if a.cur ~= cu then
                a.dir = cu > a.cur and 1 or -1
                a.cur = cu
                jump('tf' .. r.uid, 0)
            end
            local f = tween('tf' .. r.uid, 1, T.swap)
            pushClip(g.x + 1, g.y + 33, F.cw - 2, r.bodyH or 0)
            pushA(f)
            pushO(round((1 - f) * 14 * (a.dir or 0)), 0)
            drawRows(r.pages[cu].rows, g.x, g.y + 33)
            popO()
            popA()
            popClip()
        end
        -- rows with a faint band under the cursor
        local BAND = {toggle = 1, slider = 1, textbox = 1, keys = 1, colors = 1, range = 1, progress = 1}
        -- rows with settings behind a right-click
        local HAND = {toggle = 1, dropdown = 1, keys = 1, colors = 1, slider = 1, range = 1, pad = 1, curve = 1,
            progress = 1}
        -- a field's own height, and what a card with fill has left for it (see F.stretch)
        function F.tall(r) return r.h + (r.more or 0) end
        -- wrapped label lines, cached per row so rowH does not re-wrap every frame
        local function wrapOf(r, t)
            local cw = F.cw - 30
            if r._wl and r._wt == t and r._ww == cw then return r._wl end
            local l = wrap(t, cw, 12)
            r._wt, r._ww, r._wl = t, cw, l
            return l
        end
        -- the height a row wants, without the 1 px gap
        local function rowH(r)
            local k = r.k
            if k == 'dropdown' then
                return 40
            elseif k == 'section' then
                return 26
            elseif k == 'range' then
                return 46
            elseif k == 'pad' or k == 'graph' then
                return (k == 'pad' and 36 or 30) + F.tall(r)
            elseif k == 'curve' then
                return 66 + F.tall(r)
            elseif k == 'space' or k == 'custom' then
                return str(r.h)
            elseif k == 'button' then
                return 36
            elseif k == 'label' then
                return 28 + 15 * (r.edit and 0 or #wrapOf(r, str(r.text)) - 1)
            elseif k == 'tabs' then
                return 32 + (r.bodyH or 0)
            elseif k == 'group' then
                return rowsH(r.rows) - 1
            end
            return 32
        end
        rowsH = function(rows)
            local s = 0
            for _, r in ipairs(rows) do s = s + (rowH(r) + 1) * r.e end
            return s
        end
        -- rows open fast and settle, and close slowly at first
        stepRows = function(rows)
            for _, r in ipairs(rows) do
                local on = not r.off and F.whenVal(r)
                r.e = tween(r._idre or ('re' .. r.uid), on and 1 or 0, on and T.open or T.close,
                    on and E.outCubic or E.inOutCubic)
                if r.rows then stepRows(r.rows) end
                if r.pages then
                    for _, p in ipairs(r.pages) do stepRows(p.rows) end
                    r.bodyH = expo('bh' .. r.uid, rowsH(r.pages[clamp(r:get(), 1, #r.pages)].rows), T.cardK)
                end
            end
        end
        -- x = card left; text at x+15, controls end at x+F.cw-15
        drawRows = function(list, x, y)
            for _, r in ipairs(list) do
                local e, h = r.e, rowH(r)
                local full = (h + 1) * e
                r.at = y
                local Y = y * sc + gy
                if e > .002 and Y <= clip[4] and Y + full * sc >= clip[2] then
                    if e < 1 then
                        pushClip(x + 1, y, F.cw - 2, full)
                        pushA(e * e)
                    end
                    if r.rows then
                        drawRows(r.rows, x, y)
                    else
                        local hh = r.k == 'tabs' and 32 or h
                        local hv = cap == 'sl' .. r.uid or hot(x + 9, y, F.cw - 19, hh)
                        local why = F.locked(r)
                        if why then
                            say(hv, type(why) == 'string' and why or 'Locked.')
                            press(hv)
                            hv = false
                        end
                        local g = {x = x, L = x + 15, R = x + F.cw - 15, lx = x + 15 + 12 * (r.indent or 0), y = y,
                            Y = round(y), h = h, cy = y + hh / 2, ty = floor(y + .62) + hh / 2 + 5, hv = hv}
                        begin(r._idr or ('r' .. r.uid), F.rowZ or ROWZ)
                        if why then
                            ghost = ghost + 1
                            pushA(.4)
                        end
                        if BAND[r.k] then
                            fill(x + 9, g.cy - hh / 2, F.cw - 19, hh, T.rItem, K.band, hov(r.uid .. 'b', hv))
                        end
                        local f = an(r._idfl or ('fl' .. r.uid))
                        f.t = max(0, (f.t or 0) - dt)
                        fill(x + 9, g.cy - hh / 2, F.cw - 19, hh, T.rItem, acc, .22 * clamp(f.t))
                        if HAND[r.k] and (r.k ~= 'progress' or ui.pinned) and rpress(hv) or F.openFor == r and not why
                            and not F.seeking() then
                            local sub = F.openFor == r
                            F.openFor = nil
                            local o = PO.row.open
                            if not (sub and o and o.r == r and o.sub) then openRow(r, g.R, g.cy, sub) end
                        end
                        DRAW[r.k](r, g)
                        if why then
                            ghost = ghost - 1
                            popA()
                        end
                        finish()
                    end
                    if e < 1 then
                        popA()
                        popClip()
                    end
                end
                y = y + full
            end
            return y
        end
    end

    ---- 8 CARDS AND PAGES ---------------------------------------------------------
    -- first card's top; height of a card that fills the column; the menu size (moved by the grip in section 12)
    local TOP, ROOM, menuW, menuH = 81, 468, 820, 570

    -- a row that should scroll into view and flash
    local seek = nil
    function F.seeking() return seek ~= nil end
    local Card = {}
    Card.__index = function(_, k) return rawget(Card, k) or Rows[k] end

    -- fold() swaps, fold(true) folds, fold(false) opens
    function Card:fold(on)
        if on == nil then on = self.open end
        self.open = not on
        save()
        return self
    end

    function Card:setTitle(t)
        self.title = t
        return self
    end

    function Card:list()
        if self.tab then return self.tab[self.cur].rows end
        return self.rows
    end

    function F.newCard(page, o)
        local c = setmetatable(assign(F.newRows(nil), {side = 'left'}, o), Card)
        c.tabs = nil
        c.page = page
        c.card = c
        local base = page.id .. '_' .. F.slug(o.title or concat(o.tabs or {}, '_'))
        local id, i = base, 2
        for _ = 1, #page.cards do
            for _, q in ipairs(page.cards) do
                if q.id == id then
                    id = base .. i
                    i = i + 1
                end
            end
        end
        c.id = id
        c.open = o.open ~= false
        if saved.folds and saved.folds[id] ~= nil then c.open = not saved.folds[id] end
        if o.tabs then
            c.names = o.tabs
            c.tab = {}
            for j = 1, #o.tabs do
                c.tab[j] = F.newRows(c, {function() c.cur = j end})
            end
            local v = saved.tabs and saved.tabs[id]
            c.cur = v and c.tab[v] and v or 1
        end
        return c
    end

    -- an arrow turned by q: 1 points down (open), 0 points right (folded)
    function F.arrow(cx, cy, q, c)
        local a = (q - 1) * math.pi / 2
        local s, k = sin(a), cos(a)
        local function p(x, y) return cx + x * k - y * s, cy + x * s + y * k end
        local x0, y0 = p(-3.5, -1.6)
        local x1, y1 = p(0, 1.8)
        local x2, y2 = p(3.5, -1.6)
        line(x0, y0, x1, y1, c, 1, 1.5)
        line(x1, y1, x2, y2, c, 1, 1.5)
    end

    -- Matcha cannot read the mouse wheel, so everything that scrolls has a bar to drag. The arrow and Page keys work too, and holding the wheel button while moving
    function F.scrollBar(id, x, y, h, seenH, allH, v)
        local over = max(0, allH - seenH)
        if over <= 0 then
            fill(x, y, 4, h, 2, K.track, 0)
            fill(x, y, 4, h, 2, K.val, 0)
            return 0
        end
        v = clamp(v, 0, over)
        local th = max(18, h * seenH / allH)
        local ty = y + (h - th) * v / over
        local hv, a = hot(x - 4, y, 12, h), an('sb' .. id)
        local e = tween('sbe' .. id, (hv or cap == id) and 1 or 0, T.hover)
        if press(hv) then
            cap = id
            a.grab = (my() >= ty and my() < ty + th) and my() - ty or th / 2
        end
        if cap == id then
            v = clamp((my() - a.grab - y) / max(1, h - th)) * over
            ty = y + (h - th) * v / over
        end
        say(hv, 'Drag this, or hold the wheel button and move.')
        fill(x, y, 4, h, 2, K.track)
        fill(x, ty, 4, th, 2, mixc(K.val, acc, e))
        return v
    end

    -- how far down in rows the row it stands, also when it is out of view
    function F.rowAt(rows, it, y)
        for _, r in ipairs(rows) do
            if r == it then return y end
            local k = r.rows or (r.pages and r.pages[clamp(r:get(), 1, #r.pages)].rows)
            if k then
                local q = F.rowAt(k, it, y + (r.pages and 33 or 0))
                if q then return q end
            end
            y = y + (rowsH({r}))
        end
    end

    -- scrolling moves the rows away from an open popup, so the small popups close
    function F.closeSmall()
        if not (PO.row.open or PO.list.open or PO.pick.open) then return end
        F.stopEdit(true)
        for _, q in ipairs({'row', 'list', 'pick'}) do F.closePopup(q) end
    end

    -- shares the free height of a wide card with fill among its rows with fill (curve, pad, graph)
    function F.stretch(c, list, room)
        local n = 0
        for _, r in ipairs(list) do
            r.more = nil
            if r.fill and r.h and r.e > .5 then n = n + 1 end
        end
        local free = c.fill and room - (30 + max(12, rowsH(list) - 1)) or 0
        if n > 0 and free > 0 then
            for _, r in ipairs(list) do
                if r.fill and r.h and r.e > .5 then r.more = free / n end
            end
        end
    end

    function F.drawCard(c, x, y, room, z)
        local id, cw, wide = c.id, F.cw, c.side == 'wide'
        local fills = c.fill and not wide
        if c.tab then
            for _, t in ipairs(c.tab) do stepRows(t.rows) end
        else
            stepRows(c.rows)
        end
        local list = c:list()
        if wide then F.stretch(c, list, room or 0) end
        local inner = rowsH(list)
        local fullH = (fills or c.body) and ROOM or 30 + max(12, inner - 1)
        if wide and c.fill then fullH = max(fullH, room or 0) end
        local h = expo('ch' .. id, c.open and fullH or 30, T.cardK)
        if wide and c.fill and c.open then h = min(h, fullH) end
        h = round(h)
        c.rect, c.w, c.lastH = {x, y, cw, h}, cw, h
        begin('c' .. id, z or 200)
        panel(x, y, cw, h, T.rBox, K.bg, K.line)
        local hc = hot(x + cw - 28, y, 28, 30)
        local e = expo('hd' .. id, hot(x, y, cw - 28, 30) and 1 or 0, 17)
        local q, turn = expo('hc' .. id, hc and 1 or e > .5 and .54 or 0, 12),
            expo('ca' .. id, c.open and 1 or 0, T.cardK)
        fill(x + 1, y + 1, cw - 2, min(29, h - 2), T.rBox - 1, K.white, .0196 * e)
        if c.tab then
            local tx, pos, nn = x + 12, {}, #c.names
            local function sum(most)
                local s = 0
                for _, t in ipairs(c.names) do s = s + min(most, tw(str(t), 12)) end
                return s
            end
            local gap, most = clamp((cw - 43 - sum(1e9)) / max(1, nn - 1), 8, 18), cw - 43
            while most > 20 and sum(most) + gap * (nn - 1) > cw - 43 do most = most - 1 end
            for i, q in ipairs(c.names) do
                q = str(q)
                local t = fitText(q, 12, most)
                local w = tw(t, 12)
                local hv, on = hot(tx - min(6, gap / 2), y, w + min(12, gap), 30), i == c.cur
                pos[i] = {tx, w}
                say(hv and t ~= q, q)
                text(t, tx, y + 20, 12, mixc(K.low, K.text, tween('ht' .. id .. i, on and 1 or hv and .55 or 0,
                    T.hover, E.outQuad)))
                if press(hv) then
                    c.open = true
                    if not on then
                        an('hx' .. id).dir = i > c.cur and 1 or -1
                        c.cur = i
                        jump('hf' .. id, 0)
                        an('sc' .. id).v = 0
                    end
                    save()
                end
                tx = tx + w + gap
            end
            -- the underline is animated relative to the card's own left edge, so while the card is dragged
            -- it moves with it instead of sliding after it. Switching tabs still slides it into place
            local p = pos[c.cur] or pos[1]
            local ux, uw = expo('hu' .. id, p[1] - x, 18), expo('hw' .. id, p[2], 18)
            fill(round(x + ux), y + 29, round(uw), 2, 0, acc, clamp((h - 30) / 10))
            list = c:list()
        else
            liveText('ct' .. id, fitText(str(c.title) or '', 12, cw - 55), x + 12, y + 20, 12, K.text)
        end
        local gh = hot(x + cw - 46, y, 18, 30)
        local ge = tween('gd' .. id, (gh or (cap == 'cd' and an('cd').c == c)) and 1 or 0, T.hover)
        local gc = mixc(mixc(K.dots, K.text, e), K.text, ge)
        for i = 0, 5 do fill(x + cw - 38 + (i % 2) * 4, y + 10 + floor(i / 2) * 4, 2, 2, 0, gc, 1) end
        say(gh, 'Drag to move.')
        if press(gh) then
            local st = an('cd')
            st.c = c
            st.ox = mx() - x
            st.oy = my() - y
            cap = 'cd'
        end
        F.arrow(x + cw - 15.5, y + 15.5, turn, mixc(K.icon, K.text, q))
        if press(hc) then c:fold() end
        say(hc, c.open and 'Fold this card.' or 'Open this card.')
        fill(x + 1, y + 30, cw - 2, 1, 0, K.line, clamp((h - 30) / 12))
        if h > 31 then
            pushClip(x + 1, y + (c.tab and 31 or 30), cw - 2, h - 31)
            local s = an('sc' .. id)
            local over = fills and max(0, round(inner - (ROOM - 30) + 5)) or 0
            s.v = clamp(s.v or 0, 0, over)
            local was = s.v
            if over > 0 and M.wheel ~= 0 and hot(x, y, cw, h) then
                s.v = clamp(s.v + M.wheel, 0, over)
                if s.v ~= was then M.wheel = 0 end
            end
            if fills then
                s.v = F.scrollBar(id, x + cw - 7, y + 36, h - 42, ROOM - 30, over > 0 and ROOM - 30 + over or 0, s.v)
            end
            if s.v ~= was then F.closeSmall() end
            local v = round(expo('sv' .. id, s.v, 26))
            local f = c.tab and tween('hf' .. id, 1, T.swap) or 1
            pushA(f)
            pushO(round((1 - f) * 14 * (an('hx' .. id).dir or 0)), 0)
            drawRows(list, x, y + 30 - v)
            popO()
            popA()
            if seek and seek.home.card == c then
                local t, o = F.rowAt(list, seek, 0) or 0, an('co' .. c.page.id .. (c.page.wide and 'all' or c.side))
                if over > 0 then s.v = clamp(t - 160, 0, over) end
                o.v = max(0, y + (o.off or 0) - TOP + 30 + t - s.v - 160)
                an('fl' .. seek.uid).t = 1.6
                F.seekT = F.seekT - dt
                if F.seekT <= 0 or M.wheel ~= 0 then seek = nil end
            end
            if c.body then c.body(x, y) end
            popClip()
        end
        finish()
        return h
    end
    local Page = {}
    Page.__index = Page

    function Page:card(o)
        local c = F.newCard(self, o or {})
        insert(self.cards, c)
        if c.side == 'wide' then self.wide = true end
        return c
    end

    -- cards stand in two columns; a column that is too long scrolls. Cards with side='wide' stand below both columns, and then the whole page scrolls as one
    local COL = {left = {221, 279}, right = {520, 279}, wide = {221, 578}}
    -- keeps the columns and the room of the cards in step with the menu size
    function F.layout()
        local cw = max(279, floor((menuW - 262) / 2))
        COL.left[1], COL.left[2] = 221, cw
        COL.right[1], COL.right[2] = 221 + cw + 20, cw
        COL.wide[1], COL.wide[2] = 221, max(279, menuW - 221 - 21)
        ROOM = max(120, menuH - 102)
    end
    F.layout()

    function F.drawPage(p, each)
        local ord = saved.order and saved.order[p.id]
        if ord and not p.ordered then
            p.ordered = true
            local pos, sd, idx = {}, {}, {}
            for i, o in ipairs(ord) do
                if type(o) == 'table' and o.id then
                    pos[o.id] = i
                    sd[o.id] = o.side
                end
            end
            for i, q in ipairs(p.cards) do idx[q.id] = i end
            for _, q in ipairs(p.cards) do
                if sd[q.id] == 'left' or sd[q.id] == 'right' or (sd[q.id] == 'wide' and p.wide) then
                    q.side = sd[q.id]
                end
            end
            table.sort(p.cards, function(a, b)
                local pa, pb = pos[a.id], pos[b.id]
                if pa and pb then return pa < pb end
                if pa then return true end
                if pb then return false end
                return (idx[a.id] or 0) < (idx[b.id] or 0)
            end)
        end
        local k, all, low, off = 0, p.wide, TOP, {}
        for _, side in ipairs({'left', 'right'}) do
            local key = all and 'all' or side
            local s, mine = an('co' .. p.id .. key), not all or side == 'right'
            local over = mine and max(0, (s.h or 0) - ROOM - 7) or 0
            if mine then s.v = clamp(s.v or 0, 0, over) end
            local was = s.v
            begin('col' .. side, 190)
            local v = F.scrollBar('col' .. side, COL[side][1] + COL[side][2] + 4, TOP, ROOM, ROOM, over > 0 and ROOM + over or 0,
                mine and s.v or 0)
            finish()
            if mine then
                s.v = v
                if v ~= was then F.closeSmall() end
                s.off = round(expo('cv' .. p.id .. key, v, 24))
                s.over = over
            end
        end
        for _, side in ipairs({'left', 'right', 'wide'}) do
            if side ~= 'wide' or all then
                local x, w = COL[side][1], COL[side][2]
                local s = an('co' .. p.id .. (all and 'all' or side))
                local over, y = s.over, side == 'wide' and low or TOP
                pushClip(x - 1, over > 0 and 61 or -50, w + 2, over > 0 and (ROOM + 40) or 900)
                F.cw = w
                for _, c in ipairs(p.cards) do
                    if c.side == side then
                        if cap == 'cd' and an('cd').c == c and c.fx then
                            -- the card floats under the cursor and leaves no gap behind
                        else
                            each(k, function()
                                local ax, ay = expo('cx' .. c.id, x, 16), expo('cy' .. c.id, y, 16)
                                s[c.id] = F.drawCard(c, ax, ay - s.off, TOP + ROOM - y)
                            end)
                            k = k + 1
                            y = y + (s[c.id] or 30) + 12
                        end
                    end
                end
                F.cw = 279
                popClip()
                low = max(low, y)
                if side == 'wide' then s.h = low - 12 - TOP elseif not all then s.h = y - 12 - TOP end
                -- after the cards: a card that scrolls itself goes first
                if over > 0 and M.wheel ~= 0 and (not all or side == 'wide')
                    and hot(all and 221 or x, 61, all and COL.wide[2] or w, ROOM + 40) then
                    s.v = clamp(s.v + M.wheel, 0, over)
                    M.wheel = 0
                    F.closeSmall()
                end
            end
        end
        if cap == 'cd' then
            local dc = an('cd').c
            if dc and dc.fx and dc.page == p then
                local keepCw, keepZ, keepR = F.cw, F.rowZ, ROWZ
                F.cw = dc.w or 279
                -- the dragged card sits above every column, card, row and preview of the page (the preview reaches
                -- about 650), its own rows and preview above its own panel, and all of it below the popups (1000).
                -- The clip keeps it inside the page area, so it is cut off at the edge of the menu instead of leaving it
                F.rowZ = 700
                ROWZ = 700
                pushClip(201, 61, menuW - 201, menuH - 61)
                F.drawCard(dc, dc.fx, dc.fy, 500, 680)
                popClip()
                F.cw, F.rowZ, ROWZ = keepCw, keepZ, keepR
            end
        end
    end
    -- dragging a card by its dots: it follows the cursor and snaps into the nearest column when dropped
    function F.snapCard(c)
        local p = c.page
        local fx, fy = c.fx, c.fy
        c.fx, c.fy = nil, nil
        if not p or not fx then return end
        -- the card glides from where it was dropped to its new place
        jump('cx' .. c.id, fx)
        jump('cy' .. c.id, fy)
        local w, h = c.w or 279, c.lastH or 30
        local side = c.side == 'wide' and 'wide'
            or ((fx + w / 2) < (COL.left[1] + COL.left[2] + COL.right[1]) / 2 and 'left' or 'right')
        local cards = p.cards
        local i = index(cards, c)
        if i then remove(cards, i) end
        c.side = side
        local cy, before = fy + h / 2, nil
        for _, q in ipairs(cards) do
            if q.side == side and q.rect and q.rect[2] + q.rect[4] / 2 > cy then
                before = q
                break
            end
        end
        if before then
            insert(cards, index(cards, before), c)
        else
            local j = 0
            for n, q in ipairs(cards) do
                if q.side == side then j = n end
            end
            insert(cards, j + 1, c)
        end
        local ord = {}
        for _, q in ipairs(cards) do insert(ord, {id = q.id, side = q.side}) end
        saved.order = saved.order or {}
        saved.order[p.id] = ord
    end
    local shownPage, pageT, leaving = nil, 1e9, 0

    function F.drawPages()
        local cu = ui.page
        if not cu then return end
        if not shownPage then shownPage = cu end
        if shownPage ~= cu then
            leaving = leaving + dt * 1000
            local t = clamp(leaving / T.pageOut)
            if t >= 1 then
                shownPage = cu
                pageT = 0
                leaving = 0
            else
                local e = E.inCubic(t)
                pushA(1 - e)
                pushO(0, -round(5 * e))
                ghost = ghost + 1
                F.drawPage(shownPage, function(_, f) f() end)
                ghost = ghost - 1
                popO()
                popA()
                return
            end
        end
        pageT = pageT + dt * 1000
        F.drawPage(cu, function(i, f)
            local e = E.outQuad(clamp((pageT - i * T.pageStagger) / T.pageIn))
            if e <= 0 then ghost = ghost + 1 end
            pushA(e)
            pushO(0, round(18 * (1 - e)))
            f()
            popO()
            popA()
            if e <= 0 then ghost = ghost - 1 end
        end)
    end

    ---- 9 POPUPS ------------------------------------------------------------------
    -- PO.x.open = what is shown (nil = closed), .d = the same, kept while it fades out, .rect = where it is on the screen
    local ORDER = {'acct', 'row', 'list', 'pick', 'ask'}
    local MENUKEY, MKB = {k = 'menukey', uid = 'mk', id = 'menukey', text = 'Menu Key'}, {mode = 'toggle'}
    local listKey

    -- [popups]
    local openPopup
    do
        local OVER = {acct = {'row', 'list', 'pick'}, row = {'list', 'pick'}, list = {}, pick = {}, ask = {}}
        function F.closePopup(n)
            local p = PO[n]
            if not p.open then return end
            local o = p.open
            p.open = nil
            if n == 'ask' and not o.answered then
                o.answered = true
                if o.cancel then F.try(o.cancel) end
            end
            if n == 'list' and F.editing('search') then ed = nil end
            if n == 'row' and listen then listen = nil end
            for _, q in ipairs(OVER[n]) do
                if PO[q].open and PO[q].open.owner == n then F.closePopup(q) end
            end
        end
        -- opens below y1 or, when there is more room, above y0 (local units); x is kept on the screen
        openPopup = function(n, x, y0, y1, w, h, o)
            local s = ui.scale
            local X, A, B = x * sc + gx, y0 * sc + gy, y1 * sc + gy
            local up = not o.side and B + h * s > H - 6 and A > H - B
            F.closePopup(n)
            o.X = clamp(X, 6, max(6, W - w * s - 6))
            o.A = A
            o.B = B
            o.up = up
            o.owner = layer == LAY.acct and 'acct' or layer == LAY.row and 'row' or nil
            if o.owner == 'acct' and n == 'row' then o.owner = nil end
            PO[n].open = o
            PO[n].d = o
            return o
        end
        local PZ = {acct = 1000, row = 1200, list = 1900, pick = 2200, ask = 2500}
        local function beginPopup(n, w, h, a, slide)
            local p = PO[n]
            local d, s = p.d, ui.scale
            local Y = clamp(d.up and d.A - h * s or d.B, 6, max(6, H - h * s - 6))
            layer = LAY[n]
            pushScreen(round(d.X), round(Y) - (slide or 0), s)
            p.rect = {gx, gy, w * s, h * s}
            pushA(a)
            begin('po' .. n, PZ[n])
            shadow(0, 0, w, h, 6, 14, .5)
            panel(0, 0, w, h, T.rBox, K.bg, K.line)
        end
        local function endPopup()
            finish()
            popA()
            popO()
            layer = 0
        end
        local function slideIn(a) return floor(5.3 * (1 - a)^3 + .999) end

        ------- list: the choices of a dropdown, with search and scrolling -------
        -- o: key, options (text or {text=,sub=}), has(o), choose(o), multi, search
        local function startSearch(p)
            F.startEdit('search', p.q, {max = 40, live = function(t)
                p.q = t
                p.cur = t ~= '' and 1 or 0
                an('ls').to = 0
            end, onKey = function(k)
                return listKey(k)
            end})
        end
        openList = function(o, x, y0, y1)
            if PO.list.open and PO.list.open.key == o.key then
                F.closePopup('list')
                return
            end
            local opts, wide = {}, 0
            for i, q in ipairs(o.options) do
                opts[i] = type(q) == 'table' and q or {text = tostring(q)}
                wide = max(wide, tw(opts[i].text, 10) + (opts[i].sub and tw(opts[i].sub, 10) + 14 or 0))
            end
            local big = #opts > 6
            local w = o.w or clamp(wide + 44, 128, 300)
            o.options = opts
            o.w = w
            o.big = big
            if o.search == nil then o.search = big end
            o.q = ''
            o.cur = 0
            local p = openPopup('list', x, y0, y1, w, min(#opts, 8) * (big and 26 or 34) + 50, o)
            local at = 0
            if not o.multi then
                for i, q in ipairs(opts) do
                    if o.has(q) then
                        at = i
                        break
                    end
                end
            end
            an('ls').to = max(0, (at - 4) * (big and 26 or 34))
            an('ls').v = an('ls').to
            if at > 0 then
                o.cur = at
                o.see = true
            end
            an('lh').v = nil
            if p.search then startSearch(p) end
        end
        openOptions = function(r, x, y0, y1)
            openList({key = r.id, options = F.optList(r), multi = r.multi, search = r.search, has = function(o)
                if r.multi then return r:get()[o.text] end
                return r:get() == o.raw
            end, choose = function(o)
                if r.multi then r:pick(o.text) else r:pick(o.raw) end
            end}, x, y0, y1)
        end
        local function listShown(d)
            local q = d.q:lower():gsub('^%s+', ''):gsub('%s+$', '')
            if q == '' then return d.options end
            local v = {}
            for _, o in ipairs(d.options) do
                if (o.text .. ' ' .. (o.sub or '')):lower():find(q, 1, true) then insert(v, o) end
            end
            return v
        end
        listKey = function(k)
            local d = PO.list.open
            if not d then return false end
            local v = listShown(d)
            local n = #v
            if k == 'DOWN' or k == 'UP' then
                if n > 0 then
                    d.cur = clamp((d.cur > 0 and d.cur or d.hov or 0) + (k == 'DOWN' and 1 or -1), 1, n)
                    d.see = true
                end
                return true
            end
            if k == 'PGUP' or k == 'PGDN' then
                an('ls').to = (an('ls').to or 0) + (k == 'PGDN' and 1 or -1) * 5 * (d.big and 26 or 34)
                return true
            end
            if k == 'ENTER' or k == 'TAB' then
                local o = v[d.cur > 0 and d.cur or (d.hov or 0) > 0 and d.hov or (d.q ~= '' and 1 or 0)]
                if not d.multi and (o or d.q == '') then F.closePopup('list') end
                if o and (d.multi or not d.has(o)) then d.choose(o) end
                return true
            end
            if k == 'ESC' then
                F.closePopup('list')
                return true
            end
            return false
        end
        function F.listPopup()
            local p = PO.list
            local d, a = p.d, tween('pList', p.open and 1 or 0, T.pop, E.outQuad)
            if a <= 0 or not d then
                p.rect = nil
                return
            end
            local v, w, pitch, pad, head = listShown(d), d.w, d.big and 26 or 34, d.big and 8 or 10,
                d.search and 32 or 0
            local roomy = (d.up and d.A or H - d.B) / ui.scale - 10
            local most = clamp(floor((roomy - head - 2 * pad - 24) / pitch) + 1, 2, 8)
            local bodyH = min(max(1, d.up and #d.options or #v), most) * pitch - (pitch - 24)
            local h = round(expo('lh', head + 2 * pad + bodyH, 24))
            local all, s = #v * pitch - (pitch - 24), an('ls')
            local over = max(0, all - bodyH)
            beginPopup('list', w, h, a)
            local live = p.open ~= nil
            if not live then ghost = ghost + 1 end
            if d.search then
                panel(9, 9, w - 18, 24, T.rBox, K.bg, K.soft)
                icon('search', w - 20, 21, 8, mixc(K.bg, acc, .96))
                text('Search', 17, 25, 10, K.low, d.q == '' and (F.editing('search') and .55 or 1) or 0)
                if live and not F.editing('search') and press(hot(9, 9, w - 18, 24)) then startSearch(d) end
                begin('lsearch', PZ.list + 30)
                if F.editing('search') then F.drawEdit(17, 25, w - 46, 10, K.text, false, 9, 9, w - 18, 24) end
                finish()
            end
            local top = pad + head
            local bar = over > 0
            local iw = w - 18 - (bar and 4 or 0)
            if M.wheel ~= 0 and hot(0, 0, w, h) then
                s.to = (s.to or 0) + (M.pan and M.wheel or (M.wheel > 0 and 2 or -2) * pitch)
                M.wheel = 0
                d.cur = 0
            end
            if d.see then
                local t = (d.cur - 1) * pitch
                if t < s.to then s.to = t end
                if t + 24 > s.to + bodyH then s.to = t + 24 - bodyH end
                d.see = false
            end
            s.to = clamp(s.to or 0, 0, over)
            local was = s.to
            s.to = F.scrollBar('lsb', w - 9, top, bodyH, bodyH, bar and all or 0, s.to)
            if cap == 'lsb' and s.to ~= was then s.v = s.to end
            s.v = s.to + ((s.v or 0) - s.to) * exp(-22 * dt)
            if abs(s.v - s.to) < .3 then s.v = s.to end
            s.v = clamp(s.v, 0, over)
            text('No matches', 16, top + 16, 10, K.low, #v == 0 and 1 or 0)
            pushClip(1, top - 1, w - 2, min(bodyH, h - top - 2) + 2)
            local first, over1 = floor(s.v / pitch), 0
            for j = 1, most + 2 do
                local i = first + j
                local o = v[i]
                if o then
                    begin('li' .. j, PZ.list + 60)
                    local y = top + (i - 1) * pitch - round(s.v)
                    local on, hv, k = d.has(o), live and hot(9, max(y, top), iw, 24), 'lo' .. d.key .. o.text
                    local e, q = tween(k .. 's', on and 1 or 0, 120, E.outQuad),
                        tween(k .. 'h', ((d.cur < 1 and hv) or i == d.cur) and 1 or 0, T.hover, E.outQuad)
                    local bg = mixc(K.bg, K.item, q)
                    panel(9, y, iw, 24, T.rItem, bg, mixc(bg, K.soft, e))
                    text(fitText(o.text, 10, iw - (o.sub and tw(o.sub, 10) + 30 or 26)), 16 + round(2 * q), y + 16,
                        10, mixc(K.mid, K.text, max(e, q)))
                    if o.sub then
                        textR(o.sub, 9 + iw - 8, y + 16, 10, K.low)
                    else
                        disc(iw - 1, y + 12, 2, mixc({60, 45, 50}, acc, e))
                    end
                    if hv then
                        over1 = i
                        if M.moved then d.cur = 0 end
                    end
                    if press(hv) then
                        if not d.multi then F.closePopup('list') end
                        d.choose(o)
                    end
                    finish()
                end
            end
            d.hov = over1
            popClip()
            if not live then ghost = ghost - 1 end
            endPopup()
        end

        ------- colour picker -------
        -- get() -> {r,g,b,a}, put(colour): one picker for every colour in the menu
        local pk = {h = 0, s = 0, v = 0, a = 1}
        local function sig(c)
            return round(c[1]) .. ',' .. round(c[2]) .. ',' .. round(c[3]) .. ',' .. round((c[4] or 1) * 100)
                .. (c[5] and 'r' or '')
        end
        function F.readPick(c, cyc)
            pk.h, pk.s, pk.v = F.rgb2hsv(c)
            pk.a = ui.opacity == false and 1 or c[4] or 1
            pk.cyc = cyc and c[5] or nil
            pk.sig = sig(c)
        end
        openPick = function(key, x, y0, y1, get, put, left, cyc)
            if PO.pick.open and PO.pick.open.key == key then
                F.closePopup('pick')
                return
            end
            if left and gx + x * sc < 6 then x = 224 end
            F.readPick(get(), cyc)
            openPopup('pick', left and x or x - 200, y0, y1, 240, 204,
                {key = key, get = get, put = put, side = left, cyc = cyc})
        end
        local function knob(x, y)
            disc(x, y, 5.5, K.black, .33)
            ring(x, y, 5, K.white, 1, 2)
        end
        function F.pickPopup()
            local p = PO.pick
            local d, a = p.d, linear('pPick', p.open and 1 or 0, p.open and T.pickIn or T.popOut)
            if a <= 0 or not d then
                p.rect = nil
                return
            end
            -- without the opacity bar the hue bar sits in the middle
            beginPopup('pick', 240, 204, a)
            local live = p.open ~= nil
            local op = ui.opacity ~= false
            local hy = op and 140 or 149
            if live then
                local c = d.get()
                if pk.cyc and c[5] then pk.h = F.rgb2hsv(c) elseif sig(c) ~= pk.sig then F.readPick(c, d.cyc) end
            end
            local function put()
                local c = F.hsv2rgb(pk.h, pk.s, pk.v)
                c[4] = pk.a
                c[5] = pk.cyc
                d.put(c)
                pk.sig = sig(d.get())
            end
            local function grab(id, x, y, w, h)
                if live and press(hot(x, y, w, h)) then cap = id end
                return cap == id
            end
            if grab('sv', 10, 10, 180, 120) then
                pk.s = clamp((mx() - 10) / 179)
                pk.v = 1 - clamp((my() - 10) / 119)
                put()
            end
            if grab('hue', 8, hy - 3, 184, 14) then
                pk.h = clamp(1 - (mx() - 10) / 180, 0, .9999)
                put()
            end
            if op and grab('alp', 8, 155, 184, 14) then
                pk.a = round(clamp((mx() - 10) / 180) * 100) / 100
                put()
            end
            local c = F.hsv2rgb(pk.h, pk.s, pk.v)
            fill(10, 10, 180, 120, 0, F.hsv2rgb(pk.h, 1, 1))
            local ready = picture('white', 10, 10, 180, 120, 1, function() return base64decode(ASSET.white) end)
            ready = picture('black', 10, 10, 180, 120, 1, function() return base64decode(ASSET.black) end) and ready
            -- until the pictures are there
            if not ready then
                begin('pgrid', PZ.pick + 20)
                for i = 0, 17 do
                    for j = 0, 11 do
                        fill(10 + i * 10, 10 + j * 10, 10, 10, 0, F.hsv2rgb(pk.h, (i + .5) / 18, 1 - (j + .5) / 12))
                    end
                end
                finish()
            end
            -- both bars are one picture each, so the colors run smoothly. Opacity: the color itself under dark stripes that fade out
            begin('pbars', PZ.pick + 260)
            local smooth = picture('hue', 10, hy, 180, 8, 1, function()
                return F.png(180, 1, function(x)
                    local q = F.hsv2rgb(1 - (x + .5) / 180, 1, 1)
                    return string.char(round(q[1]), round(q[2]), round(q[3]), 255)
                end)
            end, 3)
            if op then
                fill(10, 158, 180, 8, 3, c)
                picture('fade', 10, 158, 180, 8, 1, function()
                    return F.png(180, 1, function(x)
                        local g = floor(x / 9) % 2 == 0 and 9 or 28
                        return string.char(g, g, g, round(255 * (1 - (x + .5) / 180)))
                    end)
                end, 3)
            end
            if not smooth then
                begin('phue', PZ.pick + 240)
                for i = 0, 35 do fill(10 + i * 5, hy, 5, 8, 0, F.hsv2rgb(1 - (i + .5) / 36, 1, 1)) end
                finish()
            end
            knob(10 + 180 * pk.s, 10 + 120 * (1 - pk.v))
            knob(10 + 180 * (1 - pk.h), hy + 4)
            if op then knob(min(10 + 180 * pk.a, 185), 162) end
            fill(200, 1, 1, 174, 0, K.line)
            local ph = live and hot(210, 10, 20, 20)
            panel(210, 10, 20, 20, T.rSmall, K.bg, mixc(K.soft, mixc(K.bg, acc, .6),
                tween('ph', ph and 1 or 0, T.hover, E.outQuad)))
            F.plus(210, 10, 20, K.text)
            say(ph, 'Keep this color.')
            if press(ph) then
                local q = {round(c[1]), round(c[2]), round(c[3]), pk.a}
                local l = {q}
                for _, o in ipairs(ui.saved) do
                    if not same(o, q) and #l < 5 then insert(l, o) end
                end
                ui.saved = l
                save()
            end
            for i, q in ipairs(ui.saved) do
                local y = 40 + 27 * (i - 1)
                local hv = live and hot(210, y, 20, 20)
                panel(210, y, 20, 20, T.rSmall, mixc(K.bg, q, max(.2, q[4] or 1)),
                    mixc(K.line, K.text, .7 * tween('ks' .. i, hv and 1 or 0, T.hover, E.outQuad)))
                say(hv, 'Click: use. Right-click: remove.')
                if press(hv) then
                    pk.h, pk.s, pk.v = F.rgb2hsv(q)
                    pk.a = op and q[4] or 1
                    put()
                elseif rpress(hv) then
                    local l = {}
                    for j, o in ipairs(ui.saved) do
                        if j ~= i then insert(l, o) end
                    end
                    ui.saved = l
                    save()
                end
            end
            -- the color as a hex code, click it to type or copy one; eight digits set the opacity too
            fill(1, 175, 238, 1, 0, K.line)
            text('HEX', 12, 193.5, 10, K.low)
            local id = 'pkhex' .. d.key
            if F.editing(id) then
                F.fieldBox(38, 180, 72, 20, 1)
                F.drawEdit(45, 193.5, 60, 10, K.white, false, 38, 180, 72, 20)
            else
                local hv = live and hot(38, 180, 72, 20)
                local q = tween('pkhx', hv and 1 or 0, T.hover, E.outQuad)
                F.fieldBox(38, 180, 72, 20, q * .5)
                text(F.hex(c), 45, 193.5, 10, mixc(K.mid, K.text, q))
                say(hv, 'Click to type or copy a hex color.')
                if press(hv) then
                    F.startEdit(id, F.hex(c), {all = true, max = 9, filter = '[#%x]', ok = function(t)
                        local v = F.unhex(t)
                        if not v or t == F.hex(c) then return end
                        if PO.pick.d == d then
                            pk.h, pk.s, pk.v = F.rgb2hsv(v)
                            pk.a = op and v[4] or pk.a
                        end
                        d.put({v[1], v[2], v[3], op and v[4] or pk.a, pk.cyc})
                        pk.sig = sig(d.get())
                    end})
                end
            end
            if d.cyc then
                local hv = live and hot(114, 180, 38, 20)
                local q, o = tween('pkcy', hv and 1 or 0, T.hover, E.outQuad),
                    tween('pkco', pk.cyc and 1 or 0, T.hover)
                panel(114, 180, 38, 20, T.rSmall, mixc(K.bg, acc, .3 * o),
                    mixc(K.soft, mixc(K.bg, acc, .7), max(o, .6 * q)))
                textC('Cycle', 133, 193.5, 10, mixc(mixc(K.low, K.text, q), K.white, o))
                say(hv, 'Lets the color run through the whole rainbow.')
                if press(hv) then
                    pk.cyc = not pk.cyc or nil
                    if pk.cyc and pk.s < .35 then pk.s = .8 end
                    put()
                end
            else
                fill(114, 180, 38, 20, 0, K.bg, 0)
            end
            textR(op and round(pk.a * 100) .. ' %' or '', 190, 193.5, 10, K.low)
            disc(220, 190, 7, c, max(.25, pk.a))
            ring(220, 190, 8.5, c, .3, 1)
            finish()
            endPopup()
        end

        ------- settings of one row: its keys, its colours, back to default -------
        openRow = function(r, x, cy, sub)
            sub = sub and r.sub and true or nil
            if PO.row.open and PO.row.open.r == r and PO.row.open.sub == sub then
                F.closePopup('row')
                return
            end
            for k in pairs(AN) do
                if k:find('^kc') or k:find('^sLmd') or k:find('^sgmd') or k:find('^thrx') then AN[k] = nil end
            end
            local n, m = #(ui.keys[r.id] or {}), #(ui.colors[r.id] or {})
            local cw, sh = F.cw, 0
            if sub then
                F.cw = 279
                stepRows(r.sub.rows)
                sh = 54 + rowsH(r.sub.rows)
                F.cw = cw
            end
            openPopup('row', x - (sub and 279 or 220), cy - 18, cy + 18, sub and 279 or 220,
                sub and sh or 150 + 30 * n + (m > 0 and 26 + 30 * m or 0), {r = r, sub = sub})
            an('rwh').v = nil
        end
        local PINS = {toggle = 1, slider = 1, dropdown = 1, range = 1, progress = 1}
        -- a plus in the middle of a square button of size n. Even and odd widths need different strokes to have a true middle
        function F.plus(x, y, n, c)
            local X, Y = px(x * sc + gx), px(y * sc + gy)
            local w = px(n * sc)
            local t = w % 2 == 0 and 2 or w > 28 and 3 or 1
            local l = px(w * .4)
            if (w - l) % 2 ~= 0 then l = l + 1 end
            pushScreen(0, 0, 1)
            fill(X + (w - l) / 2, Y + (w - t) / 2, l, t, 0, c)
            fill(X + (w - t) / 2, Y + (w - l) / 2, t, l, 0, c)
            popO()
        end
        function F.cross(x, y, c)
            line(x - 4, y - 4, x + 4, y + 4, c, 1, 1.4)
            line(x - 4, y + 4, x + 4, y - 4, c, 1, 1.4)
        end
        function F.rowPopup()
            local p = PO.row
            local a = linear('pRow', p.open and 1 or 0, p.open and T.popIn or T.popOut)
            if a <= 0 or not p.d then
                p.rect = nil
                return
            end
            local r, w = p.d.r, 220
            if p.d.sub then return F.subPopup(p, a, r) end
            local pin = ui.pinned and PINS[r.k]
            local keys, cols, many = ui.keys[r.id], ui.colors[r.id] or {}, r.k == 'dropdown' and r.multi
            local h = round(expo('rwh', 46 + (keys and (r.single and 26 or 56) + 30 * #keys or 0) + (#cols > 0
                and 26 + 30 * #cols or 0) + (many and 64 or 0) + (r.k == 'progress' and 8 or 38) + (pin and 30
                or 0) + ((keys or #cols > 0 or many) and 6 or 0), 24))
            beginPopup('row', w, h, a, (p.d.up and -1 or 1) * slideIn(a))
            local live = p.open ~= nil
            if not live then ghost = ghost + 1 end
            pushClip(1, 1, w - 2, h - 2)
            local hold, flip = false, false
            for _, b in ipairs(keys or {}) do
                if b.mode == 'hold' then hold = true else flip = true end
            end
            text(fitText(str(r.text), 12, 196), 12, 20, 12, K.white)
            local one = r.single
            liveText('rwt' .. r.uid, not keys and (#cols > 0 and 'Colors of this row' or 'Quick actions')
                or #keys == 0 and 'No key yet. It follows its switch.' or one and 'Click the key to choose another.'
                or hold and flip and 'One key switches it, one holds it.' or hold
                and 'Works only while a key is held.' or 'A key switches it on and off.', 12, 34, 10, K.low)
            fill(1, 46, w - 2, 1, 0, K.line)
            local y = 46
            local function head(t)
                text(t, 13, y + 20, 10, K.head)
                y = y + 26
            end
            local function row(id, t, c)
                local hv = hot(4, y, w - 8, 28)
                local e = expo('ar' .. id, hv and 1 or 0, 13)
                fill(4, y, w - 8, 28, T.rItem, K.rowHot, e)
                text(t, 12, y + 18, 12, mixc(c or K.text, K.hot, e))
                return hv
            end
            if keys then
                head('KEYS')
                for _, b in ipairs(assign({}, keys)) do
                    local cy = y + 14
                    F.keyChip(r, b, 12 + max(34, F.chipW(b, 34)), cy, 34)
                    if not one then
                        F.segments('md' .. r.uid .. '_' .. F.numOf(b), w - 136, cy - 10, 100, 20, {'Switch', 'Hold'},
                            b.mode == 'hold' and 2 or 1, function(j)
                            F.log(r, 'k', keys)
                            b.mode = j == 2 and 'hold' or 'toggle'
                            save()
                        end, 'Switch: press once. Hold: only while pressed.')
                        local xh = hot(w - 28, cy - 10, 20, 20)
                        F.cross(w - 18, cy, mixc(K.icon, K.text, hov('rx' .. F.numOf(b), xh)))
                        say(xh, 'Remove this key.')
                        if press(xh) then
                            listen = nil
                            F.log(r, 'k', keys)
                            local i = index(keys, b)
                            if i then remove(keys, i) end
                            save()
                        end
                    end
                    y = y + 30
                end
                if not one then
                    if press(row('add', '+  Add key', K.mid)) then
                        local b = {mode = 'toggle'}
                        insert(keys, b)
                        listen = {r = r, b = b, fresh = true}
                    end
                    y = y + 30
                end
            end
            if #cols > 0 then
                head('COLORS')
                for i, c in ipairs(cols) do
                    local cy, id, key = y + 14, 'hx' .. r.uid .. '_' .. i, r.id .. i
                    local hv = hot(4, y, w - 8, 28)
                    local e = expo('ar' .. id, hv and 1 or 0, 13)
                    fill(4, y, w - 8, 28, T.rItem, K.rowHot, e)
                    text(fitText(r.colors and r.colors[i] and r.colors[i].name or 'Color ' .. i, 12, 98), 12, y + 18,
                        12, mixc(K.text, K.hot, e))
                    if F.editing(id) then
                        F.fieldBox(w - 102, cy - 10, 66, 20, 1)
                        F.drawEdit(w - 95, cy + 4, 54, 10, K.white, false, w - 102, cy - 10, 66, 20)
                    else
                        local th = hot(w - 102, cy - 10, 66, 20)
                        local q = tween('nh' .. id, th and 1 or 0, T.hover, E.outQuad)
                        F.hoverBox(w - 102, cy - 10, 66, 20, T.rField, q)
                        textR(F.hex(c), w - 42, cy + 4, 10, mixc(K.low, K.text, q))
                        say(th, 'Click to type a hex color.')
                        if press(th) then
                            F.startEdit(id, F.hex(c), {all = true, max = 9, filter = '[#%x]', ok = function(t)
                                local v = F.unhex(t)
                                if v then
                                    v[4] = v[4] or c[4] or 1
                                    v[5] = c[5]
                                    F.putColor(r, i, v)
                                end
                            end})
                        end
                    end
                    local sx = w - 21
                    disc(sx, cy, 7, c, max(.25, c[4] or 1))
                    ring(sx, cy, 8.5, c, .3, 1)
                    if press(hot(sx - 11, cy - 11, 22, 22)) then
                        openPick(key, -244, y - 60, y - 60, function()
                            return ui.colors[r.id][i]
                        end, function(v)
                            F.putColor(r, i, v)
                        end, true, true)
                    end
                    y = y + 30
                end
            end
            if many then
                y = y + 4
                if press(row('all', 'Select all', K.mid)) then
                    local v = {}
                    for _, o in ipairs(r.options) do v[F.optName(o)] = true end
                    r:set(v)
                end
                y = y + 30
                if press(row('none', 'Clear', K.mid)) then r:set({}) end
                y = y + 30
            end
            if keys or #cols > 0 or many then
                y = y + 2
                fill(1, y, w - 2, 1, 0, K.line)
                y = y + 4
            else
                y = y + 4
            end
            if pin then
                local at = index(ui.pins, r.id)
                if press(row('pin', at and 'Take off the screen' or 'Show on screen', K.mid)) then
                    if at then
                        remove(ui.pins, at)
                    else
                        insert(ui.pins, r.id)
                        ui.pinned:show()
                    end
                    save()
                end
                y = y + 30
            end
            if r.k ~= 'progress' and press(row('def', 'Back to default', K.mid)) then
                if keys then F.log(r, 'k', keys) end
                for i, c in ipairs(cols) do F.log(r, 'c', c, i) end
                if r.first ~= nil then r:set(copy(r.first)) end
                if keys and not (r.single and r.firstKeys[1] and r.firstKeys[1].key == ui.key) then
                    while #keys > 0 do remove(keys) end
                    for _, b in ipairs(copy(r.firstKeys)) do
                        if b.key ~= ui.key then insert(keys, b) end
                    end
                end
                if r.rekey and keys[1] then F.try(r.rekey, keys[1].key, r) end
                for i, c in ipairs(copy(r.firstColors)) do
                    cols[i] = c
                    if r.recolor then F.try(r.recolor, i, c) end
                    F.mirrorColor(r, i, c)
                end
                listen = nil
                save()
            end
            popClip()
            if not live then ghost = ghost - 1 end
            endPopup()
        end
        -- the rows behind a gear: a small card of their own
        function F.subPopup(p, a, r)
            local list, w = r.sub.rows, 279
            stepRows(list)
            local all = rowsH(list)
            local h = round(expo('rwh', min(50 + all, max(120, H / sc - 16)), 24))
            local over = max(0, all + 50 - h)
            beginPopup('row', w, h, a, (p.d.up and -1 or 1) * slideIn(a))
            local live = p.open ~= nil
            if not live then ghost = ghost + 1 end
            local d = p.d
            if M.wheel ~= 0 and hot(0, 0, w, h) then
                d.to = (d.to or 0) + (M.pan and M.wheel or (M.wheel > 0 and 60 or -60))
                M.wheel = 0
            end
            d.to = clamp(d.to or 0, 0, over)
            if over > 1 then d.to = F.scrollBar('ssb', w - 7, 48, h - 54, h - 50, all, d.to) end
            d.at = d.at or 0
            d.at = d.at + (d.to - d.at) * (1 - exp(-22 * dt))
            if abs(d.at - d.to) < .3 then d.at = d.to end
            pushClip(1, 1, w - 2, h - 2)
            text(fitText(str(r.text), 12, 200), 15, 20, 12, K.white)
            text(fitText(str(r.subtitle) or 'Settings of this row', 10, 200), 15, 34, 10, K.low)
            fill(1, 42, w - 2, 1, 0, K.line)
            local x = live and hot(w - 30, 10, 22, 22)
            F.cross(w - 19, 21, mixc(K.icon, K.text, hov('rwx', x)))
            if press(x) then F.closePopup('row') end
            pushClip(1, 43, w - 2, h - 45)
            F.rowZ = PZ.row + 40
            drawRows(list, over > 1 and -4 or 0, 45 - d.at)
            F.rowZ = nil
            popClip()
            popClip()
            if not live then ghost = ghost - 1 end
            endPopup()
        end

        ------- a question in the middle of the menu -------
        -- ui:ask({title=,text=,yes=,no=,danger=true,ok=function,cancel=function})
        function F.asks(o)
            if not ui.open then ui:setOpen(true) end
            F.ask = assign({yes = 'Yes', no = 'Cancel'}, o)
            return ui
        end
        function F.askPopup()
            local q = F.ask
            if q then
                F.ask = nil
                F.stopEdit(false)
                F.closePopup('list')
                F.closePopup('pick')
                q.lines = wrap(str(q.text) or '', 236, 10)
                local h = 92 + 14 * #q.lines
                local y = (570 - h) / 2 - 10
                openPopup('ask', 276, y, y, 268, h, assign(q, {side = true, h = h}))
                M.press = false
            end
            local p = PO.ask
            local a = linear('pAsk', p.open and 1 or 0, p.open and T.popIn or T.popOut)
            begin('askdim', PZ.ask - 5)
            fill(1, 1, 818, 568, T.rPanel - 1, K.black, .55 * a)
            finish()
            if a <= 0 or not p.d then
                p.rect = nil
                return
            end
            local d, w = p.d, 268
            local h = d.h
            beginPopup('ask', w, h, a, slideIn(a))
            local live = p.open ~= nil
            if not live then ghost = ghost + 1 end
            local c = d.danger and K.bad or acc
            disc(20, 20, 3.5, c)
            text(fitText(str(d.title) or '', 12, 220), 32, 24, 12, K.white)
            for i, t in ipairs(d.lines) do text(t, 16, 46 + 14 * (i - 1), 10, K.dim) end
            local function done(f)
                d.answered = true
                F.closePopup('ask')
                if f then F.try(f) end
            end
            if live and M.press and not F.inRect(p.rect) then
                F.closePopup('ask')
                M.press = false
            end
            local y = h - 42
            if F.drawButton('askn', 14, y, 116, 28, d.no) then done(d.cancel) end
            local bh = hot(138, y, 116, 28)
            local e = tween('asky', bh and 1 or 0, T.hover, E.outQuad)
            panel(138, y, 116, 28, T.rBox, mixc(K.bg, c, .3 + .18 * e), mixc(K.bg, c, .7 + .3 * e))
            textC(fitText(d.yes, 12, 100), 196, y + 19, 12, K.white)
            if press(bh) then done(d.ok) end
            if not live then ghost = ghost - 1 end
            endPopup()
        end

        ------- account: theme, accent, menu key, size -------
        function F.accountPopup()
            local p = PO.acct
            local a = linear('pAcct', p.open and 1 or 0, p.open and T.popIn or T.popOut)
            if a <= 0 or not p.d then
                p.rect = nil
                return
            end
            beginPopup('acct', 220, 248, a, slideIn(a))
            local live = p.open ~= nil
            if not live then ghost = ghost + 1 end
            disc(27.5, 27.5, 14, K.band)
            F.avatar(27.5, 27.5)
            text(fitText(str(ui.user), 12, 156), 52, 26, 12, K.white)
            liveText('ust', fitText(str(ui.status), 10, 156), 52, 40, 10, K.low)
            fill(1, 54, 218, 1, 0, K.line)
            text('MENU SETTINGS', 13, 74, 10, K.head)
            local function row(id, cy, l)
                local hv = hot(4, cy - 15, 212, 30)
                local h = expo('ar' .. id, hv and 1 or 0, 13)
                fill(4, cy - 15, 212, 30, T.rItem, K.rowHot, h)
                text(l, 12, cy + 5, 12, mixc(K.text, K.hot, h))
                return h, hv
            end
            local h1, v1 = row('t', 95, 'Theme')
            local lo = PO.list.open and PO.list.open.key == 'theme'
            local c = mixc(K.low, {170, 170, 170}, max(h1, lo and 1 or 0))
            liveText('thn', ui.theme, 192 - tw(ui.theme, 12), 100, 12, c)
            F.arrow(203, 96.5, expo('tha', lo and 1 or 0, T.cardK), c)
            if press(v1) then
                local names = {}
                for i, t in ipairs(THEMES) do names[i] = t[1] end
                openList({key = 'theme', options = names, search = false, has = function(o)
                    return ui.theme == o.text
                end, choose = function(o)
                    ui:setTheme(o.text)
                end}, 86, 82, 112)
            end
            local _, v2 = row('a', 127, 'Accent')
            textR('Theme', 184, 131, 10, K.low, ui.custom and 0 or 1)
            disc(199, 127, 7, acc)
            ring(199, 127, 8.5, acc, .3, 1)
            if press(hot(189, 117, 20, 20)) then
                openPick('accent', -244, 112, 112, function()
                    return ui.accent
                end, function(q)
                    ui.accent = {q[1], q[2], q[3]}
                    ui.custom = true
                    save()
                end, true)
            end
            if ui.custom then
                say(v2, 'Right-click: back to the theme color.')
                if rpress(v2) then ui:setTheme(ui.theme) end
            end
            row('k', 159, 'Menu Key')
            MKB.key = ui.key
            F.keyChip(MENUKEY, MKB, 208, 159, 34)
            -- Scale: type a percentage. Everything in the menu, text and all, gets bigger or smaller.
            -- The grip at the corner changes the size of the window itself instead
            local _, v3 = row('s', 191, 'Scale')
            local sid = 'acct_scale'
            if F.editing(sid) then
                F.fieldBox(152, 181, 56, 20, 1)
                F.drawEdit(157, 196, 46, 12, K.white, true, 152, 181, 56, 20)
            else
                textR(round(ui.scale * 100) .. '%', 206, 195, 10, K.low)
                say(v3, 'Click to type a scale, like 100.')
                if press(v3) then
                    F.startEdit(sid, tostring(round(ui.scale * 100)), {all = true, max = 6, filter = '[%-0-9.,]',
                        ok = function(t)
                            local n = tonumber((t:gsub(',', '.')))
                            if n then ui.scale = clamp(n / 100, .5, 1.5) end
                            save()
                        end})
                end
            end
            local _, v4 = row('r', 223, 'Reset Size')
            textR(menuW == 820 and menuH == 570 and ui.scale == 1 and 'Default'
                or round(menuW) .. ' x ' .. round(menuH), 206, 227, 10, K.low)
            if press(v4) then
                menuW, menuH, ui.scale = 820, 570, 1
                F.layout()
                save()
            end
            if not live then ghost = ghost - 1 end
            endPopup()
        end
    end

    ---- 10 OVERLAYS ---------------------------------------------------------------
    local fps, fpsT, fpsN = 0, 0, 0
    local Widget = {}
    Widget.__index = Widget
    local notes = {}
    local OZ = {widget = -800, mark = -60, note = 2600, tip = 2900}

    -- [overlays]
    do
        -- a soft light along the top edge, brightest in the middle; k = 0..1 how long it is. The color is a plain box; one picture in the
        -- color of the panel lies on it and is clear in the middle, so the light fades without steps and can take any color at once
        local GLOW = {1, .42, .15, .04}
        local function topLine(id, w, k, c, edge, e)
            local s, m = an('tl' .. id), (w / 2 - 8) * k
            local full = alpha > .97
            local a = tween('tlA' .. id, (s.ok and full) and 1 or 0, 220)
            fill(w / 2 - m, 0, 2 * m, 4, 0, c, full and a or 0)
            s.ok = picture('top' .. F.hex(K.bg) .. F.hex(K.line), w / 2 - m, 0, 2 * m, 4, 1, function()
                return F.png(128, 4, function(x, y)
                    local t = (x + .5) / 64 - 1
                    local b = y == 0 and K.line or K.bg
                    return string.char(round(b[1]), round(b[2]), round(b[3]),
                        round(255 * (1 - GLOW[y + 1] * (1 - t * t)^2)))
                end)
            end)
            fill(8, 0, w - 16, 1, 0, edge or K.line, e or 0)
        end
        -- drag for anything that floats: o needs x and y; keeps it on the screen
        local function floatDrag(id, o, w, h)
            local hv = ui.open and hot(0, 0, w, h)
            if press(hv) then
                cap = id
                an(id).d = {M.x - gx, M.y - gy}
            end
            if cap == id then
                local d = an(id).d
                local x, y = M.x - d[1], M.y - d[2]
                local sx, lx = F.snap(o, x, w, W, 1)
                local sy, ly = F.snap(o, y, h, H, 2)
                F.lines = {lx, ly}
                o.x = round(clamp(sx, 4, max(4, W - w - 4)))
                o.y = round(clamp(sy, 4, max(4, H - h - 4)))
                save()
            end
            return hv or cap == id
        end
        -- a widget that is dragged sticks to the edges and the middle of the screen, and to other widgets. i: 1 across, 2 down
        function F.snap(o, v, n, all, i)
            if ui.snapOn == false then return v end
            local best, to, at = 8, v, nil
            local function try(q, l)
                if q >= 4 and q <= all - n - 4 and abs(q - v) < best then
                    best = abs(q - v)
                    to = q
                    at = l
                end
            end
            try(20, 20)
            try(all - 20 - n, all - 20)
            try((all - n) / 2, all / 2)
            local function other(q)
                local r = q ~= o and q.rect
                if r then
                    local a, b = r[i], r[i] + r[i + 2]
                    try(a, a)
                    try(b - n, b)
                    try(b + 8, b + 4)
                    try(a - 8 - n, a - 4)
                end
            end
            for _, q in ipairs(ui.widgets) do other(q) end
            other(ui.mark)
            return to, at
        end
        function F.guides()
            local l = F.lines
            if not l and not F.guidesOn then return end
            begin('guides', OZ.widget - 20)
            local any = false
            for i = 1, 2 do
                local a = an('gl' .. i)
                if l and l[i] then a.p = round(l[i]) end
                local e = tween('gla' .. i, l and l[i] and 1 or 0, 120)
                if e > .002 then any = true end
                if i == 1 then
                    fill(a.p or 0, 0, 1, H, 0, acc, .5 * e)
                else
                    fill(0, a.p or 0, W, 1, 0, acc, .5 * e)
                end
            end
            finish()
            F.lines = nil
            F.guidesOn = any
        end
        local wm = {}
        local ckT, ckS = -9, ''
        function F.clock()
            local t0 = os.clock()
            if t0 - ckT >= 1 then
                ckT = t0
                ckS = os.date('%I:%M'):gsub('^0', '')
            end
            return ckS
        end
        -- watermark: placed once, 24 px from the right; afterwards its left edge stays and the width follows the texts
        function F.watermark()
            local o = ui.mark
            local a = tween('wmA', o.on and 1 or 0, T.menu)
            o.rect = nil
            if a <= 0 then return 0 end
            local list, want = wm.list, wm.want
            -- the part texts (clock, ping, fps, user...) are rebuilt 5 times a second, not every frame
            if not list or wm.n ~= #o.parts or now - (wm.t or -9) >= .2 then
                wm.t = now
                wm.n = #o.parts
                list, want = {}, 17
                for i, p in ipairs(o.parts) do
                    local t = tostring(str(p))
                    if t ~= '' then
                        insert(list, {t, i > 1 and 10 or 12, i > 1 and 17 or 18, i > 1 and K.text or acc})
                        want = want + 17 + tw(t, i > 1 and 10 or 12)
                    end
                end
                wm.list, wm.want = list, want
            end
            if not wm.w or wm.W ~= W or fps == 0 then
                wm.W = W
                wm.w = want - .4
                wm.x = W - 24 - floor(wm.w)
            end
            wm.w = want + (wm.w - want) * exp(-8 * dt)
            local w = floor(wm.w)
            local X, Y = o.x and clamp(o.x, 4, max(4, W - w - 4)) or wm.x, o.y and clamp(o.y, 4, max(4, H - 30)) or 20
            o.rect = {X, Y, w, 26}
            pushScreen(X, Y, 1)
            pushA(a)
            begin('wm', OZ.mark)
            local e = tween('wmH', floatDrag('wmark', o, w, 26) and 1 or 0, T.hover)
            panel(0, 0, w, 26, T.rBox, K.bg, mixc(K.line, mixc(K.bg, acc, .6), e))
            topLine('wm', w, 1, acc, mixc(K.bg, acc, .6), e)
            local x = 10
            for i, q in ipairs(list) do
                text(q[1], x, q[3], q[2], q[4])
                x = x + tw(q[1], q[2]) + 9
                if i < #list then
                    fill(x, 8, 1, 10, 0, K.sep)
                    x = x + 10
                end
            end
            finish()
            popA()
            popO()
            return a
        end
        F.told = {}
        function F.forget(k)
            AN['wn' .. k] = nil
            AN['wb' .. k] = nil
            AN['wq' .. k .. 'T'] = nil
            AN['wq' .. k .. 'L'] = nil
        end
        -- widgets: small panels that stay on the screen when the menu is closed
        -- rows (a list or a function): {left=,right=,on=,color=} a line, {text=,color=} plain text, {left=,bar=0..1,right=,color=} a bar,
        -- {left=,graph=function,right=,color=,min=,max=} a live graph of the numbers the function returns
        function Widget:show(on)
            self.on = on ~= false
            save()
            return self
        end
        function Widget:setTitle(t)
            self.title = t
            return self
        end
        function Widget:setRows(r)
            self.rows = r
            return self
        end
        function Widget:move(x, y)
            self.x = x
            self.y = y
            save()
            return self
        end
        function Widget:remove()
            self.on = false
            self.gone = true
            save()
            return self
        end
        function F.drawWidget(w, z)
            local a, st = tween(w._idv or ('wv' .. w.id), (w.on and ui.widgetsOn and F.whenVal(w)) and 1 or 0,
                T.menu), an(w._idr or ('wr' .. w.id))
            w.rect = nil
            if a <= 0 then
                if w.gone then
                    local i = index(ui.widgets, w)
                    if i then remove(ui.widgets, i) end
                    for _, q in ipairs(st.m or {}) do F.forget(w.id .. q.k) end
                    for _, k in ipairs({'wv', 'wr', 'wh', 'ww', 'wo', 'txwt', 'wg', 'tlw', 'tlAw'}) do
                        AN[k .. w.id] = nil
                    end
                end
                return 0
            end
            st.m = st.m or {}
            st.map = st.map or {}
            -- rebuild the row list every frame only while fading; when fully shown, 10 times a second
            local refreshed = a < 1 or now - (st.t or -9) >= .1
            local y, wide
            if refreshed then
                st.t = now
                for _, q in ipairs(st.m) do q.live = false end
                y, wide = 0, tw(str(w.title), 12) + 24
                local list, seenK = str(w.rows), {}
                for i, r in ipairs(type(list) == 'table' and list or {}) do
                    if type(r) == 'string' then r = {text = r} end
                    local k = r.key or (r.left and 'l' .. r.left or 't' .. i)
                    while seenK[k] do k = k .. '+' end
                    seenK[k] = true
                    local q = st.map[k]
                    if not q then
                        q = {k = k, a = 0, y = y - 4}
                        q.wn, q.wb, q.wq = 'wn' .. w.id .. k, 'wb' .. w.id .. k, 'wq' .. w.id .. k
                        insert(st.m, q)
                        st.map[k] = q
                    end
                    q.r = r
                    q.to = y
                    q.live = true
                    y = y + (r.graph and 58 or r.bar and 26 or r.text and 16 or 19)
                    if r.left then r.left = tostring(r.left) end
                    if r.right ~= nil then r.right = tostring(r.right) end
                    wide = max(wide, 24 + (r.left and tw(r.left, 10) + tw(r.right or '', 10) + 22
                        or tw(tostring(r.text or ''), 10)))
                end
                st.y, st.wide = y, wide
            else
                for _, q in ipairs(st.m) do q.live = true end
                y, wide = st.y or 0, st.wide or 0
            end
            local h, ww = round(expo('wh' .. w.id, 33 + (y > 0 and y + 8 or 0), 16)),
                round(expo('ww' .. w.id, w.w or clamp(wide, 130, 280), 16))
            if not w.x then
                w.x = 20
                w.y = 20
            end
            local X, Y = clamp(w.x < 0 and W + w.x - ww or w.x, 4, max(4, W - ww - 4)),
                clamp(w.y < 0 and H + w.y - h or w.y, 4, max(4, H - h - 4))
            w.rect = {X, Y, ww, h}
            pushScreen(X, Y, 1)
            pushA(a)
            if topW ~= w then ghost = ghost + 1 end
            begin('w' .. w.id, z)
            local e = tween('wo' .. w.id, floatDrag('wg' .. w.id, w, ww, h) and 1 or 0, T.hover)
            panel(0, 0, ww, h, T.rBox, K.bg, mixc(K.line, mixc(K.bg, acc, .6), e))
            topLine('w' .. w.id, ww, 1, acc, mixc(K.bg, acc, .6), e)
            liveText('wt' .. w.id, fitText(str(w.title), 12, ww - 24), 12, 21, 12, K.text)
            fill(1, 31, ww - 2, 1, 0, K.line, h > 34 and 1 or 0)
            pushClip(1, 32, ww - 2, h - 33)
            for i = #st.m, 1, -1 do
                local q = st.m[i]
                q.a = q.a + ((q.live and 1 or 0) - q.a) * (1 - exp(-14 * dt))
                q.y = q.y + (q.to - q.y) * (1 - exp(-16 * dt))
                if not q.live and q.a < .02 then
                    remove(st.m, i)
                    st.map[q.k] = nil
                    F.forget(w.id .. q.k)
                end
            end
            for _, q in ipairs(st.m) do
                local r, ry, f = q.r, 37 + round(q.y), clamp(q.a * 1.02)
                if r.text then
                    text(fitText(r.text, 10, ww - 24), 12, ry + 11, 10, r.color or K.dim, f)
                else
                    local o, c = tween(q.wn or ('wn' .. w.id .. q.k), r.on == false and 0 or 1, T.text), r.color or acc
                    local rt = fitText(r.right or '', 10, ww - 34 - min(tw(r.left, 10), (ww - 34) * .4))
                    text(fitText(r.left, 10, ww - 34 - tw(rt, 10)), 12, ry + 12, 10, mixc(K.low, K.text, o), f)
                    textR(rt, ww - 12, ry + 12, 10, mixc(K.low, (r.on == nil and not r.color) and K.dim or c, o), f)
                    if r.graph then
                        q.s = q.s or {n = 24}
                        local v = F.sample(q.s, r.graph, r.every or .2)
                        panel(12, ry + 18, ww - 24, 34, 3, K.field, K.line, f)
                        pushA(f)
                        F.plot(q.wq or ('wq' .. w.id .. q.k), q.s, 13, ry + 20, ww - 26, 31, c, r.min, r.max)
                        popA()
                    end
                    if r.bar then
                        fill(12, ry + 18, ww - 24, 3, 1, K.track, f)
                        fill(12, ry + 18, (ww - 24) * expo(q.wb or ('wb' .. w.id .. q.k), clamp(r.bar), 14), 3, 1, c, f)
                    end
                end
            end
            popClip()
            finish()
            if topW ~= w then ghost = ghost - 1 end
            popA()
            popO()
            return a
        end
        -- the list of every key that is set; lit while its row is active
        -- as many keys as fit into a widget, then +n
        local function keyText(l)
            local n = #l
            local function s() return concat(l, '  ', 1, n) .. (n < #l and '  +' .. (#l - n) or '') end
            while n > 1 and tw(s(), 10) > 130 do n = n - 1 end
            return s()
        end
        function F.keyRows()
            local out = {}
            for _, r in ipairs(ui.order) do
                local l, on = {}, false
                for _, b in ipairs(ui.keys[r.id] or {}) do
                    if b.key then
                        insert(l, F.keyName(b.key))
                        if held[b.key] == true then on = true end
                    end
                end
                if #l > 0 then
                    if r.k == 'toggle' then on = r:active() end
                    insert(out, {key = r.id, left = str(r.text), right = keyText(l), on = on})
                end
            end
            if #out == 0 and ui.open then insert(out, {text = 'No keys yet. Right-click a row.', color = K.low}) end
            return out
        end
        -- the rows the player pinned: right-click a row, Show on screen
        function F.pinRows()
            local out = {}
            for _, id in ipairs(ui.pins) do
                local r = ui.items[id]
                if r then
                    local v = r:get()
                    local l = {key = id, left = str(r.text)}
                    local function show(q)
                        if r.format then return tostring(F.try(r.format, q) or '') end
                        return num(tonumber(q) or 0, r.decimals) .. (r.unit or '')
                    end
                    if r.k == 'toggle' then
                        local on = r:active()
                        l.right = on and 'On' or 'Off'
                        l.on = on
                    elseif r.k == 'slider' then
                        l.right = show(v)
                        l.bar = (v - r.min) / max(1e-9, r.max - r.min)
                    elseif r.k == 'range' then
                        l.right = (r.format and show(v[1]) or num(v[1], r.decimals)) .. ' - ' .. show(v[2])
                    elseif r.k == 'progress' then
                        l.right = round((tonumber(v) or 0) * 100) .. '%'
                        l.bar = tonumber(v) or 0
                    elseif r.multi then
                        local n = 0
                        for _ in pairs(v) do n = n + 1 end
                        l.right = n .. ' chosen'
                    else
                        l.right = tostring(v)
                    end
                    insert(out, l)
                end
            end
            if #out == 0 and ui.open then
                insert(out, {text = 'Right-click a row: Show on screen.', color = K.low})
            end
            return out
        end
        -- notifications: slide in on the right, stack, pause under the cursor, close on a click
        notify = function(o)
            if type(o) == 'string' then o = {text = o} end
            if o.tag then
                for _, q in ipairs(notes) do
                    if q.tag == o.tag and not q.out then
                        q.title = nil
                        q.text = nil
                        assign(assign(q, {kind = 'info', time = T.note}), o)
                        q.t = 0
                        return q
                    end
                end
            end
            uid = uid + 1
            local q = assign({kind = 'info', time = T.note}, o)
            q.id = uid
            q.t = 0
            q.close = function(s)
                s.out = true
                return s
            end
            q.set = function(s, p)
                assign(s, p)
                s.t = 0
                return s
            end
            insert(notes, q)
            local live, first = 0, nil
            for _, z in ipairs(notes) do
                if not z.out then
                    live = live + 1
                    first = first or z
                end
            end
            if live > 5 then first.out = true end
            return q
        end
        local function kindColor(k)
            if k == 'ok' then
                return K.ok
            elseif k == 'warn' then
                return K.warn
            elseif k == 'bad' then
                return K.bad
            elseif k == 'off' then
                return K.low
            end
            return acc
        end
        function F.drawNotes()
            local w, y, i = 250, 0, 1
            while i <= #notes do
                local q = notes[i]
                local id = 'no' .. q.id
                local s = an(id)
                if s.v == nil then s.v = 0 end
                local a = linear(id, q.out and 0 or 1, q.out and T.noteOut or T.noteIn)
                if q.out and a <= 0 then
                    remove(notes, i)
                    AN[id] = nil
                    AN[id .. 'y'] = nil
                    AN['th' .. id] = nil
                    AN['tl' .. id] = nil
                    AN['tlA' .. id] = nil
                else
                    local lines = q.text and wrap(q.text, w - 40, 10) or {}
                    local h, e = (q.title and 25 or 9) + 14 * #lines + (#lines > 0 and 6 or 4), E.outCubic(a)
                    local yy = expo(id .. 'y', y, 16)
                    local X, Y = W - 24 - w + round((1 - e) * 28), ui.noteY + round(yy)
                    y = y + (h + 8) * (q.out and e or 1)
                    q.rect = {X, Y, w, h}
                    pushScreen(X, Y, 1)
                    pushA(e)
                    begin(id, OZ.note + (i % 6) * 45)
                    local hv = not q.out and hot(0, 0, w, h)
                    local l, c = hov(id, hv), kindColor(q.kind)
                    if not hv and not q.out then
                        q.t = q.t + dt * 1000
                        if q.t >= q.time then q.out = true end
                    end
                    shadow(0, 0, w, h, 6, 8, .35)
                    panel(0, 0, w, h, T.rBox, K.bg, mixc(K.line, mixc(K.bg, c, .6), l))
                    topLine(id, w, clamp(1 - q.t / q.time), c, mixc(K.bg, c, .6), l)
                    disc(15, 17, 3, c)
                    text(fitText(q.title or '', 12, w - 40), 27, 21, 12, K.white, q.title and 1 or 0)
                    for j, t in ipairs(lines) do text(t, 27, (q.title and 36 or 21) + 14 * (j - 1), 10, K.dim) end
                    if press(hv) then q.out = true end
                    finish()
                    popA()
                    popO()
                    i = i + 1
                end
            end
        end
        -- tooltip: 350 ms after the cursor rests on something with a tip; it moves with the cursor
        function F.tooltip(clicked)
            local a = an('tip')
            if tip and tip ~= a.t then
                a.t = tip
                a.w = 0
                a.l = wrap(tip, 220, 10)
            end
            if not a.t then return end
            if clicked then a.w = -1e9 elseif not tip and a.w < 0 then a.w = 0 end
            if tip then a.w = a.w + dt * 1000 end
            local e = linear('tipA', (tip and a.w >= T.tipDelay and not M.down) and 1 or 0, T.tip)
            if e <= 0 then return end
            local w = 0
            for _, l in ipairs(a.l) do w = max(w, tw(l, 10)) end
            w = w + 16
            local h = 14 + 14 * #a.l
            local x, y = round(min(M.x + 14, W - w - 4)), floor(min(M.y + 18 + 4 * (1 - e), H - h - 4))
            begin('tip', OZ.tip)
            pushA(e)
            panel(x, y, w, h, T.rBox, mixc(K.bg, acc, .012), mixc(K.line, acc, .345))
            for i, l in ipairs(a.l) do text(l, x + 8, y + 18 + 14 * (i - 1), 10, K.text) end
            popA()
            finish()
        end
    end

    ---- 11 ESP PREVIEW ------------------------------------------------------------
    local ESP = {}
    do
        -- parts: text or bar; chip = which button switches it; side = where it starts
        local PARTS = {{id = 'health', bar = .75, chip = 'health', side = 'left'},
            {id = 'ammo', bar = .6, chip = 'ammo', side = 'top'},
            {id = 'name', text = 'Player', chip = 'name', side = 'top'},
            {id = 'weapon', text = 'AK-74M', chip = 'weapon', side = 'bottom'},
            {id = 'distance', text = '142 m', chip = 'distance', side = 'bottom'},
            {id = 'f0', text = 'Encrypted', chip = 'flags', side = 'right', c = 1},
            {id = 'f1', text = 'Helmet', chip = 'flags', side = 'right', c = 2},
            {id = 'f2', text = 'Ammo', chip = 'flags', side = 'right', c = 3},
            {id = 'f3', text = 'Chest', chip = 'flags', side = 'right', c = 4},
            {id = 'f4', text = '250k', chip = 'flags', side = 'right', c = 5},
            {id = 'f5', text = 'Pen', chip = 'flags', side = 'right', c = 6}}
        local CHIPS = {{'MAIN', {'Box', 'Skeleton'}}, {'TEXTS', {'Name', 'Weapon', 'Distance'}},
            {'BARS / INFO', {'Health', 'Ammo', 'Flags'}}}
        local CHIPCOL = {box = {{'Box', {255, 255, 255}}}, skeleton = {{'Bones', {255, 255, 255}}},
            name = {{'Text', {255, 255, 255}}}, weapon = {{'Text', {255, 255, 255}}},
            distance = {{'Text', {154, 154, 154}}}, health = {{'Full', {153, 229, 106}}, {'Low', {124, 153, 70}}},
            ammo = {{'Full', {6, 247, 248}}, {'Low', {24, 135, 161}}},
            flags = {{'Encrypted', {252, 96, 100}}, {'Helmet', {130, 185, 255}}, {'Ammo', {240, 204, 109}},
            {'Chest', {130, 185, 255}}, {'250k', {131, 215, 136}}, {'Pen', {251, 208, 125}}}}
        local SIDES = {'left', 'top', 'right', 'bottom'}
        -- the target box for the panel progress p (0 closed, 1 open), in menu units: it shrinks to the room that is left
        function ESP.box(p)
            local t = 537 - max(30 * (1 - p), 147 * p)
            local h = floor((t - 151) / 2)
            local w = floor(.45 * h)
            return {floor(659.5 - w / 2), floor((t + 42) / 2 - h / 2), w, h}
        end
        -- where the parts of one side rest, in order. Bars always sit next to the box, texts outside of them
        function ESP.slots(side, ids, B, P, o)
            local bx, by, bw, bh = B[1], B[2], B[3], B[4]
            local off, n = 0, 0
            for _, b in ipairs(ids) do
                if P[b].bar then
                    o[b] = side == 'left' and {bx - 7 - off, by, 4, bh - 1} or side == 'right'
                        and {bx + bw + 3 + off, by, 4, bh - 1} or side == 'top' and {bx, by - 7 - off, bw - 1, 4}
                        or {bx, by + bh + 3 + off, bw - 1, 4}
                    off = off + 5
                end
            end
            for _, t in ipairs(ids) do
                if not P[t].bar then
                    local w, row = ceil(tw(P[t].text, 10)), floor(n * 14.1 + .65)
                    local cx = floor(bx + bw / 2 - w / 2)
                    n = n + 1
                    o[t] = side == 'left' and {bx - 9 - off - w, by + row, w + 4, 12} or side == 'right'
                        and {bx + bw + 4 + off, by + row, w + 4, 12} or side == 'top'
                        and {cx - 2, by - 16 - off - row, w + 4, 12} or {cx - 2, by + bh + 2 + off + row, w + 4, 12}
                end
            end
            return o
        end
        -- which side and place the cursor means; the resting places decide, never the animated ones
        function ESP.target(x, y, B, bar, rest, P)
            local nx, ny = (x - B[1] - B[3] / 2) / (B[3] / 2), (y - B[2] - B[4] / 2) / (B[4] / 2)
            local side
            if abs(nx) > abs(ny) then side = nx < 0 and 'left' or 'right' else side = ny < 0 and 'top' or 'bottom' end
            local ids = rest(side)
            local r, list = ESP.slots(side, ids, B, P, {}), {}
            for _, i in ipairs(ids) do
                if (P[i].bar ~= nil) == bar then insert(list, i) end
            end
            local hor, back, k = bar and (side == 'left' or side == 'right'),
                side == 'top' or (side == 'left' and bar), 1
            for _, i in ipairs(list) do
                local c = hor and r[i][1] + r[i][3] / 2 or r[i][2] + r[i][4] / 2
                local v = hor and x or y
                if (back and v < c) or (not back and v > c) then k = k + 1 end
            end
            return side, list[k]
        end
        function ESP.follow(r, t, k, snap)
            local far = 0
            for i = 1, 4 do
                r[i] = r[i] + (t[i] - r[i]) * (1 - exp(-k * dt))
                far = max(far, abs(t[i] - r[i]))
            end
            if far < snap then
                for i = 1, 4 do r[i] = t[i] end
            end
        end
        function ESP.make(card, o)
            o = o or {}
            local parts, id = o.parts or PARTS, o.id or 'esp'
            local P, first = {}, {on = {}, side = {left = {}, top = {}, right = {}, bottom = {}}}
            for _, p in ipairs(parts) do
                P[p.id] = p
                insert(first.side[p.side], p.id)
            end
            for _, g in ipairs(CHIPS) do
                for _, c in ipairs(g[2]) do first.on[c:lower()] = o.on and index(o.on, c:lower()) ~= nil or false end
            end
            uid = uid + 1
            local r = setmetatable({k = 'preview', id = id, uid = uid, text = 'ESP Preview', P = P, parts = parts,
                d = {pos = {}}, value = first, first = copy(first), chips = {}}, Item)
            local s = saved.values and saved.values[id]
            local good = type(s) == 'table' and type(s.side) == 'table' and type(s.on) == 'table'
            if good then
                for _, p in ipairs(parts) do
                    local n = 0
                    for _, q in ipairs(SIDES) do
                        if type(s.side[q]) ~= 'table' then s.side[q] = {} end
                        for i = #s.side[q], 1, -1 do
                            local known = false
                            for _, z in ipairs(parts) do
                                if z.id == s.side[q][i] then known = true end
                            end
                            if not known then remove(s.side[q], i) end
                        end
                        if index(s.side[q], p.id) then n = n + 1 end
                    end
                    if n ~= 1 then good = false end
                end
            end
            ui.values[id] = good and s or first
            ui.items[id] = r
            for c, list in pairs(CHIPCOL) do
                uid = uid + 1
                local i = setmetatable({k = 'part', id = id .. '_' .. c, uid = uid,
                    text = c:sub(1, 1):upper() .. c:sub(2), colors = {}}, Item)
                for j, q in ipairs(list) do i.colors[j] = {name = q[1], color = q[2]} end
                i.firstColors = F.full4(i.colors)
                local k = saved.colors and saved.colors[i.id]
                ui.colors[i.id] = k and #k == #list and k or copy(i.firstColors)
                ui.items[i.id] = i
                r.chips[c] = i
            end
            card.body = function(x, y) ESP.draw(r, x, y) end
            return r
        end
        local BONE = {{.5, .18, .5, .5}, {.12, .5, .2, .37}, {.2, .37, .27, .24}, {.27, .24, .5, .21},
            {.5, .21, .73, .24}, {.73, .24, .8, .37}, {.8, .37, .88, .5}, {.3, .95, .33, .73}, {.33, .73, .38, .53},
            {.38, .53, .5, .5}, {.5, .5, .62, .53}, {.62, .53, .67, .73}, {.67, .73, .7, .95}}
        function ESP.draw(r, cx0, cy0)
            local V, D, P, u = r:get(), r.d, r.P, r.uid
            local on = V.on
            local function col(c, i) return ui.colors[r.id .. '_' .. c][i or 1] end
            pushO(cx0 - 520, cy0 - 81)
            begin('esp' .. u, ROWZ)
            local p = tween('pv' .. u, r.open and 1 or 0, r.open and T.setOpen or T.setClose)
            local B, g = ESP.box(p), D.drag
            local mov = g and g.moved or false
            local dim, he = expo('pd' .. u, mov and 1 or 0, 14), tween('ph' .. u, mov and 1 or 0, 140)
            local lum = 1 - .65 * dim
            text('Right-click: settings  /  drag to move', 532, 126, 10, {90, 90, 90}, 1 - he)
            text('Drop it on a side or between others', 532, 126, 10, acc, .89 * he)
            -- the preview is laid out for a 279 px card (margins 12 on both sides), and is centered when its
            -- card is wider than that, which happens when the menu is stretched
            local ex = max(0, (F.cw - 279) / 2)
            pushO(ex, 0)
            local x, y = mx(), my()
            local function bar(i) return P[i].bar ~= nil end
            local function rest(s)
                local l = {}
                for _, i in ipairs(V.side[s]) do
                    if on[P[i].chip] and not (g and g.moved and g.id == i) then insert(l, i) end
                end
                return l
            end
            if g and not g.moved and (x - g.x)^2 + (y - g.y)^2 > 16 then g.moved = true end
            local side, before
            if g and g.moved then side, before = ESP.target(x, y, B, bar(g.id), rest, P) end
            local slots = {}
            for _, s in ipairs(SIDES) do
                local ids = rest(s)
                if side == s then
                    local k = #ids + 1
                    if before then
                        k = index(ids, before)
                    elseif bar(g.id) then
                        k = 1
                        for _, i in ipairs(ids) do
                            if bar(i) then k = k + 1 end
                        end
                    end
                    insert(ids, k, g.id)
                end
                ESP.slots(s, ids, B, P, slots)
            end
            local over = nil
            if not g and hot(521, 140, 277, 408) then
                for _, t in ipairs(r.parts) do
                    local q = D.pos[t.id]
                    if q and on[t.chip] then
                        local f, z = bar(t.id) and 2 or 0, q.r
                        if x >= z[1] - f and x < z[1] + z[3] + f and y >= z[2] - f and y < z[2] + z[4] + f then
                            over = t.id
                        end
                    end
                end
            end
            local boxHot = not over and not g and hot(B[1] - 2, B[2] - 2, B[3] + 4, B[4] + 4)
            local be, ba, sk = tween('pb' .. u, boxHot and 1 or 0, 150), tween('pa' .. u, on.box and 1 or 0, 200),
                tween('ps' .. u, on.skeleton and 1 or 0, 200)
            fill(B[1], B[2], B[3], B[4], 0, acc, .1 * be)
            frameBox(B[1], B[2], B[3], B[4], {22, 22, 22}, lum)
            frameBox(B[1], B[2], B[3], B[4], col('box'), ba * lum * (col('box')[4] or 1))
            do
                local c = col('skeleton')
                local a = sk * lum * (c[4] or 1)
                ring(B[1] + B[3] * .5, B[2] + B[4] * .12, B[4] * .055, c, a, 1)
                for _, b in ipairs(BONE) do
                    line(B[1] + B[3] * b[1], B[2] + B[4] * b[2], B[1] + B[3] * b[3], B[2] + B[4] * b[4], c, a, 1)
                end
            end
            local function openChip(c, yy) openRow(r.chips[c], 787, yy) end
            if over and M.press then
                used = true
                cap = 'esp'
                local z = D.pos[over].r
                D.drag = {id = over, x = x, y = y, fx = (x - z[1]) / z[3], fy = (y - z[2]) / z[4], moved = false}
            elseif over and rpress(true) then
                openChip(P[over].chip, y)
            elseif boxHot then
                if M.press then used = true end
                if rpress(true) then openChip((on.skeleton and not on.box) and 'skeleton' or 'box', y) end
            end
            if mov then
                local t = slots[g.id]
                local z = {t[1] + 1, t[2] + 1, t[3] - 2, t[4] - 2}
                if not D.ph then D.ph = copy(D.pos[g.id].home or t) end
                ESP.follow(D.ph, z, 22, 0)
            else
                D.ph = nil
            end
            local ph = D.ph or {B[1], B[2], 1, 1}
            fill(floor(ph[1]), floor(ph[2]), max(1, ph[3]), max(1, ph[4]), 2, acc, mov and .2 * dim or 0)
            local function draw(i, q, a)
                begin('ep' .. u .. i, ROWZ + (mov and g.id == i and 150 or 60))
                local X, Y, w, h, t = floor(q.r[1]), floor(q.r[2]), floor(q.r[3]), floor(q.r[4]), P[i]
                if not bar(i) then
                    fill(X, Y, w, h, 3, acc, g and 0 or .12 * a * tween('pe' .. u .. i, over == i and 1 or 0, 170,
                        E.outQuad))
                    local c = col(t.chip, t.c)
                    text(t.text, X + 2, Y + 10, 10, c, a * (c[4] or 1))
                else
                    local c0, c1, n0 = col(t.chip, 1), col(t.chip, 2), floor((max(w, h) - 2) * t.bar)
                    fill(X, Y, w, h, 0, K.black, .75 * a)
                    if h > w then
                        gradV(X + 1, Y + h - 1 - n0, 2, n0, c1, a, c0, a, 6)
                    else
                        gradH(X + 1, Y + 1, n0, 2, c0, a, c1, a, 6)
                    end
                end
                finish()
            end
            for _, t in ipairs(r.parts) do
                local i = t.id
                local v, s, q = on[t.chip], slots[i], D.pos[i]
                if not q and v then
                    q = {r = {s[1], s[2] + 6, s[3], s[4]}, a = 0}
                    D.pos[i] = q
                end
                if q then
                    q.a = v and 1 + (q.a - 1) * exp(-12 * dt) or q.a * exp(-14 * dt)
                    if not v and q.a < .02 then
                        D.pos[i] = nil
                    elseif not (mov and g.id == i) then
                        if s then
                            ESP.follow(q.r, s, 16, .3)
                            q.home = s
                        end
                        draw(i, q, q.a * lum)
                    end
                end
            end
            if mov then
                local q, t = D.pos[g.id], P[g.id]
                local up = side == 'left' or side == 'right'
                local w, h
                if bar(g.id) then
                    w = up and 4 or B[3] - 1
                    h = up and B[4] - 1 or 4
                else
                    w = tw(t.text, 10) + 4
                    h = 12
                end
                q.r = {x - g.fx * w, y - g.fy * h, w, h}
                draw(g.id, q, q.a)
            end
            if g and not M.down then
                if g.moved and side then
                    for _, s in ipairs(SIDES) do
                        local i = index(V.side[s], g.id)
                        if i then remove(V.side[s], i) end
                    end
                    local l = V.side[side]
                    insert(l, before and index(l, before) or #l + 1, g.id)
                    r:set(V)
                end
                D.drag = nil
            end
            -- the button slides down 12 px and fades while the panel rises over it; closing runs the same way back
            begin('eo' .. u, ROWZ + 230)
            pushA(1 - p)
            if F.drawButton('os' .. u, 532, 39 + ROOM + 12 * p, 255, 30, 'Open settings', not r.open and p < .6) then
                r.open = true
            end
            popA()
            local t0 = floor(69 + ROOM - 147 * p)
            local h = 69 + ROOM - t0
            if h > 1 then
                panel(532, t0, 255, h, T.rBox, K.field, K.soft)
                pushClip(532, t0, 255, h)
                for i, q in ipairs(CHIPS) do
                    i = i - 1
                    text(q[1], 544, t0 + 21 + 44 * i, 10, K.icon)
                    for j, l in ipairs(q[2]) do
                        local c, X, Y = l:lower(), 544 + 79 * (j - 1), t0 + 27 + 44 * i
                        local hv = r.open and hot(X, Y, 73, 24)
                        local o, e = tween('pc' .. u .. c, on[c] and 1 or 0, 140),
                            tween('pq' .. u .. c, hv and 1 or 0, T.text)
                        fill(X, Y, 73, 24, T.rChip, mixc(mixc(K.chipOff, K.chipHot, e), K.chipOn, o))
                        textC(l, X + 36.5, Y + 16, 10, mixc(mixc(K.low, {175, 175, 175}, e), {230, 230, 230}, o))
                        if press(hv) then
                            on[c] = not on[c]
                            r:set(V)
                        end
                        if rpress(hv) then openChip(c, Y + 12) end
                        say(hv, 'Click: on / off. Right-click: settings.')
                    end
                end
                local xh = r.open and hot(760, t0 + 5, 24, 24)
                F.cross(772, t0 + 17, mixc(K.icon, K.text, tween('px' .. u, xh and 1 or 0, T.text)))
                if press(xh) then r.open = false end
                popClip()
            end
            finish()
            finish()
            popO()
            popO()
        end
    end

    ---- 12 WINDOW -----------------------------------------------------------------
    local menu, storeFile, dirty, blocked = nil, nil, 0, nil

    -- [sidebar]
    do
        -- headings and rows of the sidebar; the rows move closer together when there are many
        local function navLayout()
            local groups = {}
            for _, p in ipairs(ui.pages) do
                local g
                for _, q in ipairs(groups) do
                    if q.name == p.group then g = q end
                end
                if not g then
                    g = {name = p.group, list = {}}
                    insert(groups, g)
                end
                insert(g.list, p)
            end
            local pitch, y = 53, 0
            repeat
                y = 111
                for i, g in ipairs(groups) do
                    if i > 1 then y = y + max(29, pitch - 6) end
                    g.y = y
                    y = y + max(30, 38 - (53 - pitch) * .4)
                    for j, p in ipairs(g.list) do
                        if j > 1 then y = y + pitch end
                        p.cy = y
                    end
                end
                pitch = pitch - 1
            until y + 17 <= menuH - 24 or pitch <= 20
            F.pill = min(35, pitch + 1)
            return groups
        end
        -- the slowly changing colour of the first letters
        function F.hue() return F.hsv2rgb(now * .15 % 1, .75, 1) end
        -- The title is not text: Matcha stretches its fonts when they are big, which looks soft. Its letters are built from boxes, rings and
        -- lines that sit on whole pixels, so they are sharp at every menu size and can have any color.
        -- A letter is its width and its parts; x to the right, y up from the baseline, capitals are 14 high, small letters 10.
        -- L/R x y0 y1: upright, x is its left/right edge   T/B y x0 x1: level, y is its top/bottom edge   O x y d: ring in a box of d
        -- A cx cy rx ry from to: part of a ring, in degrees   D x0 y0 x1 y1: slanted, the left edge at both ends   P x y: dot
        local GLYPH = {a = '10O0 0 10R10 0 10', b = '10O0 0 10L0 0 14', c = '9A5 5 5 5 48 312',
            d = '10O0 0 10R10 0 14', e = '10A5 5 5 5 0 312B3.8 1.2 9.8', f = '6L1.6 0 10.2A5.6 10 4 4 90 180T10 0 6',
            g = '10O0 0 10R10 0 10A5 0 5 4.4 215 360', h = '9.4L0 0 14A4.7 5.3 4.7 4.7 0 180R9.4 0 5.4',
            i = '2.4L0 0 10P0 11.8', j = '3.6R3.6 0 10P1.2 11.8A0 0 3.6 4 270 360',
            k = '9L0 0 14D1.7 4 5.7 10D6 0 3.1 6.2', l = '2.4L0 0 14',
            m = '15L0 0 10A4.35 5.65 4.35 4.35 0 180R8.7 0 5.7A10.65 5.65 4.35 4.35 0 180R15 0 5.7',
            n = '9.4L0 0 10A4.7 5.3 4.7 4.7 0 180R9.4 0 5.4', o = '10O0 0 10', p = '10O0 0 10L0 -4 10',
            q = '10O0 0 10R10 -4 10', r = '5.6L0 0 10A5 5 5 5 85 180',
            s = '8.4A4.2 6.9 4.2 3.1 25 270A4.2 3.1 4.2 3.1 -155 90',
            t = '6.4L1.6 3.6 13A5.2 3.6 3.6 3.6 180 270T10 0 6.2B0 5.1 6.4',
            u = '9.4L0 4.6 10A4.7 4.7 4.7 4.7 180 360R9.4 0 10', v = '9.6D3.55 0 0 10D3.55 0 7.1 10',
            w = '14.5D3 0 0 10D3 0 6 10D9 0 6 10D9 0 12 10', x = '9D0 0 6.2 10D6.2 0 0 10',
            y = '9.6D3.55 0 0 10D2.13 -4 7.1 10', z = '8.6T10 0 8.6B0 0 8.6D.1 1.5 5.4 8.5',
            A = '12.6D0 0 5 14D10 0 5 14B2.8 2.6 10',
            B = '10L0 0 14T14 0 5.8B5.9 0 5.8B0 0 5.8A5.7 9.95 4 4.05 -90 90A5.7 4.15 4.3 4.15 -90 90',
            C = '12.4A7 7 7 7 45 315', D = '12L0 0 14T14 0 5.1B0 0 5.1A5 7 7 7 -90 90',
            E = '9L0 0 14T14 0 9B5.9 0 8.2B0 0 9', F = '9L0 0 14T14 0 9B5.4 0 8.2', G = '14A7 7 7 7 45 360B5 7.4 14',
            H = '11.4L0 0 14R11.4 0 14B5.9 0 11.4', I = '2.4L0 0 14', J = '8R8 4 14A4 4 4 4 185 360',
            K = '11L0 0 14D1.8 5 7.8 14D7.9 0 3.7 7.8', L = '8.6L0 0 14B0 0 8.6',
            M = '14L0 0 14R14 0 14D5.65 3.5 .2 14D5.65 3.5 11.1 14', N = '11.6L0 0 14R11.6 0 14D8.7 0 .1 14',
            O = '14O0 0 14', P = '10L0 0 14T14 0 5.6B5 0 5.6A5.5 9.5 4.5 4.5 -90 90',
            Q = '14O0 0 14D10.6 -.6 7.4 4.4', R = '10.4L0 0 14T14 0 5.6B5 0 5.6A5.5 9.5 4.5 4.5 -90 90D7.5 0 4.4 6',
            S = '10A5 9.9 5 4.1 25 270A5 4.1 5 4.1 -155 90', T = '10.8T14 0 10.8L4.2 0 14',
            U = '10.8L0 5.3 14A5.4 5.4 5.4 5.4 180 360R10.8 5.3 14', V = '12.6D5 0 0 14D5 0 10 14',
            W = '18.2D4 0 0 14D4 0 7.8 14D11.8 0 7.8 14D11.8 0 15.7 14', X = '11.4D0 0 8.6 14D8.6 0 0 14',
            Y = '11.6L4.6 0 6.6D4.5 5.6 0 14D4.5 5.6 8.9 14', Z = '10.4T14 0 10.4B0 0 10.4D.1 1.5 7.4 12.5',
            ['0'] = '10.4A5.2 7 5.2 7 0 360', ['1'] = '5.8L3.4 0 14D0 9.9 3.4 14',
            ['2'] = '9.6A4.8 9.3 4.8 4.7 -38 170D.1 1.4 6.1 7.2B0 0 9.6',
            ['3'] = '9.6A4.7 9.9 4.5 4.1 -90 150A4.7 4.1 4.9 4.1 -150 90',
            ['4'] = '10.8R8.9 0 14B2.8 0 10.8D.1 4.4 5.4 14', ['5'] = '9.6T14 1 9L1 7 14A4.6 4.7 5 4.7 -148 122',
            ['6'] = '9.8O0 0 9.8D.5 6 4.8 14', ['7'] = '9.6T14 0 9.6D2.2 0 6.7 12.4',
            ['8'] = '10A5 10.1 4.4 3.9 0 360A5 4.2 5 4.2 0 360', ['9'] = '9.8O0 4.2 9.8D2.3 0 6.6 8',
            ['-'] = '6B5 0 6', ['.'] = '2.4P0 0', ['_'] = '9B-3 0 9', [' '] = '5'}
        local function glyph(ch)
            local g = GLYPH[ch]
            if type(g) == 'string' then
                local w, rest = g:match('^([%d%.]+)(.*)$')
                local q = {w = tonumber(w)}
                for op, l in rest:gmatch('(%a)([^%a]*)') do
                    local v = {op}
                    for n in l:gmatch('[^ ]+') do v[#v + 1] = tonumber(n) end
                    q[#q + 1] = v
                end
                GLYPH[ch] = q
                g = q
            end
            return g
        end
        -- t with letters of size z; X is the left edge and Y the baseline, on the screen. paint(i) gives the color of a letter; without it only the width is worked out
        function F.wordmark(t, X, Y, z, paint)
            local k, x = z * .0515 * sc, X
            local th, gap, big = max(1, px(2.4 * k)), px(z * .24 * sc), z * sc
            local function s(v) return px(v * k) end
            pushScreen(0, 0, 1)
            for i = 1, #t do
                local ch = t:sub(i, i)
                local g = glyph(ch)
                if paint then
                    local c = paint(i)
                    if not g then text(ch, x, Y, big, c) end
                    for _, o in ipairs(g or {}) do
                        local q, a, b, d, e = o[1], o[2], o[3], o[4], o[5]
                        if q == 'L' then
                            fill(x + s(a), Y - s(d), th, s(d) - s(b), 0, c)
                        elseif q == 'R' then
                            fill(x + s(a) - th, Y - s(d), th, s(d) - s(b), 0, c)
                        elseif q == 'T' then
                            fill(x + s(b), Y - s(a), s(d) - s(b), th, 0, c)
                        elseif q == 'B' then
                            fill(x + s(b), Y - s(a) - th, s(d) - s(b), th, 0, c)
                        elseif q == 'P' then
                            fill(x + s(a), Y - s(b) - th, th, th, 0, c)
                        elseif q == 'O' then
                            local w = s(d)
                            circle(x + s(a) + w / 2, Y - s(b) - w / 2, (w - th) / 2, c, 1, th)
                        elseif q == 'D' then
                            local h = s(e) - s(b)
                            local w = th * sqrt((s(d) - s(a))^2 + h * h) / max(1, h)
                            quad(x + s(d), Y - s(e), x + s(d) + w, Y - s(e), x + s(a) + w, Y - s(b), x + s(a),
                                Y - s(b), c)
                        elseif q == 'A' then
                            local l, r, u, v = s(a - d), s(a + d), s(b + e), s(b - e)
                            local cx, cy, rx, ry = x + (l + r) / 2, Y - (u + v) / 2, (r - l - th) / 2,
                                (u - v - th) / 2
                            local n = ceil((o[7] - o[6]) / 13)
                            local step = (o[7] - o[6]) / n
                            -- the pieces reach into each other, or their soft ends show
                            for j = 0, n - 1 do
                                local p0, p1 = math.rad(o[6] + j * step), math.rad(o[6] + (j + 1) * step)
                                local ax, ay, bx, by = cx + rx * cos(p0), cy - ry * sin(p0), cx + rx * cos(p1),
                                    cy - ry * sin(p1)
                                local m = .9 / max(.01, sqrt((bx - ax)^2 + (by - ay)^2))
                                local ux, uy = (bx - ax) * m, (by - ay) * m
                                line(ax - ux, ay - uy, bx + ux, by + uy, c, 1, th)
                            end
                        end
                    end
                end
                x = x + (g and s(g.w) or tw(ch, big)) + gap
            end
            popO()
            return x - gap - X
        end
        function F.sidebar()
            begin('title', 38)
            local t, z = str(ui.title), 25
            if #t > 40 then t = t:sub(1, 40) .. '...' end
            local function w() return F.wordmark(t, 0, 0, z) end
            while z > 12 and w() > 172 * sc do z = z - 1 end
            while #t > 4 and w() > 172 * sc do t = t:sub(1, -5) .. '...' end
            local n, hue = ui.rainbow or 0, F.hue()
            F.wordmark(t, px(gx + 100 * sc - w() / 2), px(gy + 61 * sc), z, function(i)
                return i <= n and hue or K.text
            end)
            finish()
            begin('side', 40)
            for _, g in ipairs(navLayout()) do
                if g.name ~= '' then
                    local gn = fitText(g.name, 10, 140)
                    text(gn, 25, g.y, 10, ui.groupColors[g.name] or K.low)
                    local a = 25 + tw(gn, 10) + 8
                    fill(a, g.y - 4, 177 - a, 1, 0, K.line)
                end
            end
            -- the edge in front hurries, the other one follows
            if ui.page then
                local ph = F.pill
                local ty, a = floor(ui.page.cy - ph / 2), an('nT')
                if a.to and a.to ~= ty then a.dir = ty > a.to and 1 or -1 end
                local dn = a.dir == 1
                local top, bot = round(tween('nT', ty, dn and T.pillTrail or T.pillLead,
                    dn and E.outQuart or E.outQuint)), round(tween('nB', ty + ph, dn and T.pillLead or T.pillTrail,
                    dn and E.outQuint or E.outQuart))
                panel(21, top, 159, bot - top, T.rBox, K.pill, K.soft)
                F.glowH(22, top + 1, 95, bot - top - 2, T.rBox - 1, acc, .12)
                for _, p in ipairs(ui.pages) do
                    local on, hv = p == ui.page, hot(21, p.cy - ph / 2, 159, ph)
                    local h, k = F.settle('nh' .. p.id, (hv or on) and 1 or 0, 12),
                        F.settle('na' .. p.id, on and 1 or 0, 14)
                    local dx = floor(2 * h + 2 * k)
                    fill(21, p.cy - ph / 2, 159, ph, T.rBox, K.white, on and 0 or .012 * h)
                    icon(p.icon, 42.5 + dx, p.cy - .5, 13, mixc(mixc(K.navIcon, K.text, h), acc, k))
                    liveText('np' .. p.id, fitText(str(p.name), 12, 110), 61 + dx, p.cy + 5, 12,
                        mixc(mixc(K.mut, K.text, h), acc, k))
                    if press(hv) and not on then ui:setPage(p) end
                end
            end
            finish()
        end
        -- the search box of the menu: every row of every page
        local function openFind()
            local all = {}
            local ok = {toggle = 1, slider = 1, dropdown = 1, textbox = 1, keys = 1, colors = 1, button = 1,
                range = 1, pad = 1, curve = 1}
            -- gate: a row inside of a closed group leads to the switch in front of the group
            local function walk(rows, page, gate, of)
                local prev = nil
                for _, r in ipairs(rows) do
                    if not r.off then
                        if r.rows then
                            local shut = not gate and r.when and not F.try(r.when)
                            if not shut or prev then walk(r.rows, page, gate or (shut and prev or nil), of) end
                        elseif r.pages then
                            for _, q in ipairs(r.pages) do walk(q.rows, page, gate, of) end
                            prev = r
                        elseif ok[r.k] then
                            insert(all, {text = (of or '') .. str(r.text), sub = str(page.name), item = gate or r})
                            prev = r
                        end
                        if r.sub then walk(r.sub.rows, page, gate, (of or '') .. str(r.text) .. ': ') end
                    end
                end
            end
            for _, p in ipairs(ui.pages) do
                for _, c in ipairs(p.cards) do
                    for _, t in ipairs(c.tab or {c}) do walk(t.rows, p) end
                end
            end
            F.closeSmall()
            openList({key = 'find', options = all, search = true, w = 250, side = true, has = function()
                return false
            end, choose = function(o)
                ui:go(o.item)
            end}, 212, 8, 8)
        end
        F.openFind = openFind
        function F.topbar()
            begin('top', 110)
            if F.wantFind then
                F.wantFind = nil
                if not PO.ask.open then openFind() end
            end
            -- the search box stays at the left of the content, the avatar at the right edge of the menu
            local ax = menuW - 35
            local hv = hot(221, 17, 110, 27)
            panel(221, 17, 110, 27, T.rBox, K.bg, mixc(K.soft, mixc(K.bg, acc, .6),
                .8 * tween('find', hv and 1 or 0, T.hover, E.outQuad)))
            text('Search', 229, 34, 10, K.low)
            icon('search', 319, 30, 8, mixc(K.bg, acc, .96))
            if press(hv) then openFind() end
            local av = hot(ax - 20, 10, 40, 40)
            disc(ax, 30, 15, K.soft)
            disc(ax, 30, 14, K.band)
            F.avatar(ax, 30)
            if press(av) then used = true end
            finish()
            -- the account popup opens under the cursor and closes shortly after the cursor has left it and everything it opened
            local p, child = PO.acct, false
            for _, n in ipairs({'list', 'pick'}) do
                if PO[n].open and PO[n].open.owner == 'acct' then child = true end
            end
            local keep = av or topL == LAY.acct or child or (listen and listen.r == MENUKEY) or cap == 'sv'
                or cap == 'hue' or cap == 'alp' or (ed and ed.id == 'acct_scale')
            if av and not p.open and not cap and not (PO.row.open or PO.list.open or PO.pick.open) then
                openPopup('acct', clamp(ax - 205, 8, max(8, menuW - 228)), 53, 53, 220, 248, {side = true})
            end
            local g = an('grace')
            g.t = keep and 0 or (g.t or 0) + dt * 1000
            if p.open and g.t > T.popGrace then F.closePopup('acct') end
        end
    end

    local camAt, vpAt = -9, -9
    function F.fit()
        local c = F.cam
        if not c or now - camAt > 1 then
            camAt = now
            local ok, q = pcall(function() return workspace.CurrentCamera end)
            if ok and q then F.cam, c = q, q end
        end
        if c and now - vpAt >= .25 then
            vpAt = now
            F.vp = c.ViewportSize
        end
        local v = c and F.vp
        if v and v.X > 0 and (v.X ~= W or v.Y ~= H) then
            W, H = v.X, v.Y
            for _, q in ipairs(ORDER) do F.closePopup(q) end
            -- a small window shrinks the menu, a bigger one gives the size back
            if ui.scale ~= ui.fitted then ui.big = ui.scale end
            ui.scale = min(ui.big, max(.5, floor(min(W / menuW, H / menuH) * 100) / 100))
            ui.fitted = ui.scale
        end
        if not menu or menu.auto then
            menu = {x = round((W - menuW * ui.scale) / 2), y = round(max(0, (H - menuH * ui.scale) / 2)), auto = true}
        else
            menu.x = clamp(menu.x, 60 - menuW * ui.scale, W - 60)
            menu.y = clamp(menu.y, 0, max(0, H - 60))
        end
    end

    function F.applyTheme()
        local t = THEMES[1]
        for _, q in ipairs(THEMES) do
            if q[1] == ui.theme then t = q end
        end
        for k, v in pairs(SURF) do
            K[k] = {clamp(t[2][1] + v - 9, 0, 255), clamp(t[2][2] + v - 9, 0, 255), clamp(t[2][3] + v - 9, 0, 255)}
        end
        for k, v in pairs(F.paint or {}) do K[k] = v end
        if not ui.custom then ui.accent = {t[3][1], t[3][2], t[3][3]} end
    end

    -- a theme is a name, a background and an accent; one with a known name is replaced
    function F.addTheme(name, bg, accent)
        for _, t in ipairs(THEMES) do
            if t[1] == name then
                t[2] = bg
                t[3] = accent
                return
            end
        end
        insert(THEMES, {name, bg, accent})
    end

    -- the round picture of the player: ui.avatar holds the bytes of a PNG, or a function that returns them
    function F.avatar(cx, cy)
        local b = ui.avatar and str(ui.avatar)
        if type(b) == 'string' and #b > 0 then
            picture('avatar' .. #b, cx - 14, cy - 14, 28, 28, 1, function() return b end, 14)
        end
    end
    local mouse, mouseT, oldL, oldR, primed, clickT, clickX, clickY, focus = nil, 0, false, false, false, -9, 0, 0,
        false

    -- reads mouse and keys once per frame and turns them into presses
    function F.poll()
        if not mouse or now - mouseT > 2 then
            mouseT = now
            pcall(function() mouse = game:GetService('Players').LocalPlayer:GetMouse() end)
        end
        local lx, ly = M.x, M.y
        if mouse then
            M.x = mouse.X or -999
            M.y = mouse.Y or -999
        end
        M.moved = lx ~= M.x or ly ~= M.y
        local act = true
        if rbxFn then act = rbxFn() and true or false end
        if not act then
            focus = false
            held = {}
            oldL = true
            oldR = true
            M.press = false
            if M.down then
                M.down = false
                if cap then
                    cap = nil
                    save()
                end
            end
            return
        end
        local L, Rb = ismouse1pressed() and true or false, ismouse2pressed() and true or false
        -- keys that are still down when the window comes back do not count
        if not focus then
            focus = true
            primed = nil
            oldL = true
            oldR = true
        end
        if L and not oldL or Rb and not oldR then F.act = F.act + 1 end
        if L and not oldL then
            M.press = true
            M.down = true
            M.dbl = now - clickT < .35 and abs(M.x - clickX) + abs(M.y - clickY) < 5
            clickT = M.dbl and -9 or now
            clickX = M.x
            clickY = M.y
            if listen then
                F.keyDown('LMB')
            elseif not ui.open or topL == -9 then
                held.LMB = true
                F.keyDown('LMB')
            end
        elseif not L then
            M.down = false
            held.LMB = nil
        end
        oldL = L
        local names = {}
        local all = ed ~= nil or listen ~= nil
        if all then
            names = VK
        else
            names[ui.key] = 1
            for _, l in pairs(ui.keys) do
                for _, b in ipairs(l) do
                    if b.key then names[b.key] = 1 end
                end
            end
            if ui.open then
                for _, n in ipairs({'ESC', 'PGUP', 'PGDN', 'UP', 'DOWN', 'ENTER'}) do names[n] = 1 end
            end
        end
        local combo = ui.open and not all and (F.isDown(162) or F.isDown(163))
        if combo then
            names.Z = 1
            names.Y = 1
            names.F = 1
        end
        local fresh = primed == nil or (all and not primed)
        primed = all
        if Rb and not oldR then
            if listen then
                F.keyDown('RMB')
            else
                if ui.open then M.rpress = true end
                if not ui.open or topL == -9 then
                    held.RMB = true
                    F.keyDown('RMB')
                end
            end
        elseif not Rb then
            held.RMB = nil
        end
        oldR = Rb
        local shift, ctrl = false, false
        if ed or listen then
            shift, ctrl = F.isDown(160) or F.isDown(161), F.isDown(162) or F.isDown(163)
        end
        for name in pairs(names) do
            local vk = name ~= 'RMB' and name ~= 'LMB' and VK[name]
            if vk then
                local down = F.isDown(vk)
                local was = held[name]
                if down and not was then
                    held[name] = (ed and not listen) and 'typed' or true
                    wait[name] = now + .42
                    F.act = F.act + 1
                    if not fresh and combo and (name == 'Z' or name == 'Y' or name == 'F') then
                        if name == 'F' then F.wantFind = true elseif not PO.ask.open then F.undo(name == 'Z') end
                    elseif not fresh then
                        if ed and not listen and ctrl and name == 'F' then
                            if ui.open and ed.id ~= 'search' then
                                F.stopEdit(true)
                                F.wantFind = true
                            end
                        elseif ed and not listen then
                            if not F.typeKey(name, ctrl, shift) and not ctrl then
                                local c = CHAR[name]
                                if c then
                                    F.typeText(shift and c[2] or c[1])
                                elseif name == ui.key then
                                    F.keyDown(name)
                                end
                            end
                        elseif not listen and PO.list.open and not PO.ask.open
                            and listKey(name) then elseif not listen and name == 'ESC'
                            and (PO.ask.open or PO.pick.open or PO.row.open or PO.acct.open) then
                            if PO.ask.open then
                                F.closePopup('ask')
                            elseif PO.pick.open then
                                F.closePopup('pick')
                            elseif PO.row.open then
                                F.closePopup('row')
                            else
                                F.closePopup('acct')
                            end
                        else
                            if ui.open and not listen and (name == 'PGDN' or name == 'PGUP') then
                                M.wheel = name == 'PGDN' and 180 or -180
                            elseif ui.open and not listen and (name == 'DOWN' or name == 'UP') then
                                M.wheel = name == 'DOWN' and 60 or -60
                            end
                            F.keyDown(name)
                        end
                    end
                elseif down and ui.open and not ed and not listen and now > (wait[name] or 0)
                    and (name == 'UP' or name == 'DOWN' or name == 'PGUP' or name == 'PGDN') then
                    wait[name] = now + .05
                    if not (PO.list.open and listKey(name)) then
                        M.wheel = ((name == 'UP' or name == 'PGUP') and -1 or 1) * (#name > 4 and 90 or 40)
                    end
                elseif down and ed and not listen and now > (wait[name] or 0) then
                    wait[name] = now + .04
                    if not F.typeKey(name, ctrl, shift) and not ctrl then
                        local c = CHAR[name]
                        if c then F.typeText(shift and c[2] or c[1]) end
                    end
                elseif not down then
                    held[name] = nil
                end
            end
        end
        -- the wheel cannot be read, but its button can: hold it and move
        if ui.open and not listen then
            local taken = ui.key == 'MMB'
            if not taken then
                for _, l in pairs(ui.keys) do
                    for _, b in ipairs(l) do
                        if b.key == 'MMB' then taken = true; break end
                    end
                    if taken then break end
                end
            end
            if not taken and F.isDown(VK.MMB) then
                if M.pan and M.y ~= ly then M.wheel = (M.y - ly) * 2 / ui.scale end
                M.pan = true
            else
                M.pan = false
            end
        else
            M.pan = false
        end
        for name in pairs(held) do
            if not names[name] and name ~= 'RMB' and name ~= 'LMB' and VK[name] and not F.isDown(VK[name]) then held[name] = nil end
        end
    end

    -- the topmost thing under the cursor gets it, everything below stays quiet
    function F.under(rect)
        topL = -9
        topW = nil
        for _, w in ipairs(ui.widgets) do
            if w.rect and F.inRect(w.rect) then
                topL = LAY.widget
                topW = w
            end
        end
        if F.inRect(ui.mark.rect) then
            topL = LAY.widget
            topW = ui.mark
        end
        if ui.open then
            if F.inRect(rect) then topL = LAY.menu end
            for _, q in ipairs(ORDER) do
                if PO[q].open and F.inRect(PO[q].rect) then topL = LAY[q] end
            end
            if PO.ask.open and topL >= LAY.menu then topL = LAY.ask end
        end
        for _, q in ipairs(notes) do
            if not q.out and F.inRect(q.rect) then topL = LAY.note end
        end
    end

    function F.window(A, s)
        if not ui.open then ghost = ghost + 1 end
        pushA(A)
        pushScreen(menu.x, menu.y + round(8 * (1 - A)), s)
        begin('win', 0)
        shadow(0, 0, menuW, menuH, 8, 16, .3)
        panel(0, 0, menuW, menuH, T.rPanel, K.bg, K.line)
        fill(200, 1, 1, menuH - 2, 0, K.line)
        fill(201, 60, menuW - 202, 1, 0, K.line)
        finish()
        F.topbar()
        F.sidebar()
        F.drawPages()
        begin('grip', 150)
        local gh = hot(menuW - 18, menuH - 18, 18, 18) or cap == 'grip'
        local gc = mixc(K.grip, K.text, tween('grip', gh and 1 or 0, T.hover))
        for i = 1, 3 do line(menuW - 3.76 - 4 * i, menuH - 4.24, menuW - 4.62, menuH - 3.38 - 4 * i, gc, 1, 1) end
        say(gh and not M.down, 'Drag to resize.')
        if press(hot(menuW - 18, menuH - 18, 18, 18)) then
            cap = 'grip'
            an('grip').d = {w = menuW, h = menuH, x = M.x, y = M.y}
        end
        finish()
        F.accountPopup()
        F.rowPopup()
        F.listPopup()
        F.pickPopup()
        F.askPopup()
        popO()
        popA()
        if not ui.open then ghost = ghost - 1 end
    end

    -- moving the menu by any empty spot, and resizing it by the corner
    function F.drag()
        if M.press and not used and not cap and topL == LAY.menu then
            cap = 'menu'
            an('mv').d = {M.x - menu.x, M.y - menu.y}
        end
        if cap == 'menu' then
            local q = an('mv').d
            menu.x = round(M.x - q[1])
            menu.y = round(M.y - q[2])
            menu.auto = false
        end
        -- the grip changes the size of the menu itself: right widens it, down makes it taller. Nothing is scaled here
        if cap == 'grip' then
            local q = an('grip').d
            if q then
                local s = ui.scale
                local w = round(clamp(q.w + (M.x - q.x) / s, 820, max(820, (W - menu.x) / s)))
                local h = round(clamp(q.h + (M.y - q.y) / s, 360, max(360, (H - menu.y) / s)))
                if w ~= menuW or h ~= menuH then
                    menuW, menuH = w, h
                    F.layout()
                    menu.auto = false
                    save()
                end
            end
        end
        if cap == 'cd' then
            local st = an('cd')
            local c = st.c
            if c then
                if M.down then
                    local s, cw = ui.scale, c.w or 279
                    -- the card body follows the cursor freely and is cut off at the menu edge, but the header
                    -- (the top 30 px strip: title, dots, arrow) always stays inside the menu
                    c.fx = clamp((M.x - menu.x) / s - st.ox, 201, max(201, menuW - cw - 4))
                    c.fy = clamp((M.y - menu.y) / s - st.oy, 61, max(61, menuH - 34))
                else
                    F.snapCard(c)
                    st.c = nil
                    cap = nil
                    save()
                end
            else
                cap = nil
            end
        end
        if not M.down and cap then
            if cap == 'menu' or cap == 'grip' then save() end
            cap = nil
        end
    end

    -- one frame: d seconds have passed. Everything is laid out, moved, tested against the mouse and drawn in one go
    local function frame(d)
        dt = d
        now = now + d
        tick = tick + 1
        F.live = ui.open
        F.poll()
        if F.fastIdle and not ui.open and not ed and not listen and not F.wantFind
            and not PO.ask.open and not PO.list.open and not PO.pick.open and not PO.row.open
            and not PO.acct.open and #notes == 0 and not ui.mark.on and not F.wAny and not F.wFade then
            local wOn = false
            for _, w in ipairs(ui.widgets) do
                if w.on then wOn = true; break end
            end
            if not wOn then
                F.fitT = (F.fitT or 0) + d
                if F.fitT >= .5 then
                    F.fitT = 0
                    F.fit()
                end
                -- drop a keyless entry left behind when the menu closed during key listening
                for _, l in pairs(ui.keys) do
                    for i = #l, 1, -1 do
                        if not l[i].key then remove(l, i) end
                    end
                end
                topL, ghost, tip = -9, 0, nil
                F.live = false
                M.press, M.rpress, M.dbl, M.wheel = false, false, false, 0
                return
            end
        end
        F.fastIdle = false
        F.fit()
        local clicked = M.press or M.rpress
        gx, gy, sc, alpha, layer, ghost, tip, used = 0, 0, 1, 1, 0, 0, nil, false
        clip = {0, 0, W, H}
        clips, alphas, offs, stack = {}, {}, {}, {}
        cur = nil
        acc = {ui.accent[1], ui.accent[2], ui.accent[3]}
        ui.now = acc
        local s, A = ui.scale, tween('menu', ui.open and 1 or 0, T.menu)
        local rect = {menu.x, menu.y, menuW * s, menuH * s}
        F.under(rect)
        if M.press then F.openFor = nil end
        if (M.press or M.rpress) and ed and not F.inRect(ed.rect)
            and not (ed.id == 'search' and topL == LAY.list) then
            F.stopEdit(true)
            F.act = F.act + 1
        end
        local before, waits = {}, listen
        for _, q in ipairs(ORDER) do before[q] = PO[q].open end
        layer = LAY.widget
        local list = assign({}, ui.widgets)
        local wz = OZ.widget
        local anyVis, anyFade = false, false
        for _, w in ipairs(list) do
            local wa = F.drawWidget(w, wz)
            if wa and wa > 0 then
                anyVis = true
                if wa < 1 then anyFade = true end
            end
            local q = scopes['w' .. w.id]
            wz = min(wz + (q and q.n or 0), OZ.mark - 80)
        end
        if topW ~= ui.mark then ghost = ghost + 1 end
        local ma = F.watermark()
        if ma and ma > 0 then
            anyVis = true
            if ma < 1 then anyFade = true end
        end
        if topW ~= ui.mark then ghost = ghost - 1 end
        F.guides()
        if F.guidesOn then anyVis = true end
        layer = 0
        if tick % 4 == 0 then F.cycle() end
        if A > 0 then F.window(A, s) end
        F.live = false
        -- a press closes every popup above the place it hit, unless that press just opened it
        if M.press or M.rpress then
            for _, q in ipairs(ORDER) do
                if PO[q].open and PO[q].open == before[q] and topL < LAY[q] then F.closePopup(q) end
            end
        end
        if M.press and waits and listen == waits then listen = nil end
        if listen and not listen.b.key and listen.r.k ~= 'menukey' and not PO.row.open then listen = nil end
        -- a new key that never got one is dropped again
        for _, l in pairs(ui.keys) do
            for i = #l, 1, -1 do
                if not l[i].key and not (listen and listen.b == l[i]) then remove(l, i) end
            end
        end
        F.drag()
        -- its field is not shown any more
        if ed then
            if ed.seen == false then F.stopEdit(true) else ed.seen = false end
        end
        gx, gy, sc = 0, 0, 1
        layer = LAY.note
        F.drawNotes()
        if #notes > 0 then anyVis = true end
        layer = 0
        F.tooltip(clicked)
        F.sweep()
        F.wAny, F.wFade = anyVis, anyFade
        F.fastIdle = (not ui.open) and A <= .001 and not anyVis and not anyFade
            and not F.guidesOn and #notes == 0 and not ed and not listen
        M.press = false
        M.rpress = false
        M.dbl = false
        M.wheel = 0
    end

    -- after every frame, also after one that failed: save, and give the game its input back
    function F.after(d)
        if dirty > 0 then
            dirty = dirty - d
            if dirty <= 0 then
                dirty = 0
                ui:write()
            end
        end
        -- the game gets no input while the menu is open
        local want = ui.open and ui.block
        if want ~= blocked then
            blocked = want
            pcall(setrobloxinput, not want)
        end
    end

    ---- 13 PUBLIC -----------------------------------------------------------------
    -- written a moment later, so dragging stays cheap
    save = function()
        if dirty <= 0 then dirty = .4 end
    end
    ui = {values = {}, keys = {}, colors = {}, items = setmetatable({}, {__index = nil}), order = {}, saved = {},
        pages = {}, widgets = {}, open = true, title = 'Menu', user = 'Player', status = '', theme = 'Dark',
        accent = {214, 112, 145}, custom = false, scale = 1, key = 'INS', keyNotes = true, widgetsOn = true,
        pins = {}, noteY = 56, block = true, rainbow = 0, keyNames = {}, groupColors = {}, err = nil}
    ui.mark = {on = true, parts = {function()
        return str(ui.title)
    end, F.clock, function()
        return fps .. ' fps'
    end, function()
        return str(ui.user)
    end}}

    function ui.mark:show(on)
        self.on = on ~= false
        save()
        return self
    end

    -- ui.order: every row in the order it was made
    do
        local raw = ui.items
        ui.items = setmetatable({}, {__index = raw, __newindex = function(_, k, v)
            if not raw[k] then insert(ui.order, v) end
            raw[k] = v
        end})
    end

    -- keeps a value of your own together with the menu's
    function ui:value(id, first)
        local v = saved.values and saved.values[id]
        if v ~= nil and type(v) == type(first) then
            self.values[id] = v
        elseif self.values[id] == nil then
            self.values[id] = copy(first)
        end
        return self.values[id]
    end

    function ui:addPage(o)
        local p = setmetatable(assign({icon = 'gear', group = ''}, o), Page)
        local base, i = p.id or F.slug(o.name), 2
        p.id = base
        local function used()
            for _, q in ipairs(self.pages) do
                if q.id == p.id then return true end
            end
        end
        while used() do
            p.id = base .. '_' .. i
            i = i + 1
        end
        p.cards = {}
        insert(self.pages, p)
        if not self.page or saved.page == p.id then self.page = p end
        return p
    end

    function ui:setPage(p)
        if type(p) == 'string' then
            for _, q in ipairs(self.pages) do
                if q.id == p then p = q end
            end
        end
        if type(p) ~= 'table' or p == self.page then return end
        seek = nil
        for _, q in ipairs({'row', 'list', 'pick'}) do F.closePopup(q) end
        F.stopEdit(true)
        self.page = p
        save()
    end

    function ui:go(item)
        if type(item) == 'string' then item = self.items[item] end
        local c = item and item.home and item.home.card
        if not c then return end
        self:setPage(c.page)
        c.open = true
        for _, f in ipairs(item.home.steps) do f() end
        local host, q = nil, item.home
        while q and not host do
            host = q.parent
            q = q.row and q.row.home
        end
        if host then
            F.openFor = nil
            self:go(host)
            F.openFor = F.openFor or host
            return
        end
        -- a row in a closed group: show the switch above the group
        local jumps = {toggle = 1, slider = 1, textbox = 1, keys = 1, colors = 1, dropdown = 1, button = 1, tabs = 1,
            range = 1, pad = 1, curve = 1}
        local function shut(r) return r.off or (r.when and not F.try(r.when)) end
        -- 'goto' is a reserved word in some Luas
        local r = item
        while r do
            if shut(r) then
                local l = r.home.rows
                local i = (index(l, r) or 1) - 1
                while i > 0 and (shut(l[i]) or not jumps[l[i].k]) do i = i - 1 end
                item = l[i] or r
            end
            r = r.home.row
        end
        seek = item
        F.seekT = .6
        save()
    end

    function ui:addWidget(o)
        local n = 1
        local function used()
            for _, q in ipairs(self.widgets) do
                if q.id == 'w' .. n then return true end
            end
        end
        while used() do n = n + 1 end
        local w = setmetatable(assign({id = 'w' .. n, title = 'Widget', on = true}, o), Widget)
        w._idv, w._idr = 'wv' .. w.id, 'wr' .. w.id
        local s = saved.widgets and saved.widgets[w.id]
        if s then
            w.x = s.x
            w.y = s.y
            if s.on ~= nil then w.on = s.on end
        end
        insert(self.widgets, w)
        return w
    end

    function ui:keyList(o)
        return self:addWidget(assign({id = 'keys', title = 'Keybinds', rows = F.keyRows}, o or {}))
    end

    -- gives every row a 'Show on screen' under its right-click
    function ui:pinList(o)
        self.pinned = self:addWidget(assign({id = 'pins', title = 'Pinned', rows = F.pinRows, when = function()
            return ui.open or #ui.pins > 0
        end}, o or {}))
        return self.pinned
    end

    -- a question with two buttons
    function ui:ask(o) return F.asks(o) end

    function ui:undo()
        F.undo(true)
        return self
    end

    function ui:redo()
        F.undo(false)
        return self
    end
    function ui:notify(o) return notify(o) end
    function ui:preview(card, o) return ESP.make(card, o) end

    function ui:setOpen(on)
        if self.open ~= on and self.onOpen then F.try(self.onOpen, on) end
        self.open = on
        if not on then
            F.stopEdit(true)
            listen = nil
            for _, q in ipairs(ORDER) do F.closePopup(q) end
            cap = nil
        end
        return self
    end

    function ui:setTheme(name)
        self.theme = name
        self.custom = false
        F.applyTheme()
        save()
        return self
    end

    function ui:setAccent(c)
        self.accent = {c[1], c[2], c[3]}
        self.custom = true
        save()
        return self
    end

    function ui:export()
        local w, folds, tabs = {}, {}, {}
        for _, q in ipairs(self.widgets) do
            if q.x and not q.gone then w[q.id] = {x = q.x, y = q.y, on = q.on} end
        end
        for _, p in ipairs(self.pages) do
            for _, c in ipairs(p.cards) do
                folds[c.id] = not c.open
                if c.tab then tabs[c.id] = c.cur end
            end
        end
        return copy({v = 2, keyNotes = self.keyNotes, widgetsOn = self.widgetsOn, values = self.values,
            keys = self.keys, colors = self.colors, saved = self.saved, pins = self.pins, theme = self.theme,
            accent = self.accent, custom = self.custom, scale = self.scale == self.fitted and self.big or self.scale,
            menuW = menuW, menuH = menuH,
            key = self.key, page = self.page and self.page.id, folds = folds, tabs = tabs, menu = menu, widgets = w,
            order = saved.order, mark = {x = self.mark.x, y = self.mark.y, on = self.mark.on}})
    end

    -- after your own code loaded something
    function ui:clearUndo()
        F.forgetSteps()
        return self
    end

    function ui:import(s)
        if type(s) ~= 'table' then return false end
        F.quietLog = true
        for id, v in pairs(s.values or {}) do
            local r, old = self.items[id], self.values[id]
            v = copy(v)
            if r and r.read then elseif r and r.edit then
                if type(v) == 'string' then
                    r.text = v
                    self.values[id] = v
                    if r.change then F.try(r.change, v, r) end
                end
            elseif type(v) == type(old) then
                if r then
                    r:set(v)
                elseif type(old) == 'table' then
                    for k in pairs(old) do old[k] = nil end
                    assign(old, v)
                else
                    self.values[id] = v
                end
            end
        end
        for _, p in ipairs(self.pages) do
            for _, c in ipairs(p.cards) do
                if s.folds and s.folds[c.id] ~= nil then c.open = not s.folds[c.id] end
                if c.tab and s.tabs and c.tab[s.tabs[c.id]] then c.cur = s.tabs[c.id] end
            end
        end
        for _, w in ipairs(self.widgets) do
            local q = s.widgets and s.widgets[w.id]
            if q and not w.gone then
                w.x = q.x
                w.y = q.y
                if q.on ~= nil then w.on = q.on end
            end
        end
        if s.mark then
            self.mark.x = s.mark.x
            self.mark.y = s.mark.y
            if s.mark.on ~= nil then self.mark.on = s.mark.on end
        end
        if s.saved then self.saved = copy(s.saved) end
        if s.order then saved.order = copy(s.order) end
        for _, p in ipairs(self.pages) do p.ordered = nil end
        if type(s.pins) == 'table' then self.pins = copy(s.pins) end
        if s.scale then self.scale = clamp(s.scale, .5, 1.5) end
        if s.menuW then menuW = clamp(s.menuW, 820, 1600) end
        if s.menuH then menuH = clamp(s.menuH, 360, 1200) end
        F.layout()
        for _, k in ipairs({'keyNotes', 'widgetsOn'}) do
            if s[k] ~= nil then self[k] = s[k] end
        end
        for id, v in pairs(s.keys or {}) do
            if self.keys[id] then self.keys[id] = copy(v) end
        end
        for id, v in pairs(s.colors or {}) do
            if self.colors[id] and #self.colors[id] == #v then self.colors[id] = copy(v) end
        end
        if s.theme then self.theme = s.theme end
        if s.custom ~= nil then self.custom = s.custom end
        if s.custom and s.accent then self.accent = copy(s.accent) end
        F.applyTheme()
        if s.key then self.key = s.key end
        F.quietLog = false
        F.forgetSteps()
        save()
        return true
    end

    function ui:write()
        if storeFile then
            pcall(function() writefile(storeFile, game:GetService('HttpService'):JSONEncode(self:export())) end)
        end
    end

    -- 26 x 26 hex digits, 0 = empty, f = full
    function ui:icon(name, mask)
        ASSET.icons[name] = mask
        return self
    end
    function ui:stats() return {made = R.made, writes = R.writes, ms = self.ms or 0} end

    function ui:stop()
        if self.stopped then return end
        if F.busy then
            F.stopSoon = true
            return
        end
        self.stopped = true
        if self.conn then
            pcall(function() self.conn:Disconnect() end)
        end
        if dirty > 0 then self:write() end
        pcall(setrobloxinput, true)
        local all = {}
        for _, s in pairs(scopes) do
            for _, o in ipairs(s.list) do
                if o then insert(all, o) end
            end
        end
        for _, f in pairs(free) do
            for _, o in ipairs(f) do insert(all, o) end
        end
        scopes = {}
        free = {}
        for _, o in ipairs(all) do
            pcall(function() o.d.Visible = false end)
        end
        for _, o in ipairs(all) do
            pcall(function() o.d:Remove() end)
        end
        if _G[NAME .. '_ui'] == self then _G[NAME .. '_ui'] = nil end
    end
    ui.draw = {fill = fill, quad = quad, panel = panel, frame = frameBox, gradH = gradH, gradV = gradV, disc = disc,
        ring = ring, shadow = shadow, line = line, text = text, textR = textR, textC = textC, width = tw, icon = icon,
        pushClip = pushClip, popClip = popClip, pushA = pushA, popA = popA, hot = hot, press = press,
        drag = F.dragging, say = say, tween = tween, linear = linear, expo = expo, mix = mixc, colors = K,
        accent = function()
        return acc
    end}

    -- a state file with wrong types must not break the menu: whatever does not fit is left out
    function F.sound(s)
        local n = 'number'
        local function rgb(c)
            return type(c) == 'table' and type(c[1]) == n and type(c[2]) == n and type(c[3]) == n
                and (c[4] == nil or type(c[4]) == n)
        end
        for k, t in pairs({values = 'table', keys = 'table', colors = 'table', folds = 'table', tabs = 'table',
            widgets = 'table', menu = 'table', mark = 'table', saved = 'table', pins = 'table', accent = 'table',
            order = 'table',
            scale = n, menuW = n, menuH = n, theme = 'string', key = 'string'}) do
            if type(s[k]) ~= t then s[k] = nil end
        end
        if s.scale then s.scale = clamp(s.scale, .5, 1.5) end
        if s.key and not VK[s.key] then s.key = nil end
        if not rgb(s.accent) then
            s.accent = nil
            s.custom = nil
        end
        if s.menu and not (type(s.menu.x) == n and type(s.menu.y) == n) then s.menu = nil end
        if s.mark and not (type(s.mark.x) == n and type(s.mark.y) == n) then
            s.mark.x = nil
            s.mark.y = nil
        end
        for i = #(s.saved or {}), 1, -1 do
            if not rgb(s.saved[i]) then remove(s.saved, i) end
        end
        for id, w in pairs(s.widgets or {}) do
            if type(w) ~= 'table' or type(w.x) ~= n or type(w.y) ~= n then s.widgets[id] = nil end
        end
        for id, l in pairs(s.keys or {}) do
            local good = type(l) == 'table'
            if good then
                for _, b in pairs(l) do
                    if type(b) ~= 'table' or type(b.key or '') ~= 'string' or b.key and not VK[b.key] then
                        good = false
                    end
                end
            end
            if not good then s.keys[id] = nil end
        end
        for id, l in pairs(s.colors or {}) do
            local good = type(l) == 'table'
            if good then
                for _, c in pairs(l) do
                    if not rgb(c) then good = false end
                end
            end
            if not good then s.colors[id] = nil end
        end
        return s
    end

    -- o: title, user, status, key, theme, accent, scale, cfg (your own table for the values), store (name of the file the state is kept in), block (false: the game keeps its input)
    local function create(o)
        o = o or {}
        -- the library fills user and avatar by itself when the script does not pass them
        local playersSvc = game:GetService('Players') or game.Players
        local player = playersSvc and playersSvc.LocalPlayer
        if player then
            -- Automatically use the Roblox username
            if o.user == nil then
                o.user = player.Name
            end
            -- Automatically retrieve the Roblox profile picture (blocking, once, at create)
            if o.avatar == nil and player.UserId then
                pcall(function()
                    local apiUrl = 'https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds='
                        .. tostring(player.UserId)
                        .. '&size=150x150&format=Png&isCircular=false'

                    local response = httpget(apiUrl)
                    local data = game:GetService('HttpService'):JSONDecode(response)

                    assert(data.data and data.data[1] and data.data[1].imageUrl,
                        'Avatar URL not found')

                    o.avatar = httpget(data.data[1].imageUrl)
                end)
            end
        end
        assert(not ui.conn, NAME .. ': load the library again before a second create')
        local old = _G[NAME .. '_ui']
        if old then
            pcall(function() old:stop() end)
        end
        _G[NAME .. '_ui'] = ui
        if o.font then assign(FONT, o.font) end
        if o.motion then assign(T, o.motion) end
        if o.colors then F.paint = o.colors end
        for _, t in ipairs(o.themes or {}) do F.addTheme(t[1], t[2], t[3]) end
        if o.cfg then ui.values = o.cfg end

        -- one folder per game: <folder>/<game>/configs and <folder>/<game>/<store>.json
        local function pickGame(g)
            if type(g) == 'function' then
                local ok, v = pcall(g)
                if ok then g = v end
            end
            if g == nil or g == '' then
                local ok, v = pcall(function() return getgamename and getgamename() end)
                if ok and type(v) == 'string' and v ~= '' then g = v end
            end
            g = tostring(g or 'Unknown')
            g = g:gsub('[\\/:*?"<>|]', ''):gsub('^%s+', ''):gsub('%s+$', '')
            if g == '' then g = 'Unknown' end
            return g
        end
        local baseDir = o.folder or NAME
        local gameDir = baseDir .. '/' .. pickGame(o.game)
        ui.gameDir = gameDir

        if o.store then
            local dir = gameDir
            storeFile = dir .. '/' .. o.store .. '.json'
            pcall(function()
                if not isfolder(baseDir) then makefolder(baseDir) end
                if not isfolder(dir) then makefolder(dir) end
            end)
            pcall(function()
                if isfile(storeFile) then
                    local s = game:GetService('HttpService'):JSONDecode(readfile(storeFile))
                    if type(s) == 'table' and s.v == 2 then saved = F.sound(s) end
                end
            end)
        end
        for _, k in ipairs({'title', 'user', 'status', 'key', 'theme', 'scale', 'noteY', 'block', 'rainbow',
            'keyNames', 'avatar', 'opacity', 'game'}) do
            if o[k] ~= nil then ui[k] = o[k] end
        end
        if o.accent then
            ui.accent = copy(o.accent)
            ui.custom = true
        end
        for _, k in ipairs({'theme', 'scale', 'key', 'custom', 'keyNotes', 'widgetsOn'}) do
            if saved[k] ~= nil then ui[k] = saved[k] end
        end
        if saved.custom and saved.accent then ui.accent = saved.accent end
        if saved.saved then ui.saved = saved.saved end
        if saved.pins then ui.pins = saved.pins end
        if saved.menu and saved.menu.x then menu = saved.menu end
        if saved.menuW then menuW = clamp(saved.menuW, 820, 1600) end
        if saved.menuH then menuH = clamp(saved.menuH, 360, 1200) end
        F.layout()
        if saved.mark then
            ui.mark.x = saved.mark.x
            ui.mark.y = saved.mark.y
            if saved.mark.on ~= nil then ui.mark.on = saved.mark.on end
        end
        F.applyTheme()
        local cfgInit, cfgSetup = false, nil
        if o.configs ~= false then
            local cf = type(o.configs) == 'table' and o.configs or {}
            local cfgFolder = cf.folder or gameDir
            local cfgDir = cfgFolder .. '/configs'
            local function cfgPath(n) return cfgDir .. '/' .. n .. '.json' end
            local function defPath() return cfgDir .. '/default.txt' end
            local function cfgList()
                local out = {}
                pcall(function()
                    for _, f in ipairs(listfiles(cfgDir) or {}) do
                        local base = f:match('([^/\\]+)$') or f
                        local n = base:match('^(.+)%.json$')
                        if n then insert(out, n) end
                    end
                end)
                table.sort(out)
                return out
            end
            local function cfgDefault()
                local n = ''
                pcall(function()
                    if isfile(defPath()) then n = readfile(defPath()) or '' end
                end)
                return n ~= '' and n or nil
            end
            cfgSetup = function()
                pcall(function()
                    if not isfolder(baseDir) then makefolder(baseDir) end
                    if not isfolder(cfgFolder) then makefolder(cfgFolder) end
                    if not isfolder(cfgDir) then makefolder(cfgDir) end
                end)
                local page
                for _, p in ipairs(ui.pages) do
                    if p.id == (cf.id or 'configs') then page = p end
                end
                if not page then
                    -- id stays 'configs' so previously saved page state still resolves
                    page = ui:addPage({id = cf.id or 'configs', name = cf.name or 'Settings',
                        icon = cf.icon or 'configs', group = cf.group or 'Menu'})
                end
                -- menu card on the left: keybind list + watermark
                local settingsCard = page:card({title = cf.settingsTitle or 'Menu'})
                local kl
                for _, w in ipairs(ui.widgets) do
                    if w.id == 'keys' then kl = w end
                end
                if not kl then kl = ui:keyList() end
                settingsCard:toggle({id = 'cfg_keylist', text = 'Keybinds List', value = true,
                    read = function() return kl.on end,
                    write = function(v) kl:show(v) end,
                    tip = 'Shows the list of bound keys on screen.'})
                settingsCard:toggle({id = 'cfg_watermark', text = 'Watermark', value = true,
                    read = function() return ui.mark.on end,
                    write = function(v) ui.mark:show(v) end})
                local WMPARTS = {
                    {key = 'title', fn = function() return str(ui.title) end},
                    {key = 'user', fn = function() return str(ui.user) end},
                    {key = 'display', fn = function()
                        local ok, v = pcall(function()
                            local pl = game:GetService('Players').LocalPlayer
                            return pl and pl.DisplayName
                        end)
                        return ok and v and tostring(v) or str(ui.user)
                    end},
                    {key = 'game', fn = function()
                        local g = ui.game
                        if type(g) == 'function' then return tostring(str(g)) end
                        return g ~= nil and tostring(g) or ''
                    end},
                    {key = 'clock', fn = F.clock},
                    {key = 'ping', fn = function()
                        local ok, v = pcall(GetPingValue)
                        if ok and tonumber(v) then return round(v) .. ' ping' end
                        return ''
                    end},
                    {key = 'fps', fn = function() return fps .. ' fps' end},
                }
                local function buildParts(sel)
                    local out = {}
                    for _, p in ipairs(WMPARTS) do
                        if type(sel) ~= 'table' or sel[p.key] then insert(out, p.fn) end
                    end
                    return out
                end
                local wmGroup = settingsCard:group(function() return ui.mark.on end)
                local sess
                for _, w in ipairs(ui.widgets) do
                    if w.id == 'session' then sess = w end
                end
                if not sess then
                    sess = ui:addWidget({id = 'session', title = 'Session', on = false, x = 20, y = 120, rows = function()
                        local tt, n = math.floor(os.clock()), 0
                        for _, r in ipairs(ui.order) do
                            if r.k == 'toggle' and r:get() then n = n + 1 end
                        end
                        return {{left = 'Time', right = math.floor(tt / 60) .. ':' .. string.format('%02d', tt % 60),
                            color = ui.draw.colors.text}, {left = 'Rows switched on', right = tostring(n)},
                            {left = 'Volume', right = math.floor((ui.values.volume or 0) + .5) .. ' %',
                            bar = (ui.values.volume or 0) / 100},
                            {left = 'Menu', right = string.format('%.2f ms', ui:stats().ms), graph = function()
                            return ui:stats().ms
                        end}}
                    end})
                end
                wmGroup:toggle({id = 'cfg_session', text = 'Session Info',
                    read = function() return sess.on end,
                    write = function(v) sess:show(v) end,
                    tip = 'Shows a session info widget on screen.'})
                wmGroup:dropdown({id = 'cfg_wm_parts', text = 'Watermark Info', multi = true,
                    options = {'title', 'user', 'display', 'game', 'clock', 'ping', 'fps'},
                    value = {'title', 'clock', 'fps', 'user'},
                    tip = 'What to show in the watermark.',
                    change = function(sel)
                        ui.mark.parts = buildParts(sel)
                    end})
                ui.mark.parts = buildParts(ui.values.cfg_wm_parts)

                local card = page:card({title = cf.title or 'Configs', side = 'right'})
                local selDD, nameTB, defBtn
                local function refreshSel()
                    if selDD then selDD:setOptions(cfgList()) end
                end
                local function refreshDef()
                    if defBtn then
                        local cur = ui.values.cfg_selected
                        defBtn:setText(cur and cur ~= '' and cur == cfgDefault() and 'Remove Default'
                            or 'Make Default')
                    end
                end
                selDD = card:dropdown({id = 'cfg_selected', text = 'Configs', options = cfgList(),
                    change = function(v)
                        if nameTB and v and v ~= '' then nameTB:set(v) end
                        refreshDef()
                    end})
                nameTB = card:textbox({id = 'cfg_name', text = 'Name', placeholder = 'config name...',
                    value = '', max = 60})
                card:button({id = 'cfg_save', text = 'Save', click = function()
                    local nm = ui.values.cfg_name
                    if type(nm) ~= 'string' or nm == '' then
                        ui:notify({title = 'Configs', text = 'Enter a config name first.',
                            kind = 'warn', tag = 'cfg'})
                        return
                    end
                    local ok = pcall(function()
                        writefile(cfgPath(nm), game:GetService('HttpService'):JSONEncode(ui:export()))
                    end)
                    if ok then
                        refreshSel()
                        selDD:set(nm)
                        refreshDef()
                        ui:notify({title = 'Configs', text = 'Saved ' .. nm, kind = 'ok', tag = 'cfg'})
                    else
                        ui:notify({title = 'Configs', text = 'Failed to save ' .. nm,
                            kind = 'bad', tag = 'cfg'})
                    end
                end})
                card:button({id = 'cfg_load', text = 'Load', click = function()
                    local nm = ui.values.cfg_selected
                    local p = nm and nm ~= '' and cfgPath(nm)
                    if p and isfile(p) then
                        local ok, data = pcall(function()
                            return game:GetService('HttpService'):JSONDecode(readfile(p))
                        end)
                        if ok and ui:import(data) then
                            ui:notify({title = 'Configs', text = 'Loaded ' .. nm,
                                kind = 'ok', tag = 'cfg'})
                        else
                            ui:notify({title = 'Configs', text = 'Failed to load ' .. nm,
                                kind = 'bad', tag = 'cfg'})
                        end
                    else
                        ui:notify({title = 'Configs', text = 'No config selected.',
                            kind = 'warn', tag = 'cfg'})
                    end
                end})
                card:button({id = 'cfg_delete', text = 'Delete', danger = true,
                    confirm = 'Delete this config?', yes = 'Delete', click = function()
                    local nm = ui.values.cfg_selected
                    local p = nm and nm ~= '' and cfgPath(nm)
                    if p and isfile(p) then
                        pcall(function() delfile(p) end)
                        if nm == cfgDefault() then pcall(function() delfile(defPath()) end) end
                        refreshSel()
                        selDD:set('')
                        refreshDef()
                        ui:notify({title = 'Configs', text = 'Deleted ' .. nm,
                            kind = 'off', tag = 'cfg'})
                    else
                        ui:notify({title = 'Configs', text = 'No config selected.',
                            kind = 'warn', tag = 'cfg'})
                    end
                end})
                defBtn = card:button({id = 'cfg_default', text = 'Make Default', click = function()
                    local nm = ui.values.cfg_selected
                    if type(nm) ~= 'string' or nm == '' or not isfile(cfgPath(nm)) then
                        ui:notify({title = 'Configs', text = 'Select a config first.',
                            kind = 'warn', tag = 'cfg'})
                        return
                    end
                    if nm == cfgDefault() then
                        pcall(function() delfile(defPath()) end)
                        ui:notify({title = 'Configs', text = nm .. " won't load on start",
                            kind = 'off', tag = 'cfg'})
                    else
                        pcall(function() writefile(defPath(), nm) end)
                        ui:notify({title = 'Configs', text = nm .. ' will load on start',
                            kind = 'ok', tag = 'cfg'})
                    end
                    refreshDef()
                end})
                refreshDef()
                -- load the default config now that all user rows exist
                local dn = cfgDefault()
                if dn and isfile(cfgPath(dn)) then
                    local ok, data = pcall(function()
                        return game:GetService('HttpService'):JSONDecode(readfile(cfgPath(dn)))
                    end)
                    if ok and type(data) == 'table' then
                        ui:import(data)
                        if selDD then selDD:set(dn) end
                        refreshDef()
                    end
                end
            end
        end
        ui.conn = game:GetService('RunService').RenderStepped:Connect(function(d)
            if not cfgInit then
                cfgInit = true
                if cfgSetup then F.try(cfgSetup) end
            end
            if ui.stopped then return end
            d = clamp(tonumber(d) or 0, 0, .05)
            fpsN = fpsN + 1
            fpsT = fpsT + d
            if fpsT >= .5 then
                fps = round(fpsN / fpsT)
                fpsN = 0
                fpsT = 0
            end
            -- stop() from a button waits until the frame is over
            local t = os.clock()
            F.busy = true
            local ok, e = pcall(frame, d)
            pcall(F.after, d)
            F.busy = false
            if F.stopSoon then
                ui:stop()
                return
            end
            if not ok then
                F.oops = tostring(e)
                M.press = false
                M.rpress = false
                M.wheel = 0
                if not M.down then cap = nil end
                if not ui.open then F.sweep() end
            end
            if F.oops then
                ui.err = F.oops
                F.oops = nil
                if not F.told[ui.err] then
                    F.told[ui.err] = true
                    print(NAME .. ': ' .. ui.err)
                end
            end
            ui.ms = (ui.ms or 0) * .95 + (os.clock() - t) * 1000 * .05
        end)
        return ui
    end
    return {name = NAME, create = create, ui = ui, themes = THEMES, addTheme = F.addTheme, colors = K, motion = T,
        font = FONT, icons = ASSET.icons, keys = VK, textWidth = tw, curve = F.curve,
        test = {M = M, AN = AN, PO = PO, R = R, held = held, notes = notes, rect = function()
        return menu
    end, edit = function()
        return ed
    end}}
end)()

-- loadstring loses return values, so the library is also kept here
_G[NAME] = Library
