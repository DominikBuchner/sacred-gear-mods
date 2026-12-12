-- Companions: the portraits under the game's own, drawn with gear.ui's immediate drawing (they are always on screen).
-- A click (or A on the controller, each is a D-pad stop) plays that hero.

local ai = require('ai')

local M = {}

-- env: play(c), name_of(c), setting(id, fallback), key_hint(id), CLASS_LABEL
function M.new(env)
    local ui, party = gear.ui, gear.party
    local cfg = gear.config
    local setting = env.setting

    -- The portrait ring: grey where health is lost, red for what is left, filled from the bottom as the game's ring does.
    local RING_TOP, RING_BOTTOM, RH = 0.09, 0.95, 108
    local PW, ROW = 96, 132
    local CW = PW + 6
    -- The game's pictures: the grey ring, the red one, the experience beads and their filling.
    local RING, RED, BEADS, FILL = 42, 41, 66, 67
    local READ_EVERY = 0.1          -- the pace of the game's own world (life, experience)

    local sizes = {}
    local function size_of(id)
        local s = sizes[id]
        if not s then
            local i = ui.image_info(id)
            if not i then return 0, 0 end
            s = {i.width, i.height}
            sizes[id] = s
        end
        return s[1], s[2]
    end

    -- Experience toward the next level: the game's levels (gear's experience_range), cached per hero and level.
    local xp_cache = {}
    local function xp_fraction(c)
        if not c.experience_range then return 0 end
        local lvl = c:level() or 0
        local e = xp_cache[c.id]
        if not e or e.level ~= lvl then
            local _, from, to = c:experience_range()
            e = {level = lvl, from = from, to = to}
            xp_cache[c.id] = e
        end
        local now = c:experience() or 0
        if not e.from or not e.to or e.to <= e.from then return 0 end
        return math.min(1, math.max(0, (now - e.from) / (e.to - e.from)))
    end

    local mercs = 0     -- the game's mercenaries in its own column (read with the heroes)

    -- Where the column goes: under the game's own portraits (its UI_WND_MERC at the screen's right edge).
    local function column_place()
        local w = ui.window('UI_WND_MERC')
        local x, y
        if w and w.drawn then
            -- the window's own place, not what it drew last frame (its portraits shake when the hero takes heavy damage, and
            -- the column slid sideways with them); its rows: the hero you play and each mercenary
            x = (w.x or 0) + (w.frame_x or 0)
            y = (w.y or 0) + (w.frame_y or 0) + 16 + (1 + mercs) * ROW
        elseif w then
            local st = ui.state()
            x, y = (st.screen_right or 1024) - PW, 16
        else
            return nil
        end
        return math.floor(x + 0.5), math.floor(y + 0.5) - 2
    end

    local heroes, read_at, placed_at, rect = {}, -1, nil, nil
    -- Nothing is allocated per frame: the option tables and the boxes are kept, the group's version string is made anew only
    -- when something it names changed.
    local panel_opts = {bare = true, min_width = 1, min_height = 1}
    local version, layout, changed = '', {}, true

    local function read()
        heroes, changed = {}, true
        mercs = #ai.mercenaries()
        for i, c in ipairs(party.companions()) do
            local dead = c:is_dead()
            local hp, max = c:hp() or 0, c:max_hp() or 1
            local frac = dead and 0 or math.min(1, math.max(0, hp / math.max(1, max)))
            local top = frac >= 1 and 0 or RING_TOP + (1 - frac) * (RING_BOTTOM - RING_TOP)
            heroes[i] = {
                c = c, dead = dead, image = c:portrait(), level = tostring(c:level() or ''),
                xp = math.floor(71 * xp_fraction(c) + 0.5), red = frac > 0 and math.floor(RH - top * RH + 0.5) or 0,
                tip = env.name_of(c) .. ' (' .. (env.CLASS_LABEL[c:class() or ''] or '?') .. ', level ' .. tostring(c:level())
                    .. ')\n' .. (dead and 'Fallen' or ('Click to play' .. env.key_hint('next'))),
            }
            local h = heroes[i]
            h.id, h.region, h.x, h.y, h.hover = 'pt' .. c.id, {tooltip = h.tip}, 0, 0, false
        end
    end

    local function cell(h, sx, sy, s, hover)
        -- a box of the cell's own 96 x 132 units at (ux, uy), scaled
        local function image(id, ux, uy, uw, uh, color, crop)
            if not uw then uw, uh = size_of(id) end
            ui.image(id, sx + ux * s, sy + uy * s, uw * s, uh * s, {color = color, crop = crop})
        end
        image(RING, 0, 0, nil, nil, hover and 0xD9FFFFFF or nil)
        local rw, rh = size_of(RED)
        if h.red > 0 and rh > 0 then
            -- the red ring's lower part: its bottom on the ring's
            image(RED, 0, RH - rh, rw, rh, nil, {0, math.max(0, 1 - h.red / rh), 1, 1})
        end
        if h.image then image(h.image, 8, 20, 66, 72, h.dead and 0x73FFFFFF or nil) end
        image(BEADS, 7, 105)
        local fw, fh = size_of(FILL)
        if h.xp > 0 and fw > 0 then image(FILL, 8, 106, fw, fh, nil, {0, 0, math.min(1, h.xp / fw), math.min(1, 7 / fh)}) end
        ui.text(h.level, sx + 12 * s, sy + 78 * s, {size = 12 * s, color = 0xFFE8C878})
    end

    local P = {}

    -- Other mods draw beside the portraits (Buff watch):
    --   local ask = {room = 68, below = 64}; gear.emit('companions.portraits', ask)
    -- For as long as it is asked for, `room` (at a portrait size of 100) is kept free left of every portrait; in a grid or a
    -- line placed by hand, more than one portrait wide, `below` is kept free under each instead. The answer:
    -- ask.list = {{id = creature id, x, y, below = bool}, ...} of the portraits on screen, ask.scale and ask.version (a new
    -- number when any of that changed). The tables are the portraits' own: read them, keep nothing.
    local room, under, asked_at = 0, 0, -1
    local places = {list = {}, scale = 1, version = 0}
    local function place_count(n)
        local list = places.list
        for i = #list, n + 1, -1 do list[i], places.version = nil, places.version + 1 end
    end
    gear.on('companions.portraits', function(ask)
        room, asked_at = math.max(0, math.min(160, tonumber(ask.room) or 0)), gear.time()
        under = math.max(0, math.min(160, tonumber(ask.below) or 0))
        ask.list, ask.scale, ask.version = places.list, places.scale, places.version
    end)

    -- What the group draws, read from the state of the last P.draw.
    local function all()
        for _, h in ipairs(heroes) do cell(h, h.x, h.y, layout[3], h.hover) end
    end

    -- hidden: the party window is open. It lists every hero, and with many companions the portrait columns reach under it.
    function P.draw(hidden)
        rect = nil
        if hidden or not setting('portraits', true) or not party.available() then return place_count(0) end
        local now = gear.time()
        if now - read_at >= READ_EVERY or now < read_at then read_at = now; read() end
        if #heroes == 0 then return place_count(0) end
        -- The size (setting) scales the whole grid. Under the game's column: as many rows as fit down the screen's right edge
        -- (the taskbar is in the middle), then a further column to the left. Placed by hand: a grid of the columns setting,
        -- left to right, then top to bottom (1 column: one under the other).
        local x, y = column_place()
        local s = math.max(0.3, math.min(1, setting('portrait_size', 100) / 100))
        local follow = setting('portraits_follow', true) and x ~= nil
        local st = ui.state()
        local asked = now - asked_at < 0.5 and now >= asked_at
        local free = asked and room * s or 0
        local step, pitch, below = CW * s + free, ROW * s, false     -- from column to column, from row to row
        local rows, cols
        if follow then
            rows = math.max(1, math.floor(((st.screen_bottom or 768) - 24 - y) / (ROW * s)))
            cols = math.ceil(#heroes / rows)
        else
            -- no wider than the screen (the layout then keeps the whole grid on it, as the game keeps its windows): wraps earlier
            local fit = math.floor(((st.screen_right or 1024) - (st.screen_left or 0)) / step)
            cols = math.max(1, math.min(#heroes, setting('portrait_columns', 1), fit))
            if asked and cols > 1 then
                -- side by side: what stands by a portrait goes under it, the line stays short
                below, free, step, pitch = true, 0, CW * s, ROW * s + under * s
                cols = math.max(1, math.min(#heroes, setting('portrait_columns', 1), math.floor(((st.screen_right or 1024) - (st.screen_left or 0)) / step)))
            end
            rows = math.ceil(#heroes / cols)
        end
        if follow and (not placed_at or placed_at[1] ~= x or placed_at[2] ~= y) then
            if ui.set_panel_rect('companions:portraits', x, y) then placed_at = {x, y} end
        end
        local w = follow and PW - 4 or cols * step
        local px = x or cfg.portraits_x or 932
        if not follow then px = math.min(px, (st.screen_right or 1024) - w) end     -- a wide line starts on the screen
        local p = ui.panel('portraits', 'Companions', px, y or cfg.portraits_y or 260, w,
            math.min(#heroes, rows) * pitch, panel_opts)
        if not p.open then return place_count(0) end
        local l = layout
        if l[1] ~= p.x or l[2] ~= p.y or l[3] ~= s or l[4] ~= follow or l[5] ~= rows or l[6] ~= cols or l[7] ~= free or l[8] ~= pitch then
            l[1], l[2], l[3], l[4], l[5], l[6], l[7], l[8], changed = p.x, p.y, s, follow, rows, cols, free, pitch, true
        end
        for i, h in ipairs(heroes) do
            local gx, gy
            if follow then
                -- columns grow to the left of the game's, scaled from the right edge
                gx, gy = -math.floor((i - 1) / rows) * CW, ((i - 1) % rows) * ROW
                gx = p.x + (PW - 4) + (gx - (PW - 4)) * s - math.floor((i - 1) / rows) * free
            else
                gy = math.floor((i - 1) / cols) * pitch / s
                gx = p.x + free + ((i - 1) % cols) * step
            end
            gy = p.y + gy * s
            h.x, h.y = gx, gy
            local at = places.list[i]
            if not at then at = {}; places.list[i] = at end
            if at.id ~= h.c.id or at.x ~= gx or at.y ~= gy or at.below ~= below or places.scale ~= s then
                at.id, at.x, at.y, at.below, places.version = h.c.id, gx, gy, below, places.version + 1
            end
            local r = ui.region(h.id, gx, gy, PW * s, ROW * s, h.region)
            if i == 1 and not r.hidden then rect = {x = gx, y = gy, w = PW * s, h = ROW * s} end
            if r.clicked and not h.dead then env.play(h.c); read_at = -1 end
            if r.hover ~= h.hover then h.hover, changed = r.hover, true end
        end
        place_count(#heroes)
        places.scale = s
        if not ui.group then return all() end
        if changed then
            changed = false
            local parts = {p.x, p.y, s, follow and 1 or 0, rows, cols, free, pitch}
            for _, h in ipairs(heroes) do
                parts[#parts + 1] = table.concat({h.c.id, h.image or 0, h.level, h.dead and 1 or 0, h.xp, h.red, h.hover and 1 or 0}, ',')
            end
            version = table.concat(parts, ';')
        end
        ui.group('portraits', version, all)
    end

    -- The first portrait's box on screen, nil while none is drawn (the self test clicks it).
    function P.rect() return rect end

    return P
end

return M
