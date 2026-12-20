-- Logic test of the spell-tuning mod outside the game (src/spell-tuning/core.lua). From the repository root:
--     luajit tests/spell_tuning_test.lua
local failures = 0
local function ok(c, name) if not c then failures = failures + 1; print('FAIL ' .. name) end end

package.path = 'src/spell-tuning/?.lua;' .. package.path
local core = require('core')

ok(core.role({hero = true, played = true}) == 'hero', 'played hero')
ok(core.role({hero = true, played = false}) == 'companion', 'companion')
ok(core.role({enemy = true, name = 'WOLF.GRN'}) == 'enemy', 'enemy')
ok(core.role({enemy = false, name = 'VILLAGER'}) == 'neutral', 'neutral')
ok(core.role({enemy = true, name = 'SpikeTrap'}) == 'trap', 'trap by name')

ok(core.scale(15, 100) == 15 and core.scale(15, 50) == 8 and core.scale(15, 0) == 0 and core.scale(10, 150) == 15, 'scale')

-- A hero's cast: the value at the level is scaled, the cap is applied first.
local root = {param0_base = 14, param0_per_level = 1, param0_cap = 30}
local half = {duration = 50, strength = 100, damage = 100}
local p = core.plan(40, root, half, 6)
ok(p.param0_base == 10 and p.param0_per_level == 0 and p.param0_cap == 0, 'a hero root at level 6 halves (20 s -> 10 s)')
ok(core.plan(40, root, half, 40).param0_base == 15, 'above the cap the capped time is halved')
ok(core.plan(40, root, {duration = 20, strength = 100, damage = 100}, 1).param0_base == 5, 'a root never under 5 s: no plants below')
ok(core.plan(40, root, {duration = 0, strength = 100, damage = 100}, 1).param0_base == 0, '0 percent removes it')
ok(core.plan(25, {param0_base = 1}, {duration = 10}, 1).param0_base == 1, 'at least one second')
ok(next(core.plan(40, root, {duration = 100, strength = 100, damage = 100}, 6)) == nil, '100 percent writes nothing')
-- a monster's cast: the record's duration is left alone
ok(next(core.plan(40, root, half, nil)) == nil, 'monster duration is not in the record')
-- a spell that is not a crowd control spell keeps its parameter 0 (healing amounts live there)
ok(next(core.plan(7, {param0_base = 10, param0_per_level = 50}, half, 3)) == nil, 'duration leaves other spells alone')

local dmg = {value0_base = 10, value0_per_level = 1, attack_mod_base = 20}
p = core.plan(5, dmg, {strength = 100, damage = 40}, 20)
ok(p.value0_base == 12 and p.value0_per_level == 0 and p.attack_mod_base == nil, 'hero damage 40 % of 30')
p = core.plan(5, dmg, {strength = 100, damage = 40}, nil)
ok(p.value0_base == 4 and p.value0_per_level == 1, 'monster damage: the per level never rounds to nothing')
ok(core.plan(5, dmg, {damage = 0}, nil).value0_per_level == 0, 'monster damage 0 percent')

-- Hoellenfurcht: the numbers are divisors, a smaller percentage must take less away
local dread = {attack_mod_base = 110, attack_mod_per_level = 10}
local v = core.plan(67, dread, {strength = 50}, 10).attack_mod_base      -- 210: takes 52 %, half of it is 26 %
ok(v == 135, 'dread of a hero at 50 %')
ok(core.plan(67, dread, {strength = 0}, 10).attack_mod_base == 100, 'dread at 0 % takes nothing')
ok(core.plan(67, dread, {strength = 50}, nil).attack_mod_base == 105, 'dread of a monster')

-- Crowd control from monsters on a hero
local s = {}
ok(core.hold(s, 40, 3, 50, 0, 10) == 1.5, 'a monster root at 50 %')
ok(core.hold(s, 40, 3, 50, 0, 10) == 1.5, 'the next plant of the same cast')
s = {}
ok(core.hold(s, 40, 3, 100, 5, 10) == 3, 'first root holds')
ok(core.hold(s, 40, 3, 100, 5, 10.1) == 3, 'its other plants too')
local rest = core.hold(s, 40, 3, 100, 5, 12)
ok(rest > 0.9 and rest < 1.2, 'a root during the first one does not extend or cut it')
ok(core.hold(s, 40, 3, 100, 5, 14) == 0, 'a root within the pause is dropped')
ok(core.hold(s, 25, 20, 100, 5, 17) == 0, 'a stun within the pause is dropped')
ok(core.hold(s, 40, 3, 100, 5, 18.5) == 3, 'after the pause it holds again')
-- a second cast renewed the effect without a new one
s = {}
core.hold(s, 40, 3, 50, 0, 10)
ok(core.expired(s, true, 0, 11) == false, 'not before its time is up')
ok(core.expired(s, true, 0, 12) == false, 'renewed: gets the shortened time once more')
ok(core.expired(s, true, 0, 14) == true, 'then it is taken off')
s = {}
core.hold(s, 40, 3, 100, 5, 10)
ok(core.expired(s, true, 5, 14) == true, 'with a pause a renewed effect is taken off at once')
s = {}
core.hold(s, 40, 3, 50, 0, 10)
ok(core.expired(s, false, 0, 12) == false and s.cast == nil, 'ran out by itself')

-- the pause: a root that still holds (a plant of its own, after the time of the cast) goes off, also when no cast is known any more
s = {}
core.hold(s, 40, 3, 100, 5, 10)
ok(core.expired(s, false, 5, 13.5) == false and s.cast == nil, 'the cast is over and nothing holds')
ok(core.expired(s, true, 5, 16) == true, 'in the pause a root that holds is taken off even without a cast')
ok(core.expired(s, true, 5, 40) == false, 'after the pause it is left alone')
ok(core.paused(s, 16) == true and core.paused(s, 40) == false and core.paused({}, 1) == false, 'paused')
-- a monster's root in the pause grows no plants; other casts and heroes are not touched
local druid = {param0_base = 14, param0_per_level = 1, param0_cap = 30}
local full = {duration = 100, strength = 100, damage = 100}
local pp = core.plan(40, druid, full, nil, true)
ok(pp.param0_base == 0 and pp.param0_per_level == 0, 'a monster root during the pause has no duration (no plant)')
ok(core.plan(40, druid, full, nil, false).param0_base == nil, 'without a pause nothing is written')
ok(core.plan(40, druid, full, 6, true).param0_base == nil, 'a hero is not held back by the pause')
ok(core.plan(25, {param0_base = 12}, full, nil, true).param0_base == nil, 'the stun has no plants: left to the effect')

if failures == 0 then print('spell-tuning: all tests passed') else os.exit(1) end
