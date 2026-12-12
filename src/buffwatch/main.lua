-- Buff watch: boxes with every buff, beside the portrait of whoever has them: your hero and the game's mercenaries at the
-- game's column, companions at the portraits the Companions mod draws (without a portrait there is nothing to stand by).
-- Three sources: the Gear buffs (gear.buffs, they know their time left), the game's own timed effects (their length comes with the
-- effect.start event; the engine has no "time left", so it is counted from there) and, for measuring, made up test buffs.
local ui, party = gear.ui, gear.party

local BOX = 30          -- the height of a box's picture, dp: the steps of the 'step' shade
local COLUMNS = 6       -- boxes per line of a hero's row
local ROW = 132         -- from one portrait to the next, in the game's column and in the companions'

-- buffs run on the game's time, which stops with the game (older Gear: real time)
local function clock() return gear.clock and gear.clock.game() or gear.time() end

local function setting(id, default)
    local v = gear.settings.get(id)
    if v == nil then return default end
    return v
end

-- creature id -> {source -> {ends, total}}
local timed = {}
gear.on('effect.start', function(e)
    if not e.seconds or e.seconds <= 0 then return end
    local by = timed[e.creature]
    if not by then by = {}; timed[e.creature] = by end
    by[e.source] = {ends = clock() + e.seconds, total = e.seconds}
end)
gear.on('savegame.loaded', function() timed = {} end)

-- what an art or spell is called and looks like, asked once
local looks = {}
local function look(ability)
    local l = looks[ability]
    if l then return l end
    local a = ability and gear.data.abilities[ability]
    local name = a and gear.text.get(a.name_text)
    local image = a and gear.classes.art_icon(ability)
    l = {name = name or ('Effect ' .. tostring(ability)), image = image, icon = image and ('gear:image/' .. image) or ''}
    l.short = l.name:sub(1, 4)
    looks[ability] = l
    return l
end

-- the arts and spells the test buffs borrow their names and pictures from
local DEMO = {2, 27, 31, 32, 21, 22, 1089, 1052}
local demo_start

-- kind: 'hero', 'mercenaries' or 'companions'; one the player switched off collects nothing (its place stays)
local function collect(c, out, now, kind)
    if not setting('show_' .. kind, true) then return end
    local id = c.id
    for _, b in ipairs(gear.buffs.list(c) or {}) do
        local l = b.ability and look(b.ability)
        out[#out + 1] = {key = 'g' .. b.key, name = l and l.name or b.id, short = l and l.short or b.key:sub(1, 4),
            icon = l and l.icon or '', image = l and l.image, left = b.left, total = b.seconds}
    end
    local by = timed[id]
    if by then
        for source, t in pairs(by) do
            local left = t.ends - now
            if left <= 0 then
                by[source] = nil
            else
                local l = look(source)
                out[#out + 1] = {key = 'e' .. source, name = l.name, short = l.short, icon = l.icon, image = l.image, left = left, total = t.total}
            end
        end
    end
    local demo = setting('demo', 0)
    if demo > 0 then
        demo_start = demo_start or now
        local passed = setting('frozen', false) and 0 or now - demo_start
        for i = 1, demo do
            local l = look(DEMO[(i - 1) % #DEMO + 1])
            -- lengths and starts differ, so the boxes do not all change in the same frame
            local total = 20 + (i * 7 + id * 3) % 41
            local left = total - (passed + i * 1.37 + id * 0.61) % total
            out[#out + 1] = {key = 'd' .. i, name = l.name, short = l.short, icon = l.icon, image = l.image, left = left, total = total}
        end
    end
    table.sort(out, function(a, b) return a.key < b.key end)
end

-- Who stands in the game's own column, from the top: the hero you play, then each mercenary with a portrait.
local function game_column()
    local h = gear.world.hero()
    local out = {}
    if not h then return out end
    out[1] = h
    for _, m in ipairs(party.available() and party.mercenaries and party.mercenaries() or {}) do
        if m:portrait() then out[#out + 1] = m end
    end
    return out
end

-- the rows of the document, and a text that changes exactly when they do
local function build()
    local now = clock()
    local bar, text = setting('bar', 'step'), setting('text', true)
    local rows, sig = {}, {}
    for _, c in ipairs(game_column()) do
        local list = {}
        collect(c, list, now, #rows == 0 and 'hero' or 'mercenaries')
        local row = {buffs = {}}
        for _, b in ipairs(list) do
            local whole = math.ceil(b.left)
            local gone = (b.total > 0 and bar ~= 'off') and math.max(0, math.min(1, 1 - b.left / b.total)) or 0
            -- a transform, not a height: a height lays the whole document out again, a transform only draws it again
            local shade = ('scaleY(%.3f)'):format(bar == 'smooth' and gone or math.floor(gone * BOX + 0.5) / BOX)
            local item = {
                id = 'b' .. c.id .. b.key, name = b.short, full = b.name, icon = b.icon, shade = shade,
                time = (text and b.total > 0) and tostring(whole) or '',
                tip = b.total > 0 and ('%d s left of %d s'):format(whole, math.floor(b.total + 0.5)) or 'Until removed',
            }
            row.buffs[#row.buffs + 1] = item
            sig[#sig + 1] = item.id .. ' ' .. shade .. ' ' .. item.time .. ' ' .. whole
        end
        rows[#rows + 1] = row
        sig[#sig + 1] = ';'
    end
    return rows, table.concat(sig)
end

local doc, last_sig

-- The same boxes drawn by Gear itself (gear.ui): the buffs are read a few times a second, the boxes are kept as a group until
-- something changes, and Gear moves the shades and numbers every frame by itself.
local READ_EVERY = 0.2
local read_at, version = 0, ''
local column, beside = {}, {}       -- the buffs of the game's column (in its order) and of each companion (by creature id)
local ask = {}                      -- the question to Companions, answered into the same table

local function read()
    local now = clock()
    read_at = gear.time()
    column, beside = {}, {}
    local sig = {tostring(setting('bar', 'step')), tostring(setting('text', true))}
    local function take(c, kind)
        local list = {}
        collect(c, list, now, kind)
        for _, b in ipairs(list) do
            local still = b.total <= 0 or setting('frozen', false)
            b.ends = not still and now + b.left or nil
            sig[#sig + 1] = b.key .. (b.ends and math.floor(b.ends * 2 + 0.5) or math.ceil(b.left))
            -- a minute or more is written by this mod (Gear's countdown writes plain seconds): the group follows the minute
            if b.total > 0 and b.left >= 60 then sig[#sig + 1] = 'm' .. math.ceil(b.left / 60) end
        end
        sig[#sig + 1] = ';'
        return {id = c.id, buffs = list}
    end
    for i, c in ipairs(game_column()) do column[i] = take(c, i == 1 and 'hero' or 'mercenaries') end
    for _, at in ipairs(ask.list or {}) do
        local c = gear.world.object(at.id)
        if c then beside[at.id] = take(c, 'companions') end
    end
    version = table.concat(sig, ' ')
end

local function box(r, b, x, y, size)
    local bar, text = setting('bar', 'step'), setting('text', true)
    local timed_box = b.total > 0
    local minutes = timed_box and b.left >= 60
    ui.icon_slot(x, y, size, {
        image = b.image, label = b.short, id = r.id .. b.key, duration = b.total,
        ends = timed_box and b.ends or nil, timer = 'game', left = timed_box and not b.ends and b.left or nil,
        color = bar == 'off' and 0 or 0xB0000000, text = text and not minutes and 'center',
        tooltip = function()
            if not timed_box then return b.name .. '\nUntil removed' end
            local left = b.ends and math.max(0, b.ends - clock()) or b.left
            return ('%s\n%d s left of %d s'):format(b.name, math.ceil(left), math.floor(b.total + 0.5))
        end,
    })
    if text and minutes then
        ui.text(math.ceil(b.left / 60) .. 'm', x, y, {size = 11, width = size, height = size, align = 'center', valign = 'middle'})
    end
end

-- A row of the game's column: boxes running left from its portrait, COLUMNS to a line.
local function row_boxes(r, right, y)
    local lines = math.ceil(#r.buffs / COLUMNS)
    for i, b in ipairs(r.buffs) do
        local n = i - 1
        -- the first line is full from the portrait leftwards, so a short row stays next to it
        local line, col = math.floor(n / COLUMNS), n % COLUMNS
        local in_line = line == lines - 1 and #r.buffs - line * COLUMNS or COLUMNS
        box(r, b, right - (in_line - col) * 34 + 4, y + line * 34, BOX)
    end
end

-- A companion's boxes: left of the portrait, or under it when Companions puts the portraits side by side. They keep a
-- readable size at small portraits, and get smaller only when there are more than fit.
local function strip_scale(s) return math.max(s, 0.7) end

local function strip_boxes(r, at, s)
    local k = strip_scale(s)
    local w, h = (s < 0.7 and 3 or 2) * 34 * k, ROW * s
    if at.below then w, h = 96 * s + 6, 64 * k end
    local b_scale = k
    local function fit() return math.max(1, math.floor(w / (34 * b_scale) + 0.01)), math.max(1, math.floor(h / (32 * b_scale) + 0.01)) end
    local columns, lines = fit()
    while columns * lines < #r.buffs and b_scale > 0.6 do
        b_scale = b_scale * 0.9
        columns, lines = fit()
    end
    for i, b in ipairs(r.buffs) do
        if i > columns * lines then break end
        local col, line = (i - 1) % columns, math.floor((i - 1) / columns)
        local x, y = at.x - (columns - col) * 34 * b_scale, at.y + line * 32 * b_scale
        if at.below then x, y = at.x + col * 34 * b_scale, at.y + 116 * s + line * 32 * b_scale end
        box(r, b, x, y, 30 * b_scale)
    end
end

local function draw_gear()
    local now = gear.time()
    ask.list = nil
    -- not asked, Companions keeps no room beside its portraits
    if setting('show_companions', true) then
        -- the room is asked for in units of a full-size portrait; the size is the last answer's
        local s = ask.scale or 1
        local k = strip_scale(s)
        ask.room, ask.below = (s < 0.7 and 3 or 2) * 34 * k / s, 64 * k / s
        gear.emit('companions.portraits', ask)
    end
    if now - read_at >= READ_EVERY or now < read_at then read() end
    local any, height = false, 34
    for i, row in ipairs(column) do
        if #row.buffs > 0 then any, height = true, (i - 1) * ROW + math.ceil(#row.buffs / COLUMNS) * 34 end
    end
    local companions = ask.list and next(beside) ~= nil and #ask.list > 0
    if not any and not companions and not ui.edit_mode() then return end
    -- beside the game's own portraits; a bare panel, so the layout editor (ALT) moves the game column's boxes
    local st, w = ui.state(), ui.window('UI_WND_MERC')
    local x, y = (st.screen_right or 1024) - 96, 16
    if w and w.drawn then x, y = (w.x or 0) + (w.frame_x or 0), (w.y or 0) + (w.frame_y or 0) + 16 end
    local p = ui.panel('buffs', 'Buffs', math.floor(x - 8 - COLUMNS * 34), math.floor(y), COLUMNS * 34, height,
        {bare = true, min_height = 34})
    ui.group('buffs', version .. ' ' .. p.x .. ' ' .. p.y .. ' ' .. tostring(ask.list and ask.version), function()
        for i, r in ipairs(column) do row_boxes(r, p.x + COLUMNS * 34, p.y + (i - 1) * ROW) end
        for _, at in ipairs(ask.list or {}) do
            local r = beside[at.id]
            if r then strip_boxes(r, at, ask.scale) end
        end
    end)
end

gear.on('draw', function(state)
    if not state or state.mode ~= 'game' then return end
    if ui.group and setting('renderer', 'gear') == 'gear' then return draw_gear() end
    local rows, sig = build()
    local any = false
    for _, r in ipairs(rows) do any = any or #r.buffs > 0 end
    if not doc then
        if not any then return end
        local err
        -- left of the column of the game's portraits
        local st = ui.state()
        local x = (st.screen_right or 1024) - 104 - COLUMNS * 34
        doc, err = ui.rml.load('ui/buffs.rml', {dp = true, model = {on = true, rows = rows, px = ('%ddp'):format(math.floor(x)), py = '16dp'}})
        if not doc then gear.log('buffwatch: ' .. tostring(err)) return end
        last_sig = sig
    end
    if sig ~= last_sig then
        doc.model.rows = rows
        last_sig = sig
    end
    if any then doc:draw({layer = 'hud'}) end
end)
