-- Auto pickup: moves the items the filter keeps into the backpack (creature:pickup, no walking). Single player only.
-- main.lua calls track() and run() on every refresh and reset() when a session starts.
--
-- What the player put down stays down: every item seen on the hero (backpack, worn, weapon slots) or in the chest is
-- remembered and left alone when it lies in the world afterwards.
local RETRY = 5     -- seconds before an item that did not move is tried again

return function()
    local W, inv = gear.world, gear.inv
    local owned = {}    -- item id -> type: items the player has had
    local tried = {}    -- item id -> time of the last try
    local M = {picked = 0}

    local function own(it)
        if it and it.id then owned[it.id] = it.type end
    end

    function M.reset()
        owned, tried = {}, {}
    end

    function M.track(hero)
        -- ids are used again once an item is gone
        for id in pairs(owned) do
            if not W.item(id) then owned[id] = nil end
        end
        for _, which in ipairs({'backpack', 'chest'}) do
            local c = inv.container(which)
            if c then
                for _, it in ipairs(c:items()) do own(it) end
            end
        end
        for _, worn in ipairs(hero:equipment() or {}) do own(worn.item) end
        local weapons = hero:weapon_slots()
        for _, slot in pairs(weapons and weapons.slots or {}) do
            own(slot.main)
            own(slot.off)
        end
    end

    local function has_room(backpack, it)
        if it.gold then return true end
        local w, h = inv.size(it.id)
        return w ~= nil and backpack:free_spot(w, h) ~= nil
    end

    -- items: lying around, nearest first, each with `keep` set by the filter; reach: in world units.
    function M.run(hero, items, reach)
        if gear.mp.mode() ~= 'single' or (hero:hp() or 0) <= 0 then return end
        local backpack = inv.container('backpack')
        if not backpack then return end
        local x, y = hero:position()
        local now = gear.time()
        for _, it in ipairs(items) do
            local dx, dy = it.x - x, it.y - y
            if it.keep and dx * dx + dy * dy <= reach * reach
                and owned[it.id] ~= it.type
                and now - (tried[it.id] or -RETRY) >= RETRY
                and has_room(backpack, it) then
                tried[it.id] = now
                if hero:pickup(it.id) then M.picked = M.picked + 1 end
            end
        end
    end

    return M
end
