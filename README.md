# Sacred Gear mods

<a href="https://kirides.github.io/sacred-bild/add-to-mod-manager.html?index=https%3A%2F%2Fraw.githubusercontent.com%2Fkirides%2Fsacred-gear-mods%2Fmain%2Fmod-index.json"><img src="docs/images/gear-mod-manager.png" alt="Gear Mod Manager icon" width="56" align="middle"> <img src="https://img.shields.io/badge/Gear_Mod_Manager-Add_this_source-2e7d32?style=for-the-badge" alt="Add to Gear Mod Manager" align="middle"></a>
<!-- GitHub strips gear-mod-manager:// links, so the button opens an https page that hands the link to the manager (docs/add-to-mod-manager.html in sacred-bild). -->
Have the [Gear Mod Manager](https://github.com/kirides/sacred-mod-manager)? Press the button to add this repository's index as a source (it asks first).

**More Sacred Gold, from small Lua scripts.** These are mods for [Sacred Gear](https://github.com/kirides/sacred-bild/blob/main/docs/Gear.md),
the mod kit of [SacredBild](https://github.com/kirides/sacred-bild) for the GOG / Steam Sacred Gold (also the German
build). A mod is a folder you copy into the game's `mods` folder; you switch it on or off in game.

## For players

### What you get

Click a name for the mod's page: how to use it, its settings and keys, and notes for anyone who wants to tinker with it.
The pictures are screenshots from the game, taken by a script ([how](docs/Screenshots.md)); the numbers and names of the server mods are examples.

| Mod | Preview | What it does |
|---|---|---|
| [**Autosave**](docs/Autosave.md) | <img src="docs/images/autosave.jpg" width="220" alt="Autosave"> | Saves the game every few minutes into its own slots. F6 saves right now. |
| [**Shared stash**](docs/SharedStash.md) | <img src="docs/images/shared-stash.jpg" width="220" alt="Shared stash"> | One stash for all your heroes, next to the chest window. Works in LAN games too. |
| [**Better SaveLoad**](src/better-saveload/README.md) | <img src="docs/images/better-saveload.jpg" width="220" alt="Better SaveLoad"> | A clearer savegame screen with the Save tab first. |
| [**Enhanced Chat**](docs/mods/enhanced-chat.md) | <img src="docs/images/enhanced-chat.jpg" width="220" alt="Enhanced Chat"> | A chat window with scrollback, tabs for global, private and system messages, a player filter and item names in their rarity colour. |
| [**Key bindings**](docs/mods/key-bindings.md) | <img src="docs/images/key-bindings.jpg" width="220" alt="Key bindings"> | Choose the keys and mouse buttons of the game's actions (two per action), and quick cast combat arts with one press. |
| [**Drop tuning**](docs/DropTuning.md) | <img src="docs/images/drop-tuning.jpg" width="220" alt="Drop tuning"> | More or fewer drops, better rarity odds, creatures drop the gear you could otherwise only disarm from them, optional fair random numbers. |
| [**Balance editor**](docs/mods/balance-editor.md) | <img src="docs/images/balance-editor.jpg" width="220" alt="Balance editor"> | Edit the game's balance.bin in game: difficulty multipliers, creature health, skill curves, loot chances, prices, movement speed. Your own overlay, the game's file is never touched; export and import balance patches. Ctrl+Shift+B. |
| [**Loot filter**](docs/mods/lootfilter.md) | <img src="docs/images/lootfilter.jpg" width="220" alt="Loot filter"> | Picks up only the items you want and dims the rest on the ground. F5. |
| [**Loot log**](docs/mods/lootlog.md) | <img src="docs/images/lootlog.jpg" width="220" alt="Loot log"> | A list of what dropped and what you picked up. F3. |
| [**Sell under value**](docs/mods/sell-under-value.md) | | Shift+left click sells a backpack item anywhere, for a part of its value. |
| [**Companions**](docs/mods/companions.md) | <img src="docs/images/companions.jpg" width="220" alt="Companions"> | A party of heroes in single player: recruit companions of any class with their own gear, skills and experience, play any of them (click a portrait, PageDown), the others follow and fight with their combat arts, spells and combos. Home. |
| [**Beastmaster**](docs/mods/beastmaster.md) | <img src="docs/images/beastmaster.jpg" width="220" alt="Beastmaster"> | Animals that travel with your hero: allies that fight at your level and grow with you, pets that follow and cannot be hurt. Every animal of the game, each with its own size. The companions' shared buffs reach them too. Ctrl+B. Single player and network games. |
| [**Name editor**](docs/mods/name-editor.md) | <img src="docs/images/name-editor.jpg" width="220" alt="Name editor"> | Build character names with colors, icons and gradients; copy the raw text Sacred stores. Ctrl+Shift+N. Also a [web page](docs/name-editor/index.html). |
| [**Custom classes**](docs/mods/custom-classes.md) | <img src="docs/images/custom-classes.jpg" width="220" alt="Custom classes"> | Heroes with a class of your own: a Seraphim with Battle Mage fire, a Gladiator that casts. A class is a profile on one of the eight hero bodies (skills, arts from any class, runes), written by the Sacred Class Editor or by hand. Ctrl+Shift+C. |
| [**Art bars**](docs/mods/art-bars.md) | <img src="docs/images/art-bars.jpg" width="220" alt="Art bars"> | Extra bars of slots for your combat arts, spells and combos (also the copies and chains of Custom classes), with keys (Ctrl+1 ...), cooldowns and the controller. |
| [**Item comparison**](docs/mods/item-compare.md) | <img src="docs/images/item-compare.jpg" width="220" alt="Item comparison"> | Hover an item and see, in green and red, what it changes compared with what your hero (or a companion) wears in that slot. Works with the controller's cursor too. |
| [**Damage meter**](docs/mods/damagemeter.md) | <img src="docs/images/damagemeter.jpg" width="220" alt="Damage meter"> | Damage and DPS, for you and your party. Ctrl+D. |
| [**Session tracker**](docs/mods/sessiontracker.md) | <img src="docs/images/sessiontracker.jpg" width="220" alt="Session tracker"> | Time played, kills, gold and experience, with rates per hour. F2. |
| [**Spawn rate**](docs/mods/spawn-rate.md) | <img src="docs/images/spawn-rate.jpg" width="220" alt="Spawn rate"> | Multiply the creatures the game spawns, from 1x to 100x, with safeguards for the frame rate. Single player and network games (each computer multiplies the creatures it simulates). |
| [**Improved shops**](docs/mods/improved-shops.md) | <img src="docs/images/improved-shops.jpg" width="220" alt="Improved shops"> | Merchants that sell gear sometimes stock magic and rare pieces made for your hero's level. They stay until the game resets the shop, so reopening it shows the same wares. |
| [**Town Portal**](docs/mods/town-portal.md) | <img src="docs/images/town-portal.jpg" width="220" alt="Town Portal"> | The Town Portal Scroll: reading it saves where you stand and opens the game's list of teleport portals you have found, as a window for mouse, keys and controller. You arrive at the portal you pick, a portal of the mod opens there, and stepping through takes you back. Sold by merchants. Single player and network games. |
| [**No global cooldown**](docs/mods/no-global-cooldown.md) | | Every combat art and spell keeps its own cooldown: using one no longer puts the others of its group on cooldown. For your hero and your companions. |
| **Buff watch** | | The buffs on your hero and companions as small boxes with the time left and a tooltip. Move it in the layout editor (ALT). |
| [**NPC example**](docs/mods/npc-example.md) | <img src="docs/images/npc-example.jpg" width="220" alt="NPC example"> | A custom NPC to read and copy: Nirael the Collector has a name of her own, dialog pages whose buttons open a window of the mod, and walks between two places by the game's clock. Click her to talk; Ctrl+Shift+M calls her. Single player and network games. |
| [**Spell tuning**](docs/mods/spell-tuning.md) | <img src="docs/images/spell-tuning.jpg" width="220" alt="Spell tuning"> | Shorten or strengthen root, stun, fear, spell strength and damage by who casts the spell: you, companions, enemies, neutrals or traps. Single player. |
| [**Minimap**](docs/mods/minimap.md) | <img src="docs/images/minimap.jpg" width="220" alt="Minimap"> | The game's world map as a round or square overlay that follows the hero, with zoom levels, a frame and compass, and the trader symbols. |
| [**Region counter**](docs/mods/region-counter.md) | <img src="docs/images/region-counter.jpg" width="220" alt="Region counter"> | The kills a region needs before its Region Boss quest: set your own number, and keep the count when you leave the region or quit. |
| [**Layout editor**](docs/mods/layout.md) | <img src="docs/images/layout.jpg" width="220" alt="Layout editor"> | Move the game's windows and mod panels where you want them. Hold Alt. |
| [**Realm picker**](docs/mods/realms.md) | <img src="docs/images/realms.jpg" width="220" alt="Realm picker"> | Choose the online play server for Closed and Open Internet. |
| [**Auction house**](src/auction-house/README.md) | <img src="docs/images/auction-house.jpg" width="220" alt="Auction house"> | Buy and sell items between players. Needs a multiplayer game (useless in single player). |
| [**World events**](src/world-events/README.md) | <img src="docs/images/world-events.jpg" width="220" alt="World events"> | A progress bar for the server's world event. |
| [**Sector tools**](src/sector-tools/README.md) | <img src="docs/images/sector-tools.jpg" width="220" alt="Sector tools"> | For server admins: sector and grid cell, recording areas. Not in the release zip. |
| [**Achievements**](docs/mods/achievements.md) | <img src="docs/images/achievements.jpg" width="220" alt="Achievements"> | Messages for achievements and the daily login reward. Needs a server script. |
| [**Bounty board**](docs/mods/bounty.md) | <img src="docs/images/bounty.jpg" width="220" alt="Bounty board"> | Bounties to hunt, with progress and rewards. Works alone in single player (make your own bounties and automatic triggers, e.g. for streams), shows the server's board in network games. Ctrl+J. Also [daily and weekly quests](docs/mods/bounty.md#daily-and-weekly-quests) with a streak bonus (Ctrl+Shift+D). |
| [**Build sharer**](docs/mods/buildsharer.md) | <img src="docs/images/buildsharer.jpg" width="220" alt="Build sharer"> | Publish your build and browse the builds of others. Ctrl+K. Needs a server script. |
| [**Quest helper**](docs/mods/questhelper.md) | <img src="docs/images/questhelper.jpg" width="220" alt="Quest helper"> | Quest items and the server's quest records with hints. Ctrl+U. Needs a server script. |
| [**Server feed**](docs/mods/serverfeed.md) | <img src="docs/images/serverfeed.jpg" width="220" alt="Server feed"> | Rare finds and hero deaths on screen. Needs a server script. |
| [**Twitch Integration**](docs/mods/twitch_integration.md) | <img src="docs/images/twitch_integration.jpg" width="220" alt="Twitch Integration"> | Turns rewards, bits and chat into actions in your game. Base mod. |
| [**Twitch Integration: actions**](docs/mods/twi_sacred.md) | <img src="docs/images/twi_sacred.jpg" width="220" alt="Twitch Integration: actions"> | Viewers spawn monsters, give gold, heal or teleport your hero. |

Each mod is switched on or off in the **Mod manager** (**F11**, or the *Mods* button under the escape menu), where you also change its settings and keys.

### Sacred ReBorn

The mod for Sacred ReBorn lives in a repository of its own:
[sacred-gear-reborn-decomp](https://github.com/kirides/sacred-gear-reborn-decomp).

### Recommended installation: Gear Mod Manager

The easiest way to get SacredBild, Sacred Gear and these mods, and to keep them updated, is the
[**Gear Mod Manager**](https://github.com/kirides/sacred-mod-manager):

1. Download the newest `Gear-Mod-Manager-nightly-win-x64.zip` from its [releases](https://github.com/kirides/sacred-mod-manager/releases) (under **Assets**).
2. Unzip it into the folder with `Sacred.exe` and start `Gear Mod Manager.exe`.
3. Open **Browse**: install the plugins **Sacred-Bild** and **Sacred Gear** (tab **Plugins**), then the mods you like (tab **Mods**).
4. Press **Start Sacred**.

![Gear Mod Manager, Browse](https://raw.githubusercontent.com/kirides/sacred-mod-manager/main/docs/images/02-browse-dark.png)

### Install by hand

1. Install [SacredBild and Sacred Gear](https://github.com/kirides/sacred-bild#install): extract a release zip into
   the game folder. `SacredGear.dll` next to the game loads with SacredBild.
2. Copy the folders you want from `src` to the game's `mods` folder: `src\autosave` becomes `mods\autosave`,
   `src\shared-stash` becomes `mods\shared-stash`. Leave the `*_selftest` folders out; they are tests.
3. Start the game and press **F11**: the mods are listed, each can be switched on or off.

Details, settings, controller use and limits: [Install](docs/Install.md), [Autosave](docs/Autosave.md),
[Shared stash](docs/SharedStash.md), [Controller](docs/Controller.md).

---

## Technical overview

> **AI disclosure:** like SacredBild, these mods are developed with an AI coding assistant (Anthropic's Claude), at the
> maintainer's direction; the maintainer decides what goes in and tests the changes in the game.

Each mod is a folder in `src`: `mod.lua` is the manifest (id, version, settings, keys), `main.lua` the code, in Lua
(LuaJIT) on Sacred Gear's API ([GearApi](https://github.com/kirides/sacred-bild/blob/main/docs/GearApi.md)).

| Folder | |
|---|---|
| `src/autosave` | Periodic autosave. [README](src/autosave/README.md) |
| `src/autosave_selftest` | Automation self test of the autosave mod |
| `src/npc-example` | An example of Sacred Gear's custom NPCs (`gear.npc`). [Doc](docs/mods/npc-example.md) |
| `src/npc-example_selftest` | Automation self test of the NPC example |
| `src/buffwatch` | Buffs of the hero and companions on screen. |
| `src/buffwatch_selftest` | Automation self test and frame time measurement of Buff watch |
| `src/town-portal` | Town Portal Scroll and portal. [Doc](docs/mods/town-portal.md) |
| `src/town-portal_selftest` | Automation self test of Town Portal |
| `src/item-effects` | An example of effects on items and heroes (`gear.pfx.bind`): a thunder warhammer and a set with a poison mist. [Doc](docs/mods/item-effects.md) |
| `src/item-effects_selftest` | Automation self test of the item effects example |
| `src/weapon-veils` | Effects along weapon models: a black veil, a frost veil, red mist, green mist. [Doc](docs/mods/weapon-veils.md) |
| `src/weapon-veils_selftest` | Automation self test of the weapon veils example |
| `src/improved-shops` | Better pieces in merchants' stock, added when the game stocks a shop. [Doc](docs/mods/improved-shops.md) |
| `src/improved-shops_selftest` | Automation self test of Improved shops (opens a merchant, checks the finds and that a reopened shop keeps its stock) |
| `src/better-saveload` | The savegame screen on Gear's replaced windows. [README](src/better-saveload/README.md) |
| `src/better-saveload_selftest` | Automation self test of Better SaveLoad |
| `src/enhanced-chat` | A chat window with scrollback, tabs and rarity colours, on `gear.chat`. [Doc](docs/mods/enhanced-chat.md) |
| `src/enhanced-chat_selftest` | Automation self test of Enhanced Chat |
| `src/drop-tuning` | Drop chance, rarity weights and drop random numbers on `gear.drops`. [Doc](docs/DropTuning.md) |
| `src/drop-tuning_selftest` | Automation self test of the drop-tuning mod |
| `src/balance-editor` | Edits bin\balance.bin through a file overlay owned by the mod. [Doc](docs/mods/balance-editor.md) |
| `src/balance-editor_selftest` | Automation self test of the balance editor |
| `src/world-events` | A movable progress bar for the game server's world event (needs the remake server's `world_events.lua`). [README](src/world-events/README.md) |
| `src/world-events_selftest` | Automation self test of the world-events mod |
| `src/sector-tools` | For server admins: the sector id and grid cell you stand in, boundaries on the ground, recording areas by walking, copy-to-clipboard of the config line for the server's `world_events.lua`. [README](src/sector-tools/README.md) |
| `src/sector-tools_selftest` | Automation self test of the sector-tools mod |
| `src/achievements`, `buildsharer`, `questhelper`, `serverfeed` | Clients of the SacredEngineRemake server mods. [Doc](docs/ServerMods.md) |
| `src/bounty`, `src/bounty_selftest`, `src/quests_selftest` | Bounty board and daily / weekly quests: own board and quests in single player, the server's in network games, and the self tests. [Doc](docs/mods/bounty.md); logic tests `tests/bounty_hooks_test.lua`, `tests/bounty_board_test.lua`, `tests/quests_test.lua` |
| `server-scripts/daily_quests.lua` | The game server's half of the daily and weekly quests (copy it into the server's `scripts` folder) |
| `src/lootfilter` | Loot filter: pick up by class, quality and category, dim the rest |
| `src/sell-under-value` | Sell backpack items anywhere for a part of their price |
| `src/layout` | Layout editor: move the game's windows and mod panels |
| `src/realms` | Realm picker for the online play server |
| `src/twitch_integration`, `src/twi_sacred` | Twitch Integration: the connector's pipe and the actions (monsters, gold, heal, teleport) |
| `src/name-editor`, `src/name-editor_selftest` | Name editor: colors, icons and gradients for character names; its window and the web page (`tools/make_name_editor_web.py`) share one fragment. [Doc](docs/mods/name-editor.md) |
| `src/sprite-browser` | All UI images with their numbers in the mod's page; the `.sprite-N` classes of the theme. [Doc](docs/mods/sprite-browser.md) |
| `src/sacred-theme` | The shared RmlUi look (game frame, buttons, orbs, sliders, tab bars, controller prompts); optional: the mods look plainer without it |
| `src/sessiontracker`, `src/lootlog`, `src/damagemeter` | Session mods. [Doc](docs/SessionMods.md); logic test `tests/session_mods_test.lua` |
| `src/item-compare`, `src/item-compare_selftest` | Item comparison tooltips and its self test. [Doc](docs/mods/item-compare.md) |
| `src/beastmaster`, `beastmaster_selftest`, `beastmaster_buffs_selftest` | Animals that travel with the hero (allies and pets) and the self tests. [Doc](docs/mods/beastmaster.md); logic test `tests/beastmaster_test.lua` |
| `src/minimap` | The world map as a hero-centred overlay. [Doc](docs/mods/minimap.md); logic test `tests/minimap_test.lua` |
| `src/region-counter` | Region Boss kill counters on `gear.data.regions`. [Doc](docs/mods/region-counter.md); logic test `tests/region_counter_test.lua` |
| `tests/modmock` | Smoke tests of buildsharer and questhelper without the game ([how](tests/modmock/README.md)) |
| `src/shared-stash` | The shared stash, built on `gear.inv`; includes its self tests. [README](src/shared-stash/README.md) |
| `tools/readme-shots` | Takes this README's screenshots in a copy of the game folder ([how](docs/Screenshots.md)) |

Editor support: `.luarc.json` points LuaLS at `../sacred-bild/gear/meta` (check both repositories out side by side).
The self tests run the real game without a player (`-gear-auto`); see each mod's README and the
[automation](https://github.com/kirides/sacred-bild/blob/main/docs/Gear.md#automation) docs.

## Documentation

| Document | Contents |
|---|---|
| [Install](docs/Install.md) | Installing Sacred Gear and the mods, the Mods screen, updating |
| [Autosave](docs/Autosave.md) | Timer, slots, settings, loading an autosave |
| [Drop tuning](docs/DropTuning.md) | Drop chance, rarity weights, carried gear, the generator; the self test |
| [Shared stash](docs/SharedStash.md) | Using the stash, LAN, limits, the file, savegame caveats |
| [Server mods](docs/ServerMods.md) | The five clients of the remake server's scripts: install, hotkeys, settings |
| [Mod events](docs/ModEvents.md) | Events mods publish for other mods (bounty, quests, world events) and how to subscribe |
| [Session mods](docs/SessionMods.md) | Session tracker, loot log, damage meter |
| [Hotkeys](docs/Hotkeys.md) | Install, default keys and the clashes between mods |
| [Controller](docs/Controller.md) | Using the mods with a gamepad |
| [Screenshots](docs/Screenshots.md) | Re-taking the README's screenshots |
| [Names and IDs](docs/NamesAndIds.md) | Mods save ids and show localized names; migrating saved names |
| [Mod index](docs/ModIndex.md) | The `mod-index.json` format for mod managers |

## Mod manager index

[`mod-index.json`](mod-index.json) lists the mods of this repository for desktop mod managers; the Gear Mod Manager
reads it from the branch. The release workflow writes it after publishing a release, so it always points to that release's
`mods.zip` by tag. Other repositories can publish their own `mod-index.json` the same way, and an index can
also point at other indexes. The full format is in [Mod index](docs/ModIndex.md).
See [Generating the index](docs/ModIndex.md#generating-the-index).

| Field | |
|---|---|
| `schema` | Format version, `1` |
| `name`, `author`, `description`, `homepage` | Who publishes the index |
| `download` | `url` of the zip and its `version` (the latest tag, or `latest`) |
| `mods[]` | One entry per mod: `id` (the id of its `mod.lua`), `path` (the folder inside the zip, `mods/<name>`), `name`, `version`, `author`, `description`, optional `tags`, `thumbnail`, `requires`, `recommended`, `defaultEnabled`, `download` |
| `indexes[]` | Optional: other indexes to follow, each `url` (absolute https, or relative to this index) and an optional `name` |

## Versioning

`tools/bump_versions.py` raises the `version` of each mod from the git history, so nobody edits it by hand. Per mod it looks at the commits since
the last version bump of that mod (the last commit that changed its `version = '...'` line): any change to a non-test file raises the **patch**
number, a commit message with `feat(<mod>)` raises **minor**, one with `break(<mod>)` raises **major** (spaces and case do not matter,
`feat(a, b)` counts for both mods). Test files (`tests`, `tools`, names ending in `test`) do not count.

```
python tools/bump_versions.py            # show the plan
python tools/bump_versions.py --commit   # bump, one commit per mod
python -m unittest tools/test_bump_versions.py tools/test_make_mod_index.py
```
