-- Sell under value: with Shift held, a left click on a backpack item sells it on the spot for a part of its price.
--
-- How it works: while Shift is held and the game shows the tooltip of a backpack item (gear.ui.hovered_item), a small
-- region of this mod lies under the cursor. It takes the left click from the game (the left button cannot be remapped),
-- so the item is not picked up. The price is read from the item's tooltip text. Only the backpack is sold from: not
-- worn items, not the chest, not a merchant's wares. Quest items are never sold. A sale cannot be undone.

local PRICE_TEXT = 1055         -- the game's word for the price line of a tooltip (the same id in every language)
local REACH = 6                 -- the cursor may move this far before the tooltip has to name an item again
local CONFIRM = 4               -- seconds for the second click on a set or unique item
local NOTE = 2.5                -- seconds a message stays

local ui, inv = gear.ui, gear.inv

local target            -- {id, x, y}: the item a click would sell
local armed             -- {id, at}: a set or unique item clicked once
local note              -- {text, color, at}
local price_of = {}     -- {id, price}: the tooltip is read once per item pointed at
local logged_tip = false

local function setting(id, default)
    local v = gear.settings.get(id)
    if v == nil then return default end
    return v
end

local function plain(s)
    s = s:gsub('\\[cwg]%x%x%x%x%x%x%x%x', ''):gsub('\\cd', '')
    return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

-- The number on the tooltip's price line, or nil.
local function parse_price(tip, label)
    label = label and plain(label):gsub('%%.*$', ''):gsub('[:%s]+$', ''):lower()
    if not tip or not label or label == '' then return nil end
    for line in tip:gmatch('[^\n]+') do
        local low = plain(line):lower()
        if low:sub(1, #label) == label then
            local rest, n = low:sub(#label + 1), 1
            while n > 0 do rest, n = rest:gsub("(%d)[%.,'](%d%d%d)", '%1%2') end
            return tonumber(rest:match('%d+'))
        end
    end
end

local function price(item)
    if price_of.id == item.id and price_of.type == item.type then return price_of.price end
    local tip = ui.item_tooltip_text(item.id)
    local p = parse_price(tip, gear.text.get(PRICE_TEXT))
    price_of = {id = item.id, type = item.type, price = p}
    if not p and not logged_tip then
        logged_tip = true
        gear.log('sell under value: no price line found in this tooltip:\n' .. tostring(tip))
    end
    return p
end

-- The item in the backpack with this id, and the backpack, or nil.
local function in_backpack(id)
    local pack = inv.container('backpack')
    if not pack then return nil end
    for _, it in ipairs(pack:items()) do
        if it.id == id then return it, pack end
    end
end

local function say(text, color)
    note = {text = text, color = color or 0xFFFFFFFF, at = gear.time()}
end

local function payment(item)
    local p = price(item)
    return p and math.floor(p * setting('percent', 50) / 100)
end

local function valuable(item)
    return item.set or item.quality == 'unique'
end

local function sell(id)
    local item, pack = in_backpack(id)
    local hero = gear.world.hero()
    if not item or not hero then return end
    if item.quest then return say('Quest items are not sold', 0xFFFF6060) end
    local gold = payment(item)
    if not gold or gold < 1 then return say('No price for this item', 0xFFFF6060) end
    if setting('confirm_valuable', true) and valuable(item) then
        if not (armed and armed.id == id and gear.time() - armed.at <= CONFIRM) then
            armed = {id = id, at = gear.time()}
            return
        end
    end
    armed = nil
    local ok, err = pack:take(id)
    if not ok then return say('Not sold: ' .. tostring(err), 0xFFFF6060) end
    ok, err = inv.destroy(id)
    if not ok then
        pack:put(id, item.col, item.row)
        return say('Not sold: ' .. tostring(err), 0xFFFF6060)
    end
    hero:add_gold(gold)
    target, price_of = nil, {}
    say(('Sold for %d gold'):format(gold), 0xFFF0E040)
end

-- The backpack item a click would sell now, or nil. The tooltip may go away while this mod's region lies under the
-- cursor, so the last item stays the target as long as the cursor has not moved.
local function pointed_at(mx, my)
    local hovered = ui.hovered_item()
    if hovered then
        target = in_backpack(hovered.id) and {id = hovered.id, x = mx, y = my} or nil
    elseif target and (math.abs(mx - target.x) > REACH or math.abs(my - target.y) > REACH) then
        target = nil
    end
    return target and in_backpack(target.id)
end

local function line(text, mx, my, color)
    local w = ui.text_size(text) or 0
    ui.text(text, mx - w / 2, my - 30, {color = color, shadow = true, layer = 'top'})
end

gear.on('draw', gear.guard('draw', function(state)
    if not state then return end
    local usable = setting('enabled', true) and state.mode == 'game' and not state.escape_menu and not state.message_box
        and inv.can_change()
    if not usable then
        target, armed = nil, nil
        return
    end
    local mx, my = ui.mouse()
    if note and gear.time() - note.at > NOTE then note = nil end
    if not ui.key_down('shift') then
        target, armed = nil, nil
        if note then line(note.text, mx, my, note.color) end
        return
    end
    local item = pointed_at(mx, my)
    if not item then
        if note then line(note.text, mx, my, note.color) end
        return
    end
    if ui.region('sell', mx - REACH, my - REACH, 2 * REACH, 2 * REACH, {layer = 'top', nav = false}).clicked then
        sell(item.id)
        if not target then
            if note then line(note.text, mx, my, note.color) end
            return
        end
    end
    local gold = payment(item)
    if item.quest then
        line('Quest item: not sold', mx, my, 0xFFFF6060)
    elseif not gold or gold < 1 then
        line('No price: not sold', mx, my, 0xFFFF6060)
    elseif armed and armed.id == item.id and gear.time() - armed.at <= CONFIRM then
        line(('Click again to sell for %d gold'):format(gold), mx, my, 0xFFFF9030)
    else
        line(('Sell for %d gold'):format(gold), mx, my, 0xFFF0E040)
    end
end))
