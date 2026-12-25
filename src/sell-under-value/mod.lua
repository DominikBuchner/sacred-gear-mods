---@type GearModManifest
return {
    id = 'sell-under-value',
    name = 'Sell under value',
    version = '0.1.0',
    author = 'DominikBuchner',
    description = 'Shift+left click sells a backpack item anywhere, for a part of its value.',
    config = {
        enabled = true,
        percent = 50,           -- of the price the item's tooltip shows
        confirm_valuable = true,
    },
    settings = {
        {id = 'enabled', type = 'bool', label = 'Selling on', default = true},
        {id = 'percent', type = 'number', label = 'Gold paid (% of the item\'s price)', min = 5, max = 100, step = 5, default = 50},
        {id = 'confirm_valuable', type = 'bool', label = 'Click twice for set and unique items', default = true},
    },
}
