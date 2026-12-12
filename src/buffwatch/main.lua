-- Buff watch: a row of boxes per hero (yours first, then the companions) with every buff on them.
-- Three sources: the Gear buffs (gear.buffs, they know their time left), the game's own timed effects (their length comes with the
-- effect.start event; the engine has no "time left", so it is counted from there) and, for measuring, made up test buffs.
local ui, party = gear.ui, gear.party

local BOX = 30          -- the height of a box's picture, dp: the steps of the 'step' shade
local COLUMNS = 6       -- boxes per line of a hero's row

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

local function collect(c, out, now)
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

local function heroes()
    if party.available() then return party.heroes() end
    local h = gear.world.hero()
    return h and {h} or {}
end

-- the rows of the document, and a text that changes exactly when they do
local function build()
    local now = clock()
    local bar, text = setting('bar', 'step'), setting('text', true)
    local rows, sig = {}, {}
    for _, c in ipairs(heroes()) do
        local list = {}
        collect(c, list, now)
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
local read_at, lists, version = 0, {}, ''

local function read()
    local now = clock()
    read_at, lists = gear.time(), {}
    local sig = {tostring(setting('bar', 'step')), tostring(setting('text', true))}
    for _, c in ipairs(heroes()) do
        local list = {}
        collect(c, list, now)
        for _, b in ipairs(list) do
            local still = b.total <= 0 or setting('frozen', false)
            b.ends = not still and now + b.left or nil
            sig[#sig + 1] = b.key .. (b.ends and math.floor(b.ends * 2 + 0.5) or math.ceil(b.left))
        end
        lists[#lists + 1] = {id = c.id, buffs = list}
        sig[#sig + 1] = ';'
    end
    version = table.concat(sig, ' ')
end

local function draw_gear()
    local now = gear.time()
    if now - read_at >= READ_EVERY or now < read_at then read() end
    local any, height = false, 44
    for i, row in ipairs(lists) do
        if #row.buffs > 0 then any, height = true, (i - 1) * 132 + math.ceil(#row.buffs / COLUMNS) * 44 end
    end
    if not any and not ui.edit_mode() then return end
    local st = ui.state()
    -- left of the column of the game's portraits; a bare panel, so the layout editor (ALT) moves it
    local p = ui.panel('buffs', 'Buffs', math.floor((st.screen_right or 1024) - 104 - COLUMNS * 34), 16, COLUMNS * 34, height,
        {bare = true, min_height = 44})
    local bar, text = setting('bar', 'step'), setting('text', true)
    ui.group('buffs', version .. ' ' .. p.x .. ' ' .. p.y, function()
        for row, r in ipairs(lists) do
            local cell = ui.grid(p.x, p.y + (row - 1) * 132, {width = 30, gap_x = 4, gap_y = 14, columns = COLUMNS})
            for i, b in ipairs(r.buffs) do
                local x, y = cell(i)
                local timed_box = b.total > 0
                ui.icon_slot(x, y, 30, {
                    image = b.image, label = b.short, id = r.id .. b.key, duration = b.total,
                    ends = timed_box and b.ends or nil, timer = 'game', left = timed_box and not b.ends and b.left or nil,
                    color = bar == 'off' and 0 or 0xB0000000, text = not text and false or 'below',
                    tooltip = function()
                        if not timed_box then return b.name .. '\nUntil removed' end
                        local left = b.ends and math.max(0, b.ends - clock()) or b.left
                        return ('%s\n%d s left of %d s'):format(b.name, math.ceil(left), math.floor(b.total + 0.5))
                    end,
                })
            end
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
