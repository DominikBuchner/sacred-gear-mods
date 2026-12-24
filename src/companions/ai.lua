-- Companion AI: what the heroes the player does not control do, a few times a second. They follow the controlled hero,
-- fight what threatens the party with their weapon, and use their combat arts and spells the way a player would: an
-- attack art or spell on the target as soon as it has regenerated, an aura or self buff once a fight starts, a healing
-- spell when someone is hurt. Orders go through gear.party (the engine's own creature orders), so the game decides
-- reach, animation, damage and regeneration exactly as for the player.
--
-- The abilities are sorted by how the game aims them (gear.data.abilities[id].target_mode, read from the exe):
--   0 a direction (projectiles), 1 a creature, 3 a spot (areas, summons): used on the target;
--   2 the hero itself (buffs, auras), 5 around the hero (rings, aura bursts): used during a fight, on the hero;
--   4 a corpse (Erweckung): not used.
-- Shape changes and movement tricks the AI would only misuse are left out (NEVER below); the player switches any other
-- ability off per companion in the party window (tactics).

local M = {}

M.HURT_SECONDS = 6      -- after a hit, the attacker is fought regardless of the leader's distance
M.HURT_ENGAGE = 700     -- how far the one who hit a companion may stand
M.HOLD_ENGAGE = 450     -- a held companion fights what comes this close to its spot
M.HOLD_RETURN = 200     -- and walks back when a fight took it farther than this

local W = gear.world

local hazards = require('hazards')
M.hazards = hazards
M.FORCE_AFTER = 3        -- a melee fighter waits this long for an area around the target to end, then goes in
M.FORCE_SECONDS = 5      -- and stays in this long (while above FORCE_HEALTH)
M.FORCE_HEALTH = 0.4

-- Combos are the combo master's slots: ids 0x200 + slot (creature:combos()).
function M.is_combo(id) return id >= 0x200 and id < 0x204 end

-- Abilities the AI never uses: shape changes, teleports, burrowing, acrobatics, corpses, time stops.
local NEVER = {
    [1] = true,     -- Phasenverschiebung (teleport)
    [4] = true,     -- Wasserform
    [10] = true,    -- Morph
    [36] = true,    -- Verwandlung
    [46] = true,                -- Eingraben (the game's unused prototype spell)
    [1021] = true,  -- Flic-Flac
    [1023] = true,  -- Ritterform
    [1028] = true, [1029] = true,   -- Zeitbeherrschung
    [1034] = true,  -- Erweckung (needs a corpse)
}
-- The Dwarf's Entrench (Eingraben): more defense and resistances, but he cannot move while it lasts. A self buff,
-- used only with an enemy this close.
local ENTRENCH, ENTRENCH_RANGE = 57, 3 * (gear.world.TILE or 64)
-- The Daemon's forms. Soaring Daemon (flight) and the Battle, Fire, Poison and Energy Daemon replace each other: a
-- form cast in flight grounds her, so none is ordered while she flies. Each of Descent (a dive that ends the flight),
-- Poison Ring, Wall of Flames and Charged Bolts belongs to one form. The game's own skill slot offers them only in that
-- form and takes care of their regeneration; an order gets neither, so the AI checks both. Before a Descent she stays
-- up for SOAR_MIN seconds.
local SOAR, DESCENT = 1094, 1091
local GROUNDING = {[1097] = true, [1098] = true, [1099] = true, [1100] = true}
local NEEDS_FORM = {[DESCENT] = SOAR, [1101] = 1099, [1102] = 1098, [1103] = 1100}
M.SOAR_MIN = 15

-- The Vampiress's daylight timer, an entry of the effect list: its `scale` is the time left before the sun burns her
-- (damage once it ran out), and its `source` is not an ability but a tick counter that runs through all small numbers.
-- So an entry of this effect never belongs to an ability, and is never copied to another hero (issue 18: a copy stays
-- for good and burns them).
local SUN_EFFECT = 22
local FORMS_VAMPIRE_TYPE = 7
-- Whether the entry of a creature's effect list was left there by ability `id`.
local function is_from(e, id) return e.source == id and e.effect ~= SUN_EFFECT end

-- Takes copies of the daylight timer off the heroes who are no Vampiress in her vampire form (savegames written with
-- them, issue 18). A Vampiress changing into the form has a running timer before her type changes: left alone.
-- Needs Sacred Gear 0.25.0.
function M.remove_sun_copies(heroes)
    for _, h in ipairs(heroes) do
        if h.remove_effect and h:type() ~= FORMS_VAMPIRE_TYPE and not h:is_dead() then
            local found, running = false, false
            for _, e in ipairs(h:effects() or {}) do
                if e.effect == SUN_EFFECT then
                    found = true
                    running = running or e.scale > 0
                end
            end
            if found and not (running and h:class() == 'vampiress') then
                local n = h:remove_effect(SUN_EFFECT)
                if n and n > 0 then print(('[companions] removed %d stuck daylight damage entries from hero %d'):format(n, h.id)) end
            end
        end
    end
end

-- Whether the creature is in the form of art `form`: its entries in the effect list stay while the form lasts.
function M.in_form(c, form)
    for _, e in ipairs(c.effects and c:effects() or {}) do
        if is_from(e, form) then return true end
    end
    return false
end

-- Whether a form's art may be ordered now: in its form and its regeneration time since the last order; a Descent also
-- needs the time in the air.
local function form_art_ready(c, s, now, id, regen_max)
    local form = NEEDS_FORM[id]
    if not form then return true end
    if id == DESCENT then
        if not s.flying_since or now - s.flying_since < M.SOAR_MIN then return false end
    elseif not M.in_form(c, form) then
        return false
    end
    return now - ((s.cast_at or {})[id] or -1000) >= (regen_max or 0)
end

-- A combo is used only when each of its arts could be: switched on if it belongs to a form, and no form in flight.
local function combo_allowed(c, s, now, tactics, combo)
    for _, id in ipairs(combo.arts or {}) do
        if NEEDS_FORM[id] and (tactics.abilities[id] == false or not form_art_ready(c, s, now, id)) then return false end
        if s.flying_since and GROUNDING[id] then return false end
    end
    return true
end

-- Healing: used when a party hero is below half health.
local HEALING = {[7] = true, [42] = true}

-- Shape changes the AI handles: the Vampiress's vampire form (1022) makes her type 7 until she uses it again. She
-- changes when a fight starts and she is above half health, and back once no enemy is near or below a third of her
-- health (in daylight the form costs health).
local FORMS = {[1022] = {type = 7}}
M.FORMS = FORMS

M.NEVER, M.HEALING = NEVER, HEALING

-- The Daemon's flight and forms replace each other: only one of them can be kept up.
M.FORM_GROUP = {[SOAR] = true}
for id in pairs(GROUNDING) do M.FORM_GROUP[id] = true end

local info_cache = {}       -- ability id -> {mode, name}
function M.ability_info(id)
    local c = info_cache[id]
    if c then return c end
    local rec = gear.data.abilities[id]
    local mode = rec and rec.target_mode or 1
    local name = rec and rec.name_text and gear.text.get(rec.name_text) or ('#' .. id)
    c = {mode = mode, name = name}
    info_cache[id] = c
    return c
end

-- How the AI would use an ability: 'target', 'self', 'heal' or nil (never).
function M.use_of(id)
    if NEVER[id] then return nil end
    if FORMS[id] then return 'form' end
    if HEALING[id] then return 'heal' end
    local mode = M.ability_info(id).mode
    if mode == 0 or mode == 1 or mode == 3 then return 'target' end
    if mode == 2 or mode == 5 then return 'self' end
    return nil
end

local function dist(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end

local function hp_frac(c)
    local hp, max = c:hp(), c:max_hp()
    if not hp or not max or max <= 0 then return 1 end
    return hp / max
end

-- Per companion state (by id): the target, when it last got an order, when it last used a self ability.
local state = {}
function M.reset() state = {}; hazards.reset() end

local function st(id)
    local s = state[id]
    if not s then
        s = {target = nil, ordered = -100, ability_at = -100, self_at = {}, fight_since = nil, teleported = -100,
            heal_amount = {}, heal_at = {}}
        state[id] = s
    end
    return s
end

-- The enemy a companion fights: living enemies within `engage` of the companion and within `leash` of the leader,
-- the one nearest to the leader first (protect the controlled hero), then the nearest to the companion.
-- opts.focus: the most wounded enemy near the leader first (the game does not tell the mod the target of the hero you
-- play; the one being fought is usually the wounded one). opts.taken: enemy id -> true, the other companions' targets,
-- left to them while another enemy is there (one enemy each); with one enemy left, all take it.
local function pick_target(c, cx, cy, layer, lx, ly, opts)
    local function search(skip_taken)
        local best, best_score
        for _, e in ipairs(W.creatures_near(cx, cy, opts.engage, {layer = layer, limit = 24})) do
            local free = not (skip_taken and opts.taken and opts.taken[e.id])
            if free and not e:is_hero() and not e:is_dead() and c:is_enemy(e) then
                local ex, ey = e:position()
                if ex then
                    local dl = dist(ex, ey, lx, ly)
                    if dl <= opts.leash then
                        local score = dl + 0.5 * dist(ex, ey, cx, cy)
                        if opts.focus then score = hp_frac(e) * 4000 + dl end
                        if not best_score or score < best_score then best, best_score = e, score end
                    end
                end
            end
        end
        return best
    end
    if opts.taken then return search(true) or search(false) end
    return search(false)
end

-- Whether a living enemy of `c` is within `radius` of it.
function M.enemy_near(c, radius)
    local x, y, l = c:position()
    if not x then return false end
    for _, e in ipairs(W.creatures_near(x, y, radius, {layer = l, limit = 24})) do
        if not e:is_hero() and not e:is_dead() and c:is_enemy(e) then return true end
    end
    return false
end

-- With a priority list (the party window's tactics: the arrows move an ability up or down) the ability nearest the top that
-- is ready is used; abilities not in the list come after it.
function M.priority_score(tactics, id)
    return 100000 - (tactics.priority[id] or 50000)
end

-- The ability to use now, and on whom ('target' or 'self'), or nil.
local function pick_ability(c, s, now, target, heroes, tactics, opts)
    local best, best_use, best_score
    for _, a in ipairs(c:abilities() or {}) do
        -- (see below) seen regenerating: the game keeps this cooldown itself, so the own timer is not needed
        if s.cast_at and s.cast_at[a.id] and (a.regen or 0) > 0.05 and not NEEDS_FORM[a.id] then s.cast_at[a.id] = nil end
        local use = a.ready and M.use_of(a.id)
        -- a self buff set to "Always on" is keep_up's alone
        if use == 'self' and tactics.always and tactics.always[a.id] then use = nil end
        if use and use ~= 'form' and use ~= 'heal' and tactics.abilities[a.id] ~= false then
            local ok = true
            if use == 'self' then
                -- an aura or buff: in a fight (or always, setting) once and then again when it ran out (its regeneration
                -- time, at least 20 s)
                ok = (target ~= nil or opts.buffs == 'always') and now - (s.self_at[a.id] or -1000) >= math.max(20, a.regen_max)
                if a.id == ENTRENCH then ok = ok and M.enemy_near(c, ENTRENCH_RANGE) end
                if a.id == SOAR or GROUNDING[a.id] then ok = ok and not s.flying_since end
            else
                ok = target ~= nil
                ok = ok and form_art_ready(c, s, now, a.id, a.regen_max)
                -- The cooldown of the ability that was ordered is not started by the game for an order (ReBorn: the hero you
                -- play gets it through the game's own skill slot code, the entries of other heroes only the cooldown of the
                -- abilities that share it). Without our own timer the same ability would be ordered again at once, and the
                -- other arts and spells (traps, summons, special arrows) never get their turn.
                -- Where the game does keep the cooldown (the art regenerates: regen > 0), its own `ready` is the truth and the
                -- timer is dropped: regen_max can be longer than the time the game really needs (items and bonuses shorten it).
                ok = ok and now - ((s.cast_at or {})[a.id] or -1000) >= (a.regen_max or 0)
            end
            if ok then
                local score = (a.level + a.bonus) + (use == 'self' and 500 or 0)
                if tactics.priority then score = M.priority_score(tactics, a.id) end
                if not best_score or score > best_score then best, best_use, best_score = a, use, score end
            end
        end
    end
    -- A combo (the combo master's arts in a row) beats a single art on the target.
    if target then
        for _, k in ipairs(c:combos() or {}) do
            if k.ready and tactics.abilities[k.id] ~= false and combo_allowed(c, s, now, tactics, k) then
                local score = 800
                for _, l in ipairs(k.levels) do score = score + l end
                if tactics.priority then score = M.priority_score(tactics, k.id) end
                if not best_score or score > best_score then best, best_use, best_score = k, 'target', score end
            end
        end
    end
    return best, best_use
end

-- Ranged weapons by their type names (the game keeps no flag the mod can read): bows, crossbows, the dwarf's guns.
local RANGED = {'bow', 'armbrust', 'musket', 'muskete', 'gun', 'rifle', 'pistol', 'cannon', 'kanone', 'sling'}
function M.is_ranged(item)
    local n = item and item.type_name and item.type_name:lower()
    if not n then return false end
    for _, k in ipairs(RANGED) do if n:find(k, 1, true) then return true end end
    return false
end

-- Style 'ranged': take up the weapon slot that holds a ranged weapon (true when the hero holds one now).
local function take_ranged(c, s, now)
    if not c.weapon_slots then return false end
    local w = c:weapon_slots()
    if not w then return false end
    local cur = w.slots[w.active]
    if cur and M.is_ranged(cur.main) then return true end
    if now - (s.weapon_at or -100) < 3 then return false end
    for i, sl in ipairs(w.slots) do
        if M.is_ranged(sl.main) then
            s.weapon_at = now
            local ok = c:use_weapon_slot(i)
            if M.note then M.note('hero ' .. c.id .. ' took weapon slot ' .. i) end
            if M.debug then print('ranged slot', c.id, i, ok) end
            return ok and true or false
        end
    end
    return false
end

-- A shape change to use now (into the form for a fight, out of it after), or nil.
local function pick_form(c, s, now, fighting, tactics)
    local hp = hp_frac(c)
    local type_ = c:type()
    for _, a in ipairs(c:abilities() or {}) do
        local f = FORMS[a.id]
        if f and a.ready and tactics.abilities[a.id] ~= false then
            local shaped = type_ == f.type
            if not shaped and fighting and hp > 0.5 then return a end
            if shaped and (hp < 0.33 or not fighting and now - (s.fight_end or now) > 3) then return a end
        end
    end
end

-- Healing. The game casts a companion's healing spell (Genesung, Spirituelle Heilkraft) only on the caster: its own AI
-- does the same, and an order onto another hero is dropped. So a companion heals another hero by casting the spell on
-- themselves (animation, mana, regeneration as usual) and the other hero gets the health the spell gives: what it
-- gave the caster last time (seen when the caster was hurt), until then a third of the healed hero's health.
local HEAL_RANGE = 10 * (W.TILE or 64)

-- Who needs healing most, by the priority: 'hero' (the hero you play, then the caster, then the lowest), 'self' (the
-- caster, then the hero you play, then the lowest) or 'lowest'. Only heroes below `below` and near the caster.
local function heal_target(c, leader, heroes, priority, below)
    local cx, cy = c:position()
    local hurt = {}
    for _, h in ipairs(heroes) do
        local hx, hy = h:position()
        if not h:is_dead() and hx and hp_frac(h) < below and dist(cx, cy, hx, hy) <= HEAL_RANGE then hurt[#hurt + 1] = h end
    end
    if #hurt == 0 then return nil end
    local function has(x) for _, h in ipairs(hurt) do if h == x then return x end end end
    if priority == 'hero' and has(leader) then return leader end
    if priority ~= 'lowest' and has(c) then return c end
    if priority == 'self' and has(leader) then return leader end
    table.sort(hurt, function(a, b) return hp_frac(a) < hp_frac(b) end)
    return hurt[1]
end

-- A heal in flight: once the caster had time to cast it, what it gave the caster is noted (when the caster was
-- hurt enough to show it) and another hero it was meant for gets that health.
local function finish_heal(c, s, now)
    local t = s.transfer
    if not t or now - t.at < 0.8 then return end
    local hp, max = c:hp() or 0, c:max_hp() or 0
    local gained = hp - t.hp0
    if gained > 1 and hp < max then s.heal_amount[t.ability] = gained end
    local to = t.to ~= c.id and W.object(t.to)
    if to and not to:is_dead() then
        local tmax = to:max_hp() or 0
        local amount = s.heal_amount[t.ability] or math.floor(tmax / 3)
        to:set_hp(math.min(tmax, (to:hp() or 0) + amount))
        if M.debug then print('heal', c.id, '->', t.to, amount) end
    end
    s.transfer = nil
end

-- Buffs the others can get too: the game casts them only on the caster for a companion, so the heroes near the caster get
-- a copy of the caster's own entries of the game's effect list (creature:effects / add_effect, as War Cry does for
-- followers): the game applies, times and ends them as its own. The value is the setting's default strength in percent:
-- 50 for the ones meant for companions (their text says so, or in the game they can be put on one), 0 for buffs whose
-- text only speaks of the caster. The ability records have no flag that tells them apart, so this is a list.
M.ALLY_BUFFS = {
    [2] = 50, [21] = 50, [22] = 50, [27] = 50, [31] = 50, [32] = 50, [37] = 50,
    [24] = 0, [28] = 0, [30] = 0, [58] = 0, [59] = 0, [63] = 0,
}
-- Effect entries whose value multiplies (the speeds): half of x1.4 is x1.2. All others add.
local FACTOR_EFFECT = {[28] = true, [52] = true}

local MARK_EFFECT = 34      -- the entry every cast has; it comes first, before the ones that do something
-- The creature's effect entries of an ability, one per effect type (the longest running), and the seconds left of them.
local function entries_of(c, ability)
    local by, left = {}, 0
    for _, e in ipairs(c:effects() or {}) do
        if is_from(e, ability) then
            if not by[e.effect] or e.scale > by[e.effect].scale then by[e.effect] = e end
            if e.scale > left then left = e.scale end
        end
    end
    return by, left
end

-- A cast takes up to some seconds to take effect, and another order in that time drops it (the next buff, an attack, a
-- step). So a companion waits for one of these buffs to arrive, as long as they are busy casting it. The game takes some
-- orders and does nothing (a buff that still runs, an interrupted cast): after IDLE_SECONDS without casting the wait ends.
-- True while it waits; a cast that never arrived is tried again (twice at most, then after its regeneration time).
local CAST_SECONDS = 8
local IDLE_SECONDS = 1
local function casting_buff(c, s, now)
    local b = s.casting
    if not b then return false end
    local by, left = entries_of(c, b.id)
    for effect in pairs(by) do
        if effect ~= MARK_EFFECT and left > b.left + 0.5 then s.casting, s.tries[b.id] = nil, nil return false end
    end
    local action = c:action()
    if action == 'busy' or action == 'ability' then b.busy_at = now end
    if now - b.at < CAST_SECONDS and now - (b.busy_at or b.at) < IDLE_SECONDS then return true end
    s.casting = nil
    if b.left > 1 then s.tries[b.id] = nil return false end   -- it still runs: no need to try again
    s.tries[b.id] = (s.tries[b.id] or 0) + 1
    if s.tries[b.id] <= 2 then s.self_at[b.id] = nil else s.tries[b.id] = nil end
    return false
end

local function cast_started(c, s, id, now, keep)
    if not (c.effects and (keep or M.ALLY_BUFFS[id])) then return end
    local _, left = entries_of(c, id)
    s.tries = s.tries or {}
    s.casting = {id = id, at = now, left = left}
end

local function share_start(c, s, a, now, opts)
    if not (c.effects and c.add_effect and M.ALLY_BUFFS[a.id] and (opts.buff_strength[a.id] or 0) > 0) then return end
    s.shared = s.shared or {}
    local old = s.shared[a.id]
    s.shared[a.id] = {at = now, left = old and old.left, overlay = old and old.overlay,
        overlay_before = gear.buffs and gear.buffs.overlay(c)}
end

-- While the caster has a shared buff, every hero near them gets the entries of it they lack, for the time it has left
-- (also after a recast, a revival, or walking up). An entry is never added twice: the game would add the values up.
local function share_step(c, s, now, heroes, opts)
    for id, sh in pairs(s.shared or {}) do
        local by, left = entries_of(c, id)
        local strength = opts.buff_strength[id] or 0
        local cast = false
        for effect in pairs(by) do cast = cast or effect ~= MARK_EFFECT end
        if strength <= 0 or c:is_dead() or left <= 1 or not cast then
            -- not (yet) cast: give the cast some seconds
            if strength <= 0 or sh.seen or now - sh.at > 12 then s.shared[id] = nil end
        else
            sh.seen = true
            local overlay = gear.buffs and gear.buffs.overlay(c)
            if overlay and overlay > 0 and overlay ~= sh.overlay_before then sh.overlay = overlay end
            local copies = {}
            for effect, e in pairs(by) do
                local v = e.value
                if FACTOR_EFFECT[effect] then v = 1 + (v - 1) * strength else v = v * strength end
                copies[#copies + 1] = {effect = effect, value = v, scale = e.scale}
            end
            local cx, cy = c:position()
            for _, h in ipairs(heroes) do
                local hx, hy = h:position()
                if h ~= c and not h:is_dead() and hx and dist(cx, cy, hx, hy) <= HEAL_RANGE then
                    local has, added = entries_of(h, id), false
                    for _, e in ipairs(copies) do
                        if not has[e.effect] then added = h:add_effect(e.effect, e.value, e.scale, id) or added end
                    end
                    if added then
                        if sh.overlay then gear.buffs.set_overlay(h, sh.overlay, left) end
                        if M.debug then print('share', c.id, '->', h.id, id, left) end
                    end
                end
            end
            -- Once per cast, other mods share it too (Beastmaster: the animals that follow the hero).
            if not sh.left or left > sh.left + 1 then
                gear.emit('companions.buff', {key = 'companions:' .. c.id .. ':' .. id, ability = id, effects = copies,
                    strength = strength, seconds = left, source = c.id})
            end
            sh.left = left
        end
    end
end

-- Always on (tactics): a self buff is cast again as soon as what it gave has run out, in and out of fights. It has run out
-- when none of its entries are left in the effect list and the game's cooldown is over; some arts leave no entry at all
-- (Blazing Disc), for them the cooldown is all there is. True when an order went out.
local function keep_up(c, s, now, opts, tactics)
    local always = tactics.always
    if not (always and next(always) and opts.use_abilities and c.effects) or now - s.ability_at < 2 then return false end
    local best, best_score
    for _, a in ipairs(c:abilities() or {}) do
        -- the game keeps this cooldown itself: its own `ready` is the truth (see pick_ability)
        if s.cast_at and (a.regen or 0) > 0.05 then s.cast_at[a.id] = nil end
        if always[a.id] and a.ready and (a.regen or 0) <= 0.05 and M.use_of(a.id) == 'self' and tactics.abilities[a.id] ~= false
            and now - ((s.cast_at or {})[a.id] or -1000) >= (a.regen_max or 0) then
            local _, left = entries_of(c, a.id)
            -- not before the old one is gone: the game drops a cast while the buff still runs, but starts its cooldown
            local ok = left <= 0
            -- Entrench roots the Dwarf: still only with an enemy near. A form cast in flight would ground the Daemon.
            if a.id == ENTRENCH then ok = ok and M.enemy_near(c, ENTRENCH_RANGE) end
            if M.FORM_GROUP[a.id] then ok = ok and not s.flying_since end
            if ok then
                local score = tactics.priority and M.priority_score(tactics, a.id) or (a.level + a.bonus)
                if not best_score or score > best_score then best, best_score = a, score end
            end
        end
    end
    if not best then return false end
    share_start(c, s, best, now, opts)
    if not c:order_ability(best.id, c) then return false end
    if M.debug then print('keep up', c.id, best.id) end
    s.ability_at, s.ordered = now, now
    s.self_at[best.id] = now
    s.cast_at = s.cast_at or {}
    s.cast_at[best.id] = now
    cast_started(c, s, best.id, now, true)
    if best.id == SOAR then s.takeoff = now end
    return true
end

-- Casts a heal when a hero near the caster is below the setting's health. True when it did.
local function heal_step(c, s, now, leader, heroes, opts, tactics)
    if not opts.use_abilities or now - s.ability_at < 1.5 or s.transfer then return false end
    local who = heal_target(c, leader, heroes, opts.heal_priority, opts.heal_below)
    if not who then return false end
    for _, a in ipairs(c:abilities() or {}) do
        -- (the game reports a spell as ready while it regenerates: wait its regeneration time between two casts)
        if HEALING[a.id] and a.ready and tactics.abilities[a.id] ~= false and now - (s.heal_at[a.id] or -1000) >= math.max(5, a.regen_max) then
            local hp0, max = c:hp() or 0, c:max_hp() or 0
            -- the game does not cast a heal on a caster at full health: one point less is enough
            if who ~= c and max > 1 and hp0 >= max then
                hp0 = max - 1
                c:set_hp(hp0)
            end
            if c:order_ability(a.id, c) then
                s.ability_at, s.ordered = now, now
                s.heal_at[a.id] = now
                s.transfer = {to = who.id, ability = a.id, hp0 = hp0, at = now}
                return true
            end
        end
    end
    return false
end

-- A spot next to the leader for companion number `slot` of `count`, behind it in a fan.
local function formation(lx, ly, slot, count, distance, spread)
    local angle = math.pi * 0.75 + (slot - 0.5) / math.max(count, 1) * math.pi * 0.5
    local fx, fy = lx + math.cos(angle) * distance, ly + math.sin(angle) * distance
    if spread and spread > 0 then
        -- spread sideways: each one a step further from the middle of the party
        local k = slot - (count + 1) / 2
        fx, fy = fx - math.sin(angle) * k * spread, fy + math.cos(angle) * k * spread
    end
    return fx, fy
end

-- Line and square formations (setting). The front faces the nearest enemy of the hero you play (kept while none is
-- near). Roles from the companion's combat style: weapon users (melee), ranged weapon, combat arts only.
--   line:   melee in a row in front, ranged and combat arts in a row behind
--   square: combat arts in the middle, melee and ranged in a ring around them
local front_angle = math.pi * 0.25

-- Once per think round: the front, from the hero you play to its nearest enemy.
function M.begin_round(leader, opts)
    if not opts.formation or opts.formation == 'none' then return end
    local lx, ly, ll = leader:position()
    if not lx then return end
    local t = pick_target(leader, lx, ly, ll, lx, ly, {engage = opts.engage, leash = opts.leash})
    if t then
        local ex, ey = t:position()
        if ex then front_angle = math.atan2(ey - ly, ex - lx) end
    end
end

local function role_of(id, opts)
    local s = opts.styles and opts.styles[id]
    if s == 'ranged' or s == 'arts' then return s end
    return 'melee'
end

local function formation_spot(c, lx, ly, heroes, opts)
    local ids = {}
    for i = 2, #heroes do ids[#ids + 1] = heroes[i].id end
    table.sort(ids)
    local melee, back, arts, ring = {}, {}, {}, {}
    for _, id in ipairs(ids) do
        local r = role_of(id, opts)
        if r == 'melee' then melee[#melee + 1] = id else back[#back + 1] = id end
        if r == 'arts' then arts[#arts + 1] = id else ring[#ring + 1] = id end
    end
    local function index_of(list)
        for i, id in ipairs(list) do if id == c.id then return i, #list end end
    end
    local tile = W.TILE or 54
    local D = opts.follow * 0.6
    local fx_, fy_ = math.cos(front_angle), math.sin(front_angle)
    local px, py = -fy_, fx_
    local role = role_of(c.id, opts)
    if opts.formation == 'line' then
        local list, dir = melee, 1
        if role ~= 'melee' then list, dir = back, -1 end
        local i, n = index_of(list)
        if not i then return nil end
        local L = math.max(opts.spread or 0, tile * 1.2)
        local k = i - (n + 1) / 2
        return lx + fx_ * D * dir + px * k * L, ly + fy_ * D * dir + py * k * L
    end
    if role == 'arts' then
        local i, n = index_of(arts)
        if not i then return nil end
        local k = i - (n + 1) / 2
        local d = tile * 0.8
        return lx - fx_ * d + px * k * d, ly - fy_ * d + py * k * d
    end
    local j, n = index_of(ring)
    if not j then return nil end
    local angle = front_angle + 2 * math.pi * (j - 1) / math.max(n, 1)
    return lx + math.cos(angle) * D, ly + math.sin(angle) * D
end

-- Where a companion stands while following: its place in the formation, else the loose fan behind the leader.
local function place(c, lx, ly, heroes, opts, slot, count)
    if opts.formation == 'line' or opts.formation == 'square' then
        local fx, fy = formation_spot(c, lx, ly, heroes, opts)
        if fx then return fx, fy end
    end
    return formation(lx, ly, slot, count, opts.follow * 0.6, opts.spread)
end

-- Protector style: a slow round about the hero it guards, attacking the enemy that comes nearest to that hero.
local function protect(c, s, now, lx, ly, ll, slot, count, opts)
    local radius = opts.follow * 0.5
    local angle = now * 0.6 + slot / math.max(count, 1) * math.pi * 2
    local fx, fy = lx + math.cos(angle) * radius, ly + math.sin(angle) * radius
    local best, best_d
    for _, e in ipairs(W.creatures_near(lx, ly, opts.protect_range, {layer = ll, limit = 24})) do
        if not e:is_hero() and not e:is_dead() and c:is_enemy(e) then
            local ex, ey = e:position()
            if ex then
                local dl = dist(ex, ey, lx, ly)
                if not best_d or dl < best_d then best, best_d = e, dl end
            end
        end
    end
    local action = c:action() or 'idle'
    if best then
        if action == 'ability' then return end
        if s.target ~= best.id or action == 'idle' then
            if c:order_attack(best) then s.target, s.ordered = best.id, now end
        end
        return
    end
    s.target = nil
    local cx, cy = c:position()
    if cx and now - s.ordered > 0.5 and dist(cx, cy, fx, fy) > (W.TILE or 54) * 0.7 then
        if action == 'attacking' then c:order_stop() end
        if c:order_move(fx, fy) then s.ordered = now end
    end
end

-- Puts a companion beside the leader: its place in the loose fan, else right beside them, else on their spot (a cave has
-- little room: the first may lie in rock).
function M.join(c, lx, ly, ll, slot, count, follow)
    local fx, fy = formation(lx, ly, slot, count, math.min(follow * 0.6, 120))
    local spots = {{fx, fy}, {lx + 40, ly + 40}, {lx - 40, ly + 40}, {lx, ly}}
    for _, p in ipairs(spots) do
        if c:teleport(p[1], p[2], ll) then
            local nx, ny, nl = c:position()
            if nl == ll and nx and dist(nx, ny, lx, ly) < 400 then return true end
        end
    end
    return false
end

-- "Move to me": a companion who is stuck joins the leader at once.
function M.move_to_me(c, leader, slot, count, follow)
    local lx, ly, ll = leader:position()
    if not lx or c:is_dead() then return false end
    local s = st(c.id)
    s.target, s.stuck_at, s.teleported = nil, nil, os.clock()
    return M.join(c, lx, ly, ll, slot, count, follow)
end

-- Run away (tactics: below a share of health): from the nearest enemy to the leader's far side, until the health is back
-- (the threshold and 20 points) or no enemy is near. True while running.
local function flee_step(c, s, now, lx, ly, opts, tactics, hold)
    local thr = tactics.flee
    if not thr then s.fleeing = nil return false end
    local f = hp_frac(c)
    local enemy_near = M.enemy_near(c, opts.engage)
    if s.fleeing then
        if f >= math.max(0.6, thr + 0.1) or not enemy_near then s.fleeing = nil end
    elseif f < thr and enemy_near then
        s.fleeing = true
    end
    if not s.fleeing then return false end
    local cx, cy, cl = c:position()
    local nearest, nd
    for _, e in ipairs(W.creatures_near(cx, cy, opts.engage, {layer = cl, limit = 24})) do
        if not e:is_hero() and not e:is_dead() and c:is_enemy(e) then
            local ex, ey = e:position()
            local de = ex and dist(ex, ey, cx, cy)
            if de and (not nd or de < nd) then nearest, nd = {ex, ey}, de end
        end
    end
    s.target = nil
    local tx, ty = lx, ly
    if hold then
        -- waiting: a few steps away from the enemy, not to the leader (the spot is taken up again afterwards)
        tx, ty = hold.x, hold.y
        if nearest then
            local ax, ay = cx - nearest[1], cy - nearest[2]
            local len = math.max(1, math.sqrt(ax * ax + ay * ay))
            tx, ty = cx + ax / len * (W.TILE or 54) * 6, cy + ay / len * (W.TILE or 54) * 6
        end
    elseif nearest then
        -- the leader's side, one step further from the enemy than the leader
        local ax, ay = lx - nearest[1], ly - nearest[2]
        local len = math.max(1, math.sqrt(ax * ax + ay * ay))
        local tile = W.TILE or 54
        tx, ty = lx + ax / len * tile * 2, ly + ay / len * tile * 2
    end
    local action = c:action() or 'idle'
    if action ~= 'ability' and dist(cx, cy, tx, ty) > (W.TILE or 54) * 1.2 and now - s.ordered > 0.7 then
        if c:order_move(tx, ty) then s.ordered = now end
    end
    return true
end

-- Shots that miss (tactics, ranged weapons only): a target whose health has not moved for 3 s while the companion attacks it
-- is out of reach of the shots (a wall, a rock, a corner): the companion goes to a spot 4 to 6 tiles around the target, the nearest
-- one first. A spot not reached within 4 s counts as blocked for 30 s and another one is tried. (The idea of the player's fork.)
local function ranged_now(c, tactics)
    if tactics.style == 'ranged' then return true end
    local w = c.weapon_slots and c:weapon_slots()
    local cur = w and w.slots and w.slots[w.active]
    return cur and M.is_ranged(cur.main) or false
end

-- True while the companion walks to a new spot (the caller leaves it alone).
local function reposition_step(c, s, now, target, action, tactics, lx, ly, opts)
    if not tactics.reposition or not ranged_now(c, tactics) then s.rep, s.repos = nil, nil return false end
    local tile = W.TILE or 54
    local cx, cy = c:position()
    if s.repos then
        local rp = s.repos
        if cx and dist(cx, cy, rp.x, rp.y) < tile * 1.2 then s.repos, s.rep = nil, nil return false end
        if now - rp.since > 4 then
            s.bad_spots[rp.key] = now + 30
            s.repos = nil
        else
            return true
        end
    end
    if action == 'ability' then return false end
    local hp = target:hp() or 0
    local r = s.rep
    if not r or r.id ~= target.id or hp < r.hp - 0.5 then
        s.rep = {id = target.id, hp = hp, since = now}
        return false
    end
    if now - r.since < 3 then return false end
    local tx, ty = target:position()
    if not tx or not cx then return false end
    s.bad_spots = s.bad_spots or {}
    local best, best_score
    for _, rad in ipairs({4, 6}) do
        for k = 0, 7 do
            local a = k * math.pi / 4 + (math.random() - 0.5) * 0.3
            local x, y = tx + math.cos(a) * rad * tile, ty + math.sin(a) * rad * tile
            local key = math.floor(x / tile) .. ':' .. math.floor(y / tile)
            local bad = s.bad_spots[key] and now < s.bad_spots[key]
            if not bad and dist(x, y, lx, ly) <= opts.leash then
                local score = dist(x, y, cx, cy) + (rad == 4 and 0 or 2 * tile)
                if not best_score or score < best_score then best, best_score = {x = x, y = y, key = key}, score end
            end
        end
    end
    s.rep = nil
    if best and c:order_move(best.x, best.y) then
        best.since = now
        s.repos, s.ordered, s.target = best, now, nil
        return true
    end
    return false
end

-- Damaging areas on the ground (hazards.lua). Companions step out of them and stay out while they last, but not at any
-- price: a melee fighter whose enemy can only be reached through one waits a moment and then goes in.
local function committed(c, s, now)
    return s.commit ~= nil and now < s.commit and hp_frac(c) > M.FORCE_HEALTH * 0.75
end

-- Walks to (x, y), or to the nearest safe spot when that lies in an area. True when the order went out.
local function move(c, x, y, opts)
    if opts.avoid and hazards.any() then
        local _, _, l = c:position()
        if not hazards.safe(x, y, l) then
            local sx, sy = hazards.safe_spot(x, y, l)
            if not sx then return false end
            x, y = sx, sy
        end
    end
    return c:order_move(x, y)
end

-- Out of an area, whatever they are doing. True while on the way.
local function dodge_step(c, s, now, lx, ly, opts, ranged)
    if not opts.avoid or not hazards.any() or committed(c, s, now) then s.dodge = nil return false end
    local cx, cy, cl = c:position()
    local g = s.dodge
    if g then
        if now - g.since < 2 and hazards.safe(g.x, g.y, cl) and dist(cx, cy, g.x, g.y) > 30 then
            if c:action() ~= 'walking' and now - s.ordered > 0.5 then
                c:order_stop()
                if c:order_move(g.x, g.y) then s.ordered = now end
            end
            return true
        end
        s.dodge = nil
    end
    if hazards.safe(cx, cy, cl) then return false end
    -- the way there counts most; then staying by the target (melee close, ranged at their distance) or the hero
    local t = s.target and W.object(s.target)
    local ax, ay, want = lx, ly, 0
    if t and not t:is_dead() then
        local tx, ty = t:position()
        if tx then ax, ay, want = tx, ty, ranged and math.max(opts.keep, 4 * (W.TILE or 54)) or 60 end
    end
    local x, y = hazards.safe_spot(cx, cy, cl, function(px, py)
        return dist(cx, cy, px, py) + 0.4 * math.abs(dist(px, py, ax, ay) - want) + 2 * hazards.depth((cx + px) / 2, (cy + py) / 2, cl)
    end)
    if not x then return false end
    if c:action() ~= 'idle' then c:order_stop() end    -- a swing or a cast in progress would swallow the move
    if c:order_move(x, y) then
        if M.debug then print('dodge', c.id, math.floor(cx), math.floor(cy), '->', math.floor(x), math.floor(y), 'depth', math.floor(hazards.depth(cx, cy, cl))) end
        s.dodge = {x = x, y = y, since = now}
        s.ordered, s.rep, s.repos = now, nil, nil
        return true
    end
    return false
end

-- Melee: whether to hold back because the way to the target leads into an area. After FORCE_AFTER seconds of that the
-- companion goes in anyway (an enemy standing in lava or poison has to be fought there), if healthy enough.
local function hold_back(c, s, now, target, opts)
    if not opts.avoid or not hazards.any() or committed(c, s, now) then s.blocked = nil return false end
    local cx, cy, cl = c:position()
    local tx, ty = target:position()
    if not tx then return false end
    local x, y = tx, ty
    if not hazards.safe(tx, ty, cl) then
        x, y = hazards.safe_spot(tx, ty, cl, function(px, py) return dist(cx, cy, px, py) end, {70})
    end
    if x and hazards.clear_way(cx, cy, x, y, cl) then s.blocked = nil return false end
    s.blocked = s.blocked or now
    if M.debug then print('hold', c.id, 'spot', x and math.floor(x), now - s.blocked) end
    if now - s.blocked >= M.FORCE_AFTER and hp_frac(c) > M.FORCE_HEALTH then
        s.commit, s.blocked, s.target = now + M.FORCE_SECONDS, nil, nil
        return false
    end
    return true
end

-- Ranged weapons and combat arts: away from an enemy that comes closer than the kept distance. A move at most every
-- 2.5 s, so that a cornered companion still fights.
local function keep_away(c, s, now, lx, ly, opts)
    if opts.keep <= 0 or now - (s.kited or -100) < 2.5 then
        return s.kiting ~= nil and now - s.kited < 1 and c:action() == 'walking'
    end
    s.kiting = nil
    local cx, cy, cl = c:position()
    local near, nd
    for _, e in ipairs(W.creatures_near(cx, cy, opts.keep, {layer = cl, limit = 24})) do
        if not e:is_hero() and not e:is_dead() and c:is_enemy(e) then
            local ex, ey = e:position()
            local de = ex and dist(ex, ey, cx, cy)
            if de and (not nd or de < nd) then near, nd = {ex, ey}, de end
        end
    end
    if not near then return false end
    local want = opts.keep + (W.TILE or 54)
    local x, y = hazards.safe_spot(near[1], near[2], cl, function(px, py)
        return dist(cx, cy, px, py) + math.max(0, dist(px, py, lx, ly) - opts.leash * 0.6) * 3
    end, {want})
    if not x or dist(x, y, lx, ly) > opts.leash or not c:order_move(x, y) then return false end
    if M.debug then print('kite', c.id, math.floor(nd), math.floor(dist(cx, cy, x, y))) end
    s.kited, s.kiting, s.ordered, s.target = now, true, now, nil
    return true
end

-- One think of companion `c`. opts: engage, leash, follow, teleport, behaviour ('aggressive', 'defensive',
-- 'passive'), use_abilities; tactics: {abilities = {[id] = false}}.
function M.think(c, leader, slot, count, now, heroes, opts, tactics)
    if c:is_dead() or leader:is_dead() then return end
    local s = st(c.id)
    local cx, cy, cl = c:position()
    local lx, ly, ll = leader:position()
    if not cx or not lx then return end
    local d = dist(cx, cy, lx, ly)
    local behaviour = tactics.behaviour or opts.behaviour
    local holding = behaviour == 'hold'
    if holding then s.hold = s.hold or {x = cx, y = cy} else s.hold = nil end
    -- Hit since the last think: for a few seconds the one who hit them is fought wherever it stands, instead of running back
    -- to the leader (they were seen to run away from a fight with the leader out of reach)
    local hp = c:hp() or 0
    if s.hp and hp < s.hp - 0.5 then s.hurt_at = now end
    s.hp = hp
    local hurt = s.hurt_at ~= nil and now - s.hurt_at < M.HURT_SECONDS
    -- Stuck (a cave's narrow ways, a wall between them): no headway toward a leader far off for 6 s.
    local stuck = false
    local act0 = c:action()
    if not holding and d > opts.follow * 2 and (act0 == 'walking' or act0 == 'idle') then
        if not s.stuck_at or math.abs(cx - s.stuck_x) + math.abs(cy - s.stuck_y) > 40 then
            s.stuck_at, s.stuck_x, s.stuck_y = now, cx, cy
        elseif now - s.stuck_at > 6 then
            stuck = true
        end
    else
        s.stuck_at = nil
    end
    -- Left behind (a portal, another level, a cave, a teleport) or stuck: join the leader, close to them (a cave has
    -- little room: the spot in the formation may lie in rock, then right beside the leader, then on the leader's spot).
    -- A companion told to wait stays where they are, also when the leader leaves for another level ("Move to me" calls them).
    if not holding and (cl ~= ll or d > opts.teleport or stuck) then
        if now - s.teleported > 2 then
            M.join(c, lx, ly, ll, slot, count, opts.follow)
            s.teleported, s.target, s.stuck_at = now, nil, nil
        end
        return
    end
    -- Low on health: a healing potion from its own backpack, like the player's Space.
    if opts.potion_below > 0 and hp_frac(c) < opts.potion_below and now - (s.potion_at or -100) > 5 then
        s.potion_at = c:drink_potion() and now or now + 10   -- none: ask again in 15 s
    end
    local action = c:action() or 'idle'
    if M.in_form(c, SOAR) then s.flying_since = s.flying_since or now else s.flying_since = nil end
    -- A takeoff ordered a moment ago: the game may not report the cast yet, and another order would cut it off.
    -- A shot in progress can still drop the cast: then it is ordered again at once.
    if s.takeoff and (s.flying_since or now - s.takeoff > 2) then
        if not s.flying_since then s.self_at[SOAR] = nil end
        s.takeoff = nil
    end
    if s.takeoff then return end
    finish_heal(c, s, now)
    share_step(c, s, now, heroes, opts)
    local ranged = tactics.style == 'ranged' or tactics.style == 'arts' or ranged_now(c, tactics)
    if dodge_step(c, s, now, lx, ly, opts, ranged) then return end
    if action ~= 'ability' and heal_step(c, s, now, leader, heroes, opts, tactics) then return end
    if flee_step(c, s, now, lx, ly, opts, tactics, holding and s.hold or nil) then return end
    -- a buff on its way is not cut off by another order; then the ones to keep up, whatever else there is to do
    if tactics.always and next(tactics.always) then
        if casting_buff(c, s, now) then s.target = nil return end
        if action ~= 'ability' and keep_up(c, s, now, opts, tactics) then s.target = nil return end
    end
    local target
    if tactics.style == 'protector' and behaviour ~= 'passive' and not holding then
        return protect(c, s, now, lx, ly, ll, slot, count, opts)
    end
    local taken
    if opts.separate then
        taken = {}
        for _, h in ipairs(heroes) do
            local o = h.id ~= c.id and state[h.id]
            if o and o.target then taken[o.target] = true end
        end
    end
    if hurt and behaviour ~= 'passive' then
        -- no leash: the nearest enemy to the companion (the leader's position does not matter when one is hit)
        target = pick_target(c, cx, cy, cl, cx, cy, {engage = math.max(opts.engage, M.HURT_ENGAGE), leash = math.huge})
    elseif holding then
        -- on guard at the spot: only what comes close
        target = pick_target(c, cx, cy, cl, s.hold.x, s.hold.y, {engage = M.HOLD_ENGAGE, leash = M.HOLD_ENGAGE * 1.5})
    elseif behaviour ~= 'passive' and d <= opts.leash then
        local engage = behaviour == 'defensive' and math.min(opts.engage, 450) or opts.engage
        target = pick_target(c, cx, cy, cl, lx, ly, {engage = engage, leash = behaviour == 'defensive' and 450 or opts.leash,
            focus = opts.focus, taken = taken})
    end
    if M.debug and target then print(('think %d d=%d action=%s target=%s'):format(c.id, d, action, tostring(target.id))) end
    if target then
        s.fight_since = s.fight_since or now
        -- An ability runs until the game is done with it; a new order would cut it off. Weapon attacks go on by
        -- themselves until the target falls, so they are ordered again only for a new target or an idle hero.
        if action == 'ability' then return end
        s.fight_end = nil
        local style = tactics.style or 'balanced'
        if style == 'ranged' then take_ranged(c, s, now) end
        if ranged then
            if not holding and keep_away(c, s, now, lx, ly, opts) then s.target = target.id return end
        elseif hold_back(c, s, now, target, opts) then
            if action == 'attacking' or action == 'walking' then c:order_stop() end
            s.target = nil
            return
        end
        if reposition_step(c, s, now, target, action, tactics, lx, ly, opts) then return end   -- walking to another spot
        -- weapon first: combat arts and spells only every 8 s
        if casting_buff(c, s, now) then s.target = nil return end
        local gap = style == 'weapon' and 8 or 2
        if opts.use_abilities and now - s.ability_at > gap then
            local form = pick_form(c, s, now, true, tactics)
            if form and c:order_ability(form.id, c) then
                s.ability_at, s.ordered = now, now
                return
            end
            local a, use = pick_ability(c, s, now, target, heroes, tactics, opts)
            if a then
                if use == 'self' then share_start(c, s, a, now, opts) end
                local ok, err = c:order_ability(a.id, use == 'target' and target or c)
                if M.debug then print('ability', a.id, use, ok, err) end
                if ok then
                    s.ability_at, s.ordered = now, now
                    if use ~= 'target' then s.self_at[a.id] = now end
                    if use == 'self' then cast_started(c, s, a.id, now) end
                    if a.id == SOAR then s.takeoff = now end
                    s.cast_at = s.cast_at or {}
                    if not M.is_combo(a.id) then s.cast_at[a.id] = now end
                    for _, id in ipairs(M.is_combo(a.id) and a.arts or {a.id}) do
                        if NEEDS_FORM[id] then s.cast_at[id] = now end
                    end
                    s.target = target.id
                    return
                end
            end
        end
        if style == 'arts' then
            -- combat arts only: no weapon; between casts they keep back with the hero they protect
            if action == 'attacking' then c:order_stop() end
            s.target = target.id
            if not holding and d > opts.follow and now - s.ordered > 0.5 then
                local fx, fy = place(c, lx, ly, heroes, opts, slot, count)
                if move(c, fx, fy, opts) then s.ordered = now end
            end
            return
        end
        if s.target ~= target.id or action == 'idle' then
            local ok, err = c:order_attack(target)
            if M.debug then print('attack', target.id, ok, err) end
            if ok then
                s.target, s.ordered = target.id, now
            end
        end
        return
    end
    s.fight_since = nil
    s.fight_end = s.fight_end or now
    -- After a fight: back out of a shape change.
    if opts.use_abilities and action ~= 'ability' and now - s.ability_at > 2 then
        local form = pick_form(c, s, now, false, tactics)
        if form and c:order_ability(form.id, c) then
            s.ability_at, s.ordered = now, now
            return
        end
    end
    -- Buffs whenever they are ready (setting), also outside fights.
    if casting_buff(c, s, now) then return end
    if opts.use_abilities and opts.buffs == 'always' and action ~= 'ability' and now - s.ability_at > 2 then
        local a, use = pick_ability(c, s, now, nil, heroes, tactics, opts)
        if a and use == 'self' then share_start(c, s, a, now, opts) end
        if a and use == 'self' and c:order_ability(a.id, c) then
            s.ability_at, s.ordered = now, now
            s.self_at[a.id] = now
            cast_started(c, s, a.id, now)
            if a.id == SOAR then s.takeoff = now end
            return
        end
    end
    -- No fight: keep up with the leader (a held companion goes back to its spot instead and waits there).
    if s.target then
        s.target = nil
        if action ~= 'idle' then c:order_stop() end
    end
    if holding then
        local h = s.hold
        if h and dist(cx, cy, h.x, h.y) > M.HOLD_RETURN and now - s.ordered > 1 and action == 'idle' then
            if move(c, h.x, h.y, opts) then s.ordered = now end
        end
        return
    end
    if opts.formation == 'line' or opts.formation == 'square' then
        -- a formation: each to their own spot, also near the leader (the loose way only moves when left behind)
        local fx, fy = place(c, lx, ly, heroes, opts, slot, count)
        if dist(cx, cy, fx, fy) > (W.TILE or 54) * 1.2 and now - s.ordered > 0.7 then
            if move(c, fx, fy, opts) then s.ordered = now end
        end
    elseif d > opts.follow and now - s.ordered > 0.5 then
        local fx, fy = place(c, lx, ly, heroes, opts, slot, count)
        if move(c, fx, fy, opts) then s.ordered = now end
    end
end

-- The game's mercenaries of the party: the followers that have a portrait of their own. Summons (the Vampiress's wolves, a
-- Seraphim's spirits ...) are followers too and the game reserves them an empty slot in its portrait column, but they are no
-- party members: the portraits of this mod do not count them and the mercenary behaviour does not order them about.
function M.mercenaries()
    local out = {}
    for _, m in ipairs(gear.party.mercenaries()) do
        if m:portrait() then out[#out + 1] = m end
    end
    return out
end

-- One think of a mercenary (the game's own, following the party). Its own AI keeps running; 'assist' only points it
-- at the enemy the party fights (the nearest to the hero you play) when it stands idle or fights something else far
-- away, 'passive' calls it back to you when it strays into a fight. Nothing is teleported or scripted: escorts and
-- quest followers stay the game's.
function M.think_merc(m, leader, now, opts, behaviour)
    if behaviour == 'vanilla' or m:is_dead() or leader:is_dead() then return end
    local s = st(m.id)
    local mx, my, ml = m:position()
    local lx, ly, ll = leader:position()
    if not mx or not lx or ml ~= ll then return end
    local d = dist(mx, my, lx, ly)
    local action = m:action() or 'idle'
    if behaviour == 'passive' then
        if d > opts.follow * 2 and now - s.ordered > 1.5 then
            local fx, fy = formation(lx, ly, 1, 1, opts.follow * 0.6)
            if m:order_move(fx, fy) then s.ordered = now end
        end
        return
    end
    if d > opts.leash then return end
    local target = pick_target(m, mx, my, ml, lx, ly, {engage = opts.engage, leash = opts.leash})
    if target and action ~= 'ability' and (action == 'idle' or (s.target ~= target.id and now - s.ordered > 3)) then
        if m:order_attack(target) then s.target, s.ordered = target.id, now end
    elseif not target then
        s.target = nil
    end
end

-- War Cry (the Dwarf's Kriegsschrei, art 1089): the game gives its effect to the caster, to the caster's followers (quest and story
-- companions) and to the hero you play, but not to companions of this mod, who are heroes of their own. When a hero gets the effect, the
-- other heroes near them get a copy of it (the same entries, put there by the game's own function, so they last as long and work as well).
local WAR_CRY = 1089
local WAR_CRY_RANGE = 500    -- the game's own reach of the cry, in world units
local war_seen = {}          -- hero id -> the longest remaining time of the effect when last looked at (nil: none)

local function war_entries(h)
    local list = {}
    for _, e in ipairs(h:effects() or {}) do
        if is_from(e, WAR_CRY) then list[#list + 1] = e end
    end
    return list
end

local function war_left(list)
    local m = 0
    for _, e in ipairs(list) do m = math.max(m, e.scale) end
    return m
end

-- Called often (a few times a second). A hero is "fresh" when they have the effect and did not a moment ago, or have it with more time left
-- than before (a second cry while the first lasts): the cast they come from is shared with the heroes near them that have less of it.
function M.war_cry_step(heroes)
    if not heroes[1] or not heroes[1].effects then return end
    local has, left = {}, {}
    for _, h in ipairs(heroes) do
        if not h:is_dead() then
            local list = war_entries(h)
            if #list > 0 then has[h.id] = list; left[h.id] = war_left(list) end
        end
    end
    local fresh
    for _, h in ipairs(heroes) do
        local l = left[h.id]
        if l and (not war_seen[h.id] or l > war_seen[h.id] + 0.5) then
            fresh = fresh or {}
            fresh[#fresh + 1] = h
        end
    end
    if fresh then
        local src = fresh[1]
        for _, h in ipairs(fresh) do
            if h:casting() == WAR_CRY then src = h break end
        end
        local sx, sy, sl = src:position()
        if sx then
            for _, h in ipairs(heroes) do
                local hx, hy, hl = h:position()
                if h ~= src and not h:is_dead() and hx and hl == sl and dist(sx, sy, hx, hy) <= WAR_CRY_RANGE
                    and (left[h.id] or 0) + 0.5 < left[src.id] then
                    for _, e in ipairs(has[src.id]) do h:add_effect(e.effect, e.value, e.scale, e.source) end
                    left[h.id] = left[src.id]
                    if M.debug then print('war cry', src.id, '->', h.id) end
                end
            end
        end
    end
    war_seen = left
end

return M
