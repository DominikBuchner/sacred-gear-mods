## v1.1.2 (2026-12-20)

- Fixed: extras no longer come out as allies (NPC tag, not attackable) when the original turned friendly; one that does is removed.
- Fixed: creatures the game makes as copies of a hurt monster (Split modifier, summons) were multiplied like new spawns; they are now left alone.
- Improved: extras appear 1 to 3 tiles from their original instead of 1.5 to 5, so fewer end up behind walls or cliffs.

## v1.1.1 (2026-12-08)

- Fixed: extra creatures are no longer written into savegames, where they piled up and made saves large. After a load, the ones that were still alive are made again next to their original. Needs Sacred Gear 0.29.0 or newer.
- Fixed: the limit "Most extra creatures at once" started again from zero after every load.
- Note: from a savegame that already holds extra creatures, only the ones the mod still knows as extras are left out of the next save; older ones stay as ordinary creatures.

## v1.1.0 (2026-11-30)

- New: works in network games (LAN, open net) when every player has the mod: each computer multiplies the creatures it simulates, the extras go for the nearest player's hero, and they are made through Sacred Gear's creature packets so every computer has them.

## v1.0.6 (2026-11-26)

- Fixed: extra creatures are level 1 with 100 health on a Sacred Gear older than 0.9.0, which does not copy the level of the original. The mod index now asks for Sacred Gear 0.9.0 or newer, and the log names the problem once if it happens anyway.

## v1.0.5 (2026-11-24)

- Fixed: Switching to a companion no longer multiplies the creatures around you again.

## v1.0.4 (2026-11-21)

- Improved: Extra creatures near you attack you, as creatures the game places do.
- Fixed: Extra creatures keep the faction of the creature they copy, so hostile ones stay hostile.

## v1.0.3 (2026-11-20)

- New: 'Creatures already there' setting, on by default, multiplies creatures from savegames and visited areas.
- Improved: loading a savegame no longer multiplies creatures it already multiplied.
- Improved: the nearest creatures are multiplied first.
- Improved: the status page shows extras from the world and newly spawned ones separately.

## v1.0.1 (2026-11-19)

- Improved: Harmless animals such as rabbits, doves, birds and farm animals are no longer multiplied.

## v1.0.0 (2026-11-19)

- First release: multiplies the creatures the game spawns for you, from 1x up to 100x, in single player.
