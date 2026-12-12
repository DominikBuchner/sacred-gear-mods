-- Run: -gear-auto -gear-load=1 -gear-mods=buffwatch,buffwatch_selftest (without buffwatch: the frame time without it). For frame times set
-- FpsLimit=0 and VSync=0; buffwatch's settings (demo, bar, text, frozen) come from the run's gear_mods.json.
if not gear.auto then return end
local A, party = gear.auto, gear.party

local frames = 0
gear.on('draw', function() frames = frames + 1 end)

gear.task(function()
    A.wait_for_menu(120)
    if not A.wait_for_game(180) then return A.quit(2) end
    gear.wait(2)
    for _, class in ipairs({'seraphim', 'gladiator', 'battlemage', 'darkelf', 'woodelf', 'vampiress'}) do
        local c, why = party.recruit(class, {experience = 100000})
        if not c then print('FAIL recruit ' .. class .. ': ' .. tostring(why)) end
    end
    gear.wait(2)
    gear.buffs.define({id = 'test', name = 'Test ward', stats = {resist_fire = 5}, seconds = 120})
    for _, h in ipairs(party.heroes()) do gear.buffs.apply(h, 'test') end
    A.move(400, 400)
    gear.wait(6)
    print('heroes', #party.heroes())
    local f0, t0 = frames, os.clock()
    gear.wait(20)
    local n, s = frames - f0, os.clock() - t0
    print(('RESULT frames %d seconds %.2f ms_per_frame %.3f'):format(n, s, s * 1000 / math.max(1, n)))
    A.screenshot('buffs')
    -- the first box, for its tooltip
    local st = gear.ui.state()
    A.move(A.ui_to_pixels((st.screen_right or 1024) - 104 - 6 * 34 + 15, 31))
    gear.wait(1)
    A.screenshot('tooltip')
    A.quit(0)
end)
