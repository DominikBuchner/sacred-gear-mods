---@type GearModManifest
return {
    id = 'buffwatch',
    name = 'Buff watch',
    version = '0.1.0',
    author = 'Sacred Gear',
    recommended = {'sacred-theme'},
    description = 'The buffs on your hero, mercenaries and companions as small boxes beside their portraits: icon, name, time left, a shade that runs down as the time runs out, '
        .. 'and a tooltip. Move it in the layout editor (ALT).',
    settings = {
        {id = 'show_hero', type = 'bool', label = 'Show Hero', default = true, section = 'Show'},
        {id = 'show_mercenaries', type = 'bool', label = 'Show Mercenaries', default = true, section = 'Show'},
        {id = 'show_companions', type = 'bool', label = 'Show Companions', default = true, section = 'Show', with_mod = 'companions'},
        {id = 'renderer', type = 'choice', label = 'Drawn with', default = 'gear',
         choices = {{value = 'gear', label = "Gear's own drawing"}, {value = 'rmlui', label = 'RmlUi document'}}},
        {id = 'bar', type = 'choice', label = 'Time shade', default = 'step', section = 'Look',
            choices = {{value = 'step', label = 'In whole steps'}, {value = 'smooth', label = 'Smooth'}, {value = 'off', label = 'Off'}},
            tooltip = 'For the RmlUi document: smooth redraws the boxes every frame, whole steps only when the shade moves a step'},
        {id = 'text', type = 'bool', label = 'Time left as text', default = true, section = 'Look'},
        {id = 'demo', type = 'number', label = 'Test buffs per hero', min = 0, max = 16, step = 1, default = 0, section = 'Test',
            tooltip = 'Made up buffs that start again when they run out, to see the boxes and measure their cost'},
        {id = 'frozen', type = 'bool', label = 'Test buffs stand still', default = false, section = 'Test'},
    },
}
