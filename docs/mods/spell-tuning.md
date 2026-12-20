# Spell tuning

![Spell tuning settings](../images/spell-tuning.jpg)

Changes what spells do, depending on **who casts them**: the hero you play, a companion, an enemy, a neutral creature or a trap. Typical use: shorten the root (Pflanzenkäfig) and the stun (Fleisch zu Stein) enemies put on you, without touching what your own spells do to them.

## What you need

Sacred Gear 0.26.0 or newer and the mod in your `mods` folder (see [Install](../Install.md)). Single player only.

## How to use it

Open the Mods screen (**F11**), pick *Spell tuning*. Each caster has its own section with three percentages (100 = the game as it is):

| Setting | What it does |
|---|---|
| Duration of root, stun, fear | How long the effect lasts on its victim: Pflanzenkäfig (root), Fleisch zu Stein (stun), Irritation, Bekehrung, Bannkreis der Angst, Höllenfurcht. 50 = half as long, 0 = no effect. |
| Strength of attack, defence, speed changes | The attack, defence and speed numbers of every spell. For Höllenfurcht: how much it takes away. |
| Damage | The damage numbers of every spell. |

One more setting protects your heroes (the one you play and your companions):

| Setting | What it does |
|---|---|
| Pause after a root or stun on your heroes (s) | After an enemy's crowd control took hold of a hero, further ones do nothing to that hero until this many seconds after it ended. 0 (default) = off. The enemy still casts and you still hear the spell, but during the pause a root grows no plants and holds nobody. |

Example: enemies keep rooting you → *Spells cast by enemies* → Duration 50 % (the root holds 1.5 s instead of 3) and *Pause* 10 s.

## How long a root holds

This is not the same for heroes and monsters:

- **A monster's root** holds a hero for **3 seconds**, whatever the spell's record says. A root cast again while it holds starts those seconds anew, which is why a group of casters can keep you in place.
- **A hero's root** holds a foe for the spell's duration: 14 + spell level seconds, at most 30. Because the game grows one plant per 5 seconds, a hero's root is never shortened below 5 seconds (a shorter one would do nothing); 0 % removes it.

## How it works and its limits

The game keeps one record per spell for every caster. The mod looks about 20 times a second at the creatures around the hero (3500 units), sees which spell each has in flight, and writes that spell's numbers for the caster's role just before the effect reads them. The time a monster's crowd control holds a hero is changed on the effect itself, as the game puts it on the hero.

Checked in the game: a hero's and a companion's root on a foe at 100 % and 50 % (self test, 19 s and 10 s at spell level 5); a monster's root (dryad druid, goblin shaman) on the hero at 100 %, 50 % and 30 % (3 s, 1.5 s, 0.9 s), at 0 %, and with a pause (goblin shamans: with 30 s, four roots in 130 s, each at least 33 s after the one before, and nothing in between). **Not checked**: the other crowd control spells, casts by traps and neutral creatures, a hero on a horse (see below), and strength and damage in a fight.

- **On a horse** the game puts the root on the horse, not on the hero. The mod counts a horse that is not an enemy's and stands within 300 units of one of your heroes as that hero: duration and pause work the same. This is written from the game's code and tried with a horse next to a hero, but no mounted hero was available to test it with.
- A root cast again by another caster while one holds gets cut by the percentage as well, but the cast is never *stopped*: with many casters around you can still see plenty of casts (the pause only takes their effect away).

- Two casters of **different roles** casting the same spell within a fraction of a second get the numbers of the one seen last.
- A caster counts as an *enemy* if it is hostile to the hero you play, as a *trap* if its type name says so (trap, falle, spike, turret), otherwise *neutral*.
- A hero's strength and damage are exact for the spell's level. A monster's spell level cannot be read, so the base and the per-level part are scaled on their own; the per-level part is a whole number and stays at least 1, so small percentages take away less than they say for high-level monsters.
- The monsters that freeze your combat art regeneration do not do it with a spell: no spell of the game's tables does that, so this mod does not change them.

## Development

- **Files:** `src/spell-tuning/mod.lua` (manifest, settings), `core.lua` (roles, the percentages applied to a record and to a held hero, without the game) and `main.lua` (the polling, the record writes, the effects on heroes, restoring the records on unload).
- **Depends on:** `Creature:casting()` (the art or spell in flight, the creature word at +0x120; it stays set after the cast), `gear.data.abilities` (T2 spell records are writable), the `effect.start` event and `Creature:remove_effect`.
- **Test it:** `luajit tests/spell_tuning_test.lua` runs the logic outside the game. `src/spell-tuning_selftest` is the in-game test (`Sacred.exe -gear-auto -gear-load=10 -gear-mods=spell-tuning,spell-tuning_selftest`, in a copy of the game folder): the hero and a companion cast the root at 100 % and 50 %, and the time the game gives the effect must follow. Monsters cast at random, so their side is not in the test.
