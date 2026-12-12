-- Minimap: the world map, either the whole world drawn from the game's data ('High-Res': megamap/ tiles, black where the world ends)
-- or the game's own map (its texture tiles UI_WORLDMAP*.TGA, 'World Map') as a small overlay that follows the hero.
--
-- * The view is a rectangle or a circle (settings 'shape', 'width', 'height'), always centred on the hero, at one of eight zoom
--   levels (setting 'zoom', the keys 'zoom_in' / 'zoom_out', the +/- buttons that show while the mouse is over the map, and the
--   controller's mod menu: LT + LB -> "Minimap: zoom in / out"). Level 1 is the widest.
-- * The panel is an ordinary Gear panel ("minimap" in ui/minimap.rml): the layout editor (ALT) moves it.
-- * The trader symbols (merchant, blacksmith, combo master, horse trader) come from gear.game.map_markers (bin\merc.bin); an
--   older SacredBild without it shows the map alone.
-- * An element cannot be cut round (RmlUi's clip masks need render layers Gear does not have), so the circle is stacked from thin
--   horizontal strips, each clipping its own copy of the visible map tiles (projection.lua: circle_strips). A rectangle is one strip.
-- * Outdoors only: in a dungeon (layer other than 0) the map has nothing to show and the panel is hidden.
--
-- The geometry (tile position -> map pixel, which tiles a view needs) is in projection.lua and tested without the game.

local P = require('projection')
local okrows, SECTORS = pcall(require, 'sectors')   -- which sectors have a picture (the Game map)
if not okrows then SECTORS = nil end
local ui = gear.ui
local guard = gear.guard

local function setting(id, fallback)
    local v = gear.settings.get(id, fallback)
    if v == nil then return fallback end
    return v
end

local MARKER_TEXTURE = {[0] = 'MOUSE_TRADER', 'MOUSE_BLACKSMITH', 'MOUSE_COMBO', 'MOUSE_HORSETRADER'}
local MARKER_SLOTS = 40
local DUMMY = 'gear:texture/UI_WORLDMAPX00.TGA'

---------------------------------------------------------------------------------------------------------------
-- Markers: the game's service symbols as map pixels, loaded once.
---------------------------------------------------------------------------------------------------------------
local markers = nil     -- list of {px, py, kind}
local function load_markers()
    if markers then return markers end
    markers = {}
    if not (gear.game and gear.game.map_markers) then return markers end
    local ok, list = pcall(gear.game.map_markers)
    if not ok or type(list) ~= 'table' then return markers end
    for _, m in ipairs(list) do
        local px, py = P.to_map(m.x, m.y)
        if px >= 0 and px < P.WIDTH and py >= 0 and py < P.HEIGHT then
            markers[#markers + 1] = {px = px, py = py, tx = m.x, ty = m.y, kind = m.kind}
        end
    end
    gear.log(('minimap: %d trader symbols on the map'):format(#markers))
    return markers
end

---------------------------------------------------------------------------------------------------------------
-- The model
---------------------------------------------------------------------------------------------------------------
local doc
local last = {}
local logged = false

local function hero_map_position()
    local hero = gear.world.hero()
    if not hero then return nil end
    local x, y, layer = hero:position()
    if not x or (layer or 0) ~= 0 then return nil end
    local tx, ty = x / P.TILE, y / P.TILE
    local px, py = P.to_map(tx, ty)
    if not logged then
        logged = true
        gear.log(('minimap: hero at world %d, %d -> tile %.1f, %.1f -> map pixel %.0f, %.0f'):format(x, y, tx, ty, px, py))
    end
    return px, py, tx, ty
end

-- The strips of the current shape (cached per size).
local strip_cache = {}
local function strips_for(round, w, h)
    local key = (round and 'r' or 's') .. w .. 'x' .. h
    local s = strip_cache[key]
    if not s then
        if round then s = P.circle_strips(w, 3) else s = {{y = 0, h = h, x = 0, w = w}} end
        strip_cache = {[key] = s}
    end
    return s
end

---------------------------------------------------------------------------------------------------------------
-- The render's tiles as reference counted textures (gear.ui.texture): the tiles of the view are loaded, the ring of tiles around it is loaded ahead
-- (one per frame, so a step does not decode them all at once), and a tile that has been outside that ring for a while is released.
---------------------------------------------------------------------------------------------------------------
local tex_api = gear.ui and gear.ui.texture
local tile_cache = {}           -- 's<scale>:<r>:<c>' -> {tex = texture, used = frame}
local tile_count = 0
local frame = 0
local RELEASE_AFTER = 45       -- frames outside the ring (about 0.75 s at 60 fps) before a tile is released
local PREFETCH_PER_FRAME = 1

-- The source of a tile for the document; loads it if it is not loaded (falls back to the file path when Sacred Gear has no textures).
local function tile_source(scale, r, c)
    if not tex_api then return P.render_tile(scale, r, c) end
    local key = ('s%d:%d:%d'):format(scale, r, c)
    local e = tile_cache[key]
    if not e then
        local t = tex_api.load(P.render_tile_file(scale, r, c))
        if not t then return P.render_tile(scale, r, c) end
        e = {tex = t}
        tile_cache[key] = e
        tile_count = tile_count + 1
    end
    e.used = frame
    return e.tex.src
end

-- Loads the ring around the view ahead of time (a few per frame).
local function prefetch(px, py, w, h, z, scale)
    if not tex_api then return false end
    local size = P.TILE_PX / scale * z
    local ring = P.visible_tiles(px, py, w + 2 * size, h + 2 * size, z, scale)
    local loaded, pending = 0, false
    for _, t in ipairs(ring) do
        local key = ('s%d:%d:%d'):format(scale, t.r, t.c)
        local e = tile_cache[key]
        if e then
            e.used = frame
        elseif loaded < PREFETCH_PER_FRAME then
            loaded = loaded + 1
            tile_source(scale, t.r, t.c)
        else
            pending = true
        end
    end
    return pending or loaded > 0     -- more to load now or next frame
end

local function release_tiles(all)
    local released = 0
    for key, e in pairs(tile_cache) do
        if all or frame - e.used > RELEASE_AFTER then
            e.tex:release()
            tile_cache[key] = nil
            tile_count = tile_count - 1
            released = released + 1
        end
    end
    if released > 0 then gear.log(('minimap: %d map tiles released, %d loaded'):format(released, tile_count)) end
end

-- The tiles a strip needs: those of the view's set whose rows meet the strip's vertical range.
local function strip_tiles(set, z, wy, s, scale)
    local out, parts = {}, {}
    local top, bottom = s.y - wy, s.y + s.h - wy          -- the strip in world (zoomed map) coordinates
    local size = P.TILE_PX / (scale or 1) * z             -- a tile in layout units
    for _, t in ipairs(set) do
        local y0 = math.floor(t.r * size)
        local y1 = math.floor((t.r + 1) * size)
        if y1 > top and y0 < bottom then
            local x0 = math.floor(t.c * size)
            local x1 = math.floor((t.c + 1) * size)
            local src = scale and tile_source(scale, t.r, t.c) or ('gear:texture/' .. P.tile_name(t.r, t.c))
            -- one layout unit more each way: the edges between tiles are rounded to pixels separately, which left a hairline of what lies behind
            out[#out + 1] = {src = src, x = x0, y = y0, w = x1 - x0 + 1, h = y1 - y0 + 1}
            parts[#parts + 1] = t.r * 8 * (scale or 1) + t.c
        end
    end
    return out, table.concat(parts, ',')
end

-- The Game map: the game's own sector pictures (gear:texture/MINIMAP<x><y>.TGA, the same Texture.pak entries the game's TAB overlay draws).
-- The tiles of a strip, as {src, x, y, w, h} in the zoomed picture's coordinates; `set` is P.game_tiles (back to front).
local function game_strip_tiles(set, wy, s)
    local out, parts = {}, {}
    local top, bottom = s.y - wy, s.y + s.h - wy
    for _, t in ipairs(set) do
        local y0, y1 = math.floor(t.y), math.floor(t.y + t.size)
        if y1 > top and y0 < bottom then
            local x0, x1 = math.floor(t.x), math.floor(t.x + t.size)
            out[#out + 1] = {src = 'gear:texture/' .. P.sector_name(t.sx, t.sy), x = x0, y = y0, w = x1 - x0 + 1, h = y1 - y0 + 1}
            parts[#parts + 1] = t.sy * 128 + t.sx
        end
    end
    return out, table.concat(parts, ',')
end

local still = {}     -- the inputs of the last model and the model (see snapshot)
local function snapshot()
    -- Every key the document binds must exist from the first model on (a key added later is not seen by its bindings).
    local function blank()
        return {vis = false, round = true, w = 200, h = 200, wx = 0, wy = 0, shade = '#00000000', compass = true,
            level_text = '', hero = 6, strips = {}, markers = {}, strips_sig = '', markers_sig = ''}
    end
    if not setting('show', true) then return blank() end
    local px, py, htx, hty = hero_map_position()
    if not px then return blank() end
    local game = setting('map', 'render') == 'game'
    if game then px, py = P.to_iso(htx, hty) end
    local round = setting('shape', 'round') == 'round'
    local w = math.floor(tonumber(setting('width', 200)) or 200)
    local h = round and w or math.floor(tonumber(setting('height', 150)) or 150)
    local z, level = (game and P.game_zoom_of or P.zoom_of)(setting('zoom', 3))
    local wx, wy = w / 2 - px * z, h / 2 - py * z       -- where the map's top left lies in the view
    local scale = setting('map', 'render') == 'render' and P.render_scale(z) or nil   -- nil: the game's own map tiles
    local opacity = math.max(30, math.min(100, tonumber(setting('opacity', 90)) or 90))
    -- Nothing that the model is made of changed since the last frame (the hero stands still, no setting moved) and the ring of tiles
    -- around the view is loaded: the model is the same one. (The tile bookkeeping below only counts frames while the view changes, so a
    -- tile that is still on the screen is not released.) This skips building the strips and markers tables, about 90 KB of garbage a frame.
    local c = still
    if c.m and not c.loading and c.px == px and c.py == py and c.w == w and c.h == h and c.z == z and c.scale == scale and c.game == game and
        c.round == round and c.opacity == opacity and c.compass == setting('compass', true) and c.msize == setting('marker_size', 22) and
        c.hero == setting('hero_size', 6) and c.markers == setting('markers', true) then
        return c.m
    end
    local set = game and P.game_tiles(px, py, w, h, z, SECTORS) or P.visible_tiles(px, py, w, h, z, scale)
    frame = frame + 1
    c.loading = scale and prefetch(px, py, w, h, z, scale) or false
    if frame % 15 == 0 or not scale then release_tiles(not scale) end   -- no scale: the pictures are the game's own textures, nothing of ours to release
    local alpha = math.floor(255 * (1 - opacity / 100) + 0.5)

    local m = blank()
    m.vis, m.round, m.w, m.h, m.wx, m.wy = true, round, w, h, wx, wy
    m.shade = ('#000000%02x'):format(alpha)
    m.compass = (not game) and setting('compass', true) and true or false   -- the Game map is isometric: no north up
    local msize = math.max(10, math.min(48, math.floor(tonumber(setting('marker_size', 22)) or 22)))
    m.hero = math.max(3, math.min(40, math.floor(tonumber(setting('hero_size', 6)) or 6)))
    m.level_text = tostring(level) .. '/' .. #P.ZOOMS

    -- Strips with their tiles; the signature says whether the set changed since the last frame (rebuilding the model's lists is
    -- what costs, moving the map is only wx / wy).
    -- Lists keep their length (padded with empty entries): RmlUi warns for every binding of an element that outlives a shrinking list.
    local tile_slots = (math.ceil(w / ((game and P.GAME_PX or P.TILE_PX / (scale or 1)) * z)) + 1) * 2
    local strips, sig = {}, {tostring(w), tostring(h), tostring(z), tostring(scale), tostring(game)}
    for i, s in ipairs(strips_for(round, w, h)) do
        local tiles, key
        if game then tiles, key = game_strip_tiles(set, wy, s) else tiles, key = strip_tiles(set, z, wy, s, scale) end
        while #tiles < tile_slots do tiles[#tiles + 1] = {src = DUMMY, x = 0, y = 0, w = 0, h = 0} end
        strips[i] = {x = s.x, y = s.y, w = s.w, h = s.h, tiles = tiles}
        sig[#sig + 1] = key
    end
    m.strips, m.strips_sig = strips, table.concat(sig, '|')

    -- Markers inside the view (round: inside the circle), as map pixels times the zoom.
    local list, msig = {}, {tostring(z), tostring(msize)}
    if setting('markers', true) then
        local rx, ry = w / 2 / z + 12, h / 2 / z + 12   -- (the marker test below is in picture pixels too)
        local rr = (w / 2 - msize / 2) / z
        for i, mk in ipairs(load_markers()) do
            local mx, my = mk.px, mk.py
            if game then mx, my = P.to_iso(mk.tx, mk.ty) end
            local dx, dy = mx - px, my - py
            if math.abs(dx) < rx and math.abs(dy) < ry and (not round or dx * dx + dy * dy <= rr * rr) then
                list[#list + 1] = {x = mx * z - msize / 2, y = my * z - msize / 2, s = msize,
                    src = 'gear:texture/' .. (MARKER_TEXTURE[mk.kind] or MARKER_TEXTURE[0]) .. '.TGA'}
                msig[#msig + 1] = i
                if #list >= MARKER_SLOTS then break end
            end
        end
    end
    m.marker_count = #list
    while #list < MARKER_SLOTS do list[#list + 1] = {x = 0, y = 0, s = 0, src = DUMMY} end
    m.markers, m.markers_sig = list, table.concat(msig, ',')
    c.m, c.px, c.py, c.w, c.h, c.z, c.scale, c.game, c.round, c.opacity = m, px, py, w, h, z, scale, game, round, opacity
    c.compass, c.msize, c.hero, c.markers = setting('compass', true), setting('marker_size', 22), setting('hero_size', 6), setting('markers', true)
    return m
end

-- Keeps the panel fully on the screen whatever the resolution, the UI scale or a layout saved on another screen. The first time (no
-- place saved) it also sits left of the game's own minimap column (x 932 on) and below the party portraits.
local KEY = 'minimap:minimap'
local placed = false
local checked = -1
local function keep_on_screen(w, h)
    if not (ui.panels and ui.set_panel_rect) then return end
    local now = gear.time()
    if placed and now - checked < 0.1 and now >= checked then return end
    checked = now
    local st = ui.state and ui.state()
    if not st then return end
    local info
    for _, p in ipairs(ui.panels()) do
        if p.key == KEY then info = p break end
    end
    if not info then return end
    local left, top = st.screen_left or 0, st.screen_top or 0
    local right, bottom = st.screen_right or 1024, st.screen_bottom or 768
    local x, y = info.x, info.y
    local pw, ph = info.w or w, info.h or h
    if not placed then
        placed = true
        local saved = ui.layout and ui.layout()[KEY]
        if not saved then x, y = math.min(right, 932) - pw - 8, math.max(top, 110) end
    end
    local nx = math.max(left + 4, math.min(x, right - pw - 4))
    local ny = math.max(top + 4, math.min(y, bottom - ph - 4))
    if math.abs(nx - info.x) > 0.5 or math.abs(ny - info.y) > 0.5 then ui.set_panel_rect(KEY, nx, ny) end
end

local CHEAP = {'hero', 'wx', 'wy', 'shade', 'compass', 'level_text', 'w', 'h', 'round'}

local function apply(m)
    local rebuild = last.vis ~= m.vis or last.strips_sig ~= m.strips_sig or last.markers_sig ~= m.markers_sig
    if not rebuild then
        -- Only the offsets (and the cheap scalars) moved.
        for _, k in ipairs(CHEAP) do
            if m[k] ~= last[k] then doc.model[k] = m[k]; last[k] = m[k] end
        end
        return
    end
    if m.marker_count ~= last.marker_count and m.marker_count then gear.log(('minimap: %d trader symbols in view'):format(m.marker_count)) end
    for k, v in pairs(m) do
        if k == 'strips' or k == 'markers' or v ~= last[k] then doc.model[k] = v end
    end
    last = m
end

local function load_doc()
    local m = snapshot()
    last = m
    local err
    doc, err = ui.rml.load('ui/minimap.rml', {dp = true, model = m, calls = {
        zoom_in = guard('zoom_in', function() gear.keys.trigger('zoom_in') end),
        zoom_out = guard('zoom_out', function() gear.keys.trigger('zoom_out') end),
    }})
    if not doc then gear.log('minimap: ui/minimap.rml failed: ' .. tostring(err)) end
end

gear.on('draw', guard('draw', function(state)
    if type(state) ~= 'table' then return end
    if state.mode ~= 'game' or state.exclusive then return end
    local m = snapshot()
    if not doc then load_doc() end
    if not doc then return end
    apply(m)
    if m.vis then
        doc:draw({layer = 'hud'})
        keep_on_screen(m.w, m.h)
    end
end))

---------------------------------------------------------------------------------------------------------------
-- Zoom and visibility: keys, the buttons and the controller's mod menu all end here.
---------------------------------------------------------------------------------------------------------------
local function zoom_by(d)
    local _, level = P.zoom_of(setting('zoom', 3))
    level = math.max(1, math.min(#P.ZOOMS, level + d))   -- both zoom tables have eight levels
    gear.settings.set('zoom', level)
end
local function toggle() gear.settings.set('show', not setting('show', true)) end

gear.keys.on('zoom_in', guard('zoom_in', function() zoom_by(1) end))
gear.keys.on('zoom_out', guard('zoom_out', function() zoom_by(-1) end))
-- For the self test (and other mods): gear.emit('minimap.set', id, value) changes one of the settings.
gear.on('minimap.set', guard('set', function(id, value) gear.settings.set(id, value) end))
gear.keys.on('toggle', guard('toggle', toggle))

if ui.menu_item then
    pcall(ui.menu_item, 'minimap_toggle', 'Minimap: show / hide', toggle)
    pcall(ui.menu_item, 'minimap_zoom_in', 'Minimap: zoom in', function() zoom_by(1) end)
    pcall(ui.menu_item, 'minimap_zoom_out', 'Minimap: zoom out', function() zoom_by(-1) end)
end
