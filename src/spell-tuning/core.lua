-- Spell tuning, the logic without the game: who the caster is, how a percentage changes a spell's numbers.
local M = {}

M.ROLES = {'hero', 'companion', 'enemy', 'neutral', 'trap'}

-- Crowd control spells. Parameter 0 is their duration when a hero casts them (seconds = base + level * per level, at most the
-- cap), going by the spell's text, record and tooltip; only the root is checked in game (see docs/mods/spell-tuning.md).
M.DURATION = {
    [16] = 'Bannkreis der Angst', [18] = 'Irritation', [19] = 'Bekehrung', [25] = 'Fleisch zu Stein', [40] = 'Pflanzenkaefig',
    [67] = 'Hoellenfurcht',
}

-- The shortest duration (seconds) with which a hero's spell still does something: the root grows one plant per 5 s (at most 4),
-- so under 5 s there is no plant and the cast does nothing.
M.MINIMUM = {[40] = 5}

-- The record fields by what the player calls them. A spell record keeps `base + level * per_level` for each pair, listed as
-- base, per level.
M.GROUPS = {
    duration = {{'param0_base', 'param0_per_level'}},
    strength = {{'attack_mod_base', 'attack_mod_per_level'}, {'defense_mod_base', 'defense_mod_per_level'},
                {'speed_mod_base', 'speed_mod_per_level'}},
    damage = {{'value0_base', 'value0_per_level'}, {'value1_base', 'value1_per_level'}, {'value2_base', 'value2_per_level'},
              {'value3_base', 'value3_per_level'}},
}
-- Fields a plan writes or needs besides the pairs.
M.EXTRA = {'param0_cap'}

-- Spells whose attack and defence numbers are divisors, the victim keeping 100 / value of its own (Hoellenfurcht): the
-- percentage applies to what is taken away, 1 - 100 / value. Scaling the value itself under 100 would give the victim more.
M.DIVISOR = {[67] = true}

local TRAPS = {'trap', 'falle', 'fallen', 'spike', 'turret'}

-- The caster's role. info: {hero = the creature is a hero, played = it is the one the player plays, enemy = hostile to the
-- hero the player plays, name = its type name}.
function M.role(info)
    if info.hero then return info.played and 'hero' or 'companion' end
    local n = (info.name or ''):lower()
    for _, t in ipairs(TRAPS) do if n:find(t, 1, true) then return 'trap' end end
    return info.enemy and 'enemy' or 'neutral'
end

local function round(v) return math.floor(v + 0.5) end

local function clamp(v) return math.max(-32768, math.min(32767, v)) end

function M.scale(v, percent)
    if percent == 100 then return v end
    return round(v * percent / 100)
end

local function divisor(v, percent)
    if v <= 100 then return M.scale(v, percent) end
    local taken = math.min((1 - 100 / v) * percent / 100, 0.99)
    return round(100 / (1 - taken))
end

-- A pair of a spell whose cast level is known (a hero's): the value at that level is scaled and written as the base with 0 per
-- level. Scaling base and per level separately rounds a per level of 1 to 0 or leaves it, and the cap of the duration would
-- swallow the change.
local function at_level(out, id, group, f, original, p, level)
    local base, per = original[f[1]] or 0, original[f[2]] or 0
    local v = base + level * per
    local cap = group == 'duration' and original.param0_cap or 0
    if cap > 0 and v > cap then v = cap end
    if v == 0 then return end
    local n
    if group == 'strength' and M.DIVISOR[id] then n = divisor(v, p) else n = M.scale(v, p) end
    if group == 'duration' then
        local min = math.min(M.MINIMUM[id] or 1, v)
        if p > 0 and n < min then n = min end
        if cap > 0 then out.param0_cap = 0 end
    end
    out[f[1]] = clamp(n)
    if per ~= 0 then out[f[2]] = 0 end
end

-- A pair of a spell whose cast level Lua cannot read (a monster's): base and per level are scaled on their own, a per level the
-- game has stays at least 1 while the percentage is above 0.
local function by_field(out, id, group, f, original, p)
    local base, per = original[f[1]] or 0, original[f[2]] or 0
    if group == 'strength' and M.DIVISOR[id] and base > 100 then
        if base ~= 0 then out[f[1]] = clamp(100 + M.scale(base - 100, p)) end
    elseif base ~= 0 then
        out[f[1]] = clamp(M.scale(base, p))
    end
    if per ~= 0 then
        local n = M.scale(per, p)
        if n == 0 and p > 0 then n = per > 0 and 1 or -1 end
        out[f[2]] = clamp(n)
    end
end

-- The values to write for a spell: `original` is a table field -> value as the game made it, `percent` {duration, strength,
-- damage} in percent, `level` the spell level of the cast (a hero's), nil for another creature. The duration in the record is
-- written for heroes only, and for the spells of M.DURATION: how long a monster's root holds does not come from the record (see
-- M.hold). `paused`: a hero is in the pause after a root or stun (M.hold), so a monster's root grows no plant (a duration under
-- 5 s) and holds nobody.
function M.plan(id, original, percent, level, paused)
    local out = {}
    for group, fields in pairs(M.GROUPS) do
        local p = percent[group] or 100
        if p ~= 100 and (group ~= 'duration' or (level and M.DURATION[id])) then
            for _, f in ipairs(fields) do
                if level then at_level(out, id, group, f, original, p, level) else by_field(out, id, group, f, original, p) end
            end
        end
    end
    if paused and not level and M.MINIMUM[id] then
        out.param0_base = 0
        if (original.param0_per_level or 0) ~= 0 then out.param0_per_level = 0 end
    end
    return out
end

-- Seconds an effect of crowd control spell `id` from a creature that is no hero holds a hero. `state` is that hero's own table,
-- `seconds` what the game gave the effect, `percent` the caster role's duration, `pause` the seconds after it in which no other
-- one takes hold, `now` the time in seconds. One cast puts several effects (the root: one per plant) at once.
function M.hold(state, id, seconds, percent, pause, now)
    local cast = state.cast
    local same = cast and cast.id == id and now - cast.at < 0.5
    if not same then
        -- dropped: but the game puts this effect over a running one, which must keep the time it has left
        if state.blocked_until and now < state.blocked_until then
            return math.max(0, cast and (cast.till or 0) - now or 0)
        end
        cast = {id = id, at = now}
        state.cast = cast
    end
    local n = seconds * percent / 100
    cast.seconds, cast.till = n, now + n
    if pause > 0 and n > 0 then state.blocked_until = math.max(state.blocked_until or 0, now + n + pause) end
    return n
end

-- A cast that arrives while the hero is still held renews the effect with the game's own time, without a new effect the mod
-- could change, and the plants of a root hold on their own. Asked each frame with `held` = the hero (or its horse) still has the
-- effect of a crowd control spell: true when the mod must take it off. In the pause everything that still holds goes at once
-- (once the shortened time of the cast is over), without a pause the renewed effect gets the shortened time once more.
function M.expired(state, held, pause, now)
    local cast = state.cast
    if cast and now < cast.till + 0.2 then return false end
    if not held then state.cast = nil return false end
    if pause > 0 and state.blocked_until and now < state.blocked_until then state.cast = nil return true end
    if not cast then return false end
    if pause > 0 or cast.again or cast.seconds <= 0 then state.cast = nil return true end
    cast.again, cast.till = true, now + cast.seconds
    return false
end

-- Whether the pause of `state` (a hero's table of M.hold) is running.
function M.paused(state, now)
    return state.blocked_until ~= nil and now < state.blocked_until
end

return M
