# Sell under value

Sell items from your backpack anywhere, without walking to a merchant, for a part of their value.

## What you need

Sacred Gear and the mod itself in your `mods` folder (see [Install](../Install.md)).

## How to use it

Open the inventory, hold **Shift** and point at an item in the backpack. The line above the cursor shows what you get; a left click sells it.

- You get 50 % of the price on the item's tooltip (adjustable).
- Set and unique items take a second click.
- Quest items are never sold.
- Only the backpack is sold from: not worn items, not the chest, not a merchant's wares.
- A sale cannot be undone.

## Settings

Open the Mods screen with **F11** and pick the mod.

| Setting | What it does |
|---|---|
| Selling on | Off: Shift+click works as in the plain game. |
| Gold paid (% of the item's price) | 5 to 100, default 50. |
| Click twice for set and unique items | Guards against selling them by accident. |

## Development

- **Files:** `src/sell-under-value/mod.lua` (manifest) and `main.lua`.
- **Depends on:** `gear.ui.hovered_item`, `gear.ui.item_tooltip_text` (the price), `gear.ui.region` (takes the click), `gear.inv` and `creature:add_gold`.
