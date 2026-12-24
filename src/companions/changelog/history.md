## v0.9.1 (2026-12-24)

- Fixed: with "Always on", a buff is cast again right after it runs out; before, the first new cast was often lost and only its cooldown started.

## v0.9.0 (2026-12-24)

- New: "Always on" for a companion's buffs and self arts (Tactics): they cast it again as soon as its effect has run out, also outside fights. Blazing Disc and other arts that leave no buff are cast again as soon as their cooldown is over.

## v0.8.6 (2026-12-24)

- Fixed: companions waited too long between casts since 0.8.5; the own cooldown timer is dropped for arts whose cooldown the game keeps itself.

## v0.8.5 (2026-12-20)

- Fixed: companions pick their abilities in turn: each art waits for its own cooldown (traps, Unicorn, Multihit, special arrows and bat summons now get cast).
- Fixed: after loading a quicksave the main hero could be taken for dead for a moment and control passed to a companion, which could make the main hero vanish and reset all names; the leader must stay down for 2 s first.
- Fixed: names are no longer reset to the defaults while the main hero is not loaded yet; a name the game kept is adopted.

## v0.8.4 (2026-12-17)

- Fixed: companions no longer stand still for seconds while enemies are near, waiting for a buff the game never casts (most noticeable with No global cooldown).

## v0.8.3 (2026-12-13)

- Improved: the portraits make room for Buff watch, so each hero's buffs fit beside the portrait.
- Fixed: portraits placed side by side no longer start off the screen.

## v0.8.2 (2026-12-12)

- Improved: the party thinks ten times a second instead of every frame, and the portraits are drawn directly: much less frame time.
- New: resting the mouse on a portrait shows the hero's name, class and level.

## v0.8.1 (2026-12-11)

- Improved: the portraits and the party window cost less frame time; they refresh 10 times a second and at once after a click, instead of in every frame.

## v0.8.0 (2026-12-09)

- New: *Looks like* on the Tactics page: a hero takes the body of any creature of the game (an Ice Elf, an Orc, an Ogre, a Troll ...), picked in a search list of the creature types. Their class, stats, abilities, attacks and hit box stay. The look is kept with the savegame and the hero files.
- New: *Skin* picks any texture of the game for that body in a search list, the textures that fit the model first. Ogres and the Fire Troll get their own texture automatically (*Auto* goes back to it).
- New: *Size* draws a hero smaller or larger, 50 to 300 % (looks only: reach, stats and hit box stay).
- The looks need Sacred Gear 0.30.0; with an older version the buttons say so.

## v0.7.2 (2026-12-04)

- Fixed: heroes could end up losing health for good, like a Vampiress in daylight. Sharing War Cry (or a buff) could copy the Vampiress's daylight damage to the others.
- Fixed: savegames already affected are repaired once loaded. The repair needs Sacred Gear 0.25.0.
- Fixed: shared buffs now reach the party as the game's own effects. Several can be held at once, a recast or the next buff no longer removes them, and heroes who walk up or get up again receive them too.
- Fixed: a companion now waits for a buff cast to finish before taking the next action.
- New: Lichtschild is shared with the heroes nearby (setting under Buffs).
- New: settings to also share Flammenhaut, Wirbelwind, Schildwall, Zwergenpanzer, Zwergenstahl and Höllenkraft with the party, off by default.

## v0.7.1 (2026-12-03)

- Improved: Ghost Meadow (Aue des Geistes) cast by a companion now also reaches the heroes near them, at the strength set by its new setting (50% by default, 0 switches it off).

## v0.7.0 (2026-12-03)

- New: companions step out of dragon fire and stay out while it burns. The same applies to meteors, poison clouds and walls of fire, which are not yet tested in game. Needs Sacred Gear 0.24.0; with an older one they do not dodge.
- New: a melee companion who can only reach the enemy through such an area goes in after a few seconds, if healthy enough.
- New: companions with a ranged weapon or the combat arts style step back from enemies that come too close (4 tiles by default).
- New: settings "Dodge damaging areas" and "Ranged companions keep away".

## v0.6.2 (2026-12-03)

- Fixed: a companion Daemon with Soaring Daemon now stays airborne for the flight; she no longer casts another Daemon form while flying, and orders the takeoff again if a shot cancelled it.
- Fixed: companion Daemons use Descent only in flight (after at least 15 s in the air), and Poison Ring, Wall of Flames and Charged Bolts only in their matching form, each respecting its cooldown.

## v0.6.1 (2026-12-02)

- Fixed: companion Dwarfs now use Entrench (Eingraben) when an enemy is close, within 3 tiles.
- Fixed: a fallen companion's get-up wait no longer starts over when the whole party is down; the game's 25 seconds until it removes the fallen run on, and the companion is helped up as soon as someone stands again.

## v0.6.0 (2026-11-28)

- Fixed: the Dwarf's War Cry (Kriegsschrei) now reaches the companions of this mod. The game gives it only to the caster, the hero you play and its own followers (quest and story companions); now the heroes of the party near the caster get the same effect, for as long as it has left. Setting "War Cry reaches the whole party" under Buffs (default on). Needs Sacred Gear 0.19.0.
- Fixed: summons of a companion (the Vampiress's Wolf Call wolves, for example) no longer push the portraits of this mod down. The game counts them as followers and keeps an empty portrait slot for each; the portraits (and the mercenary behaviour) now only count followers that have a portrait of their own.
- Fixed: fallen companions still get up while the hero you play is down (the game removes a fallen companion, with their gear, 25 seconds after the fall), and one companion's failed revive no longer stops the others.
- Added: when a companion suddenly loses worn items or their weapon, the log now records which items vanished and what happened just before (falls, get-ups, control changes, weapon switches), to track the gear loss down.

## v0.5.5 (2026-11-25)

- Fixed: a companion set to "Wait here" now stays where they are: they are no longer called to you when you change level (a cave, stairs, a portal), helped up beside you after a fall (they get up where they fell), or sent running to your side when badly hurt (they back away from the enemy instead), and a battle mage on "combat arts only" no longer walks back to you between casts. "Move to me" still calls them.

## v0.5.4 (2026-11-25)

- New: the mod manager offers to install the Sacred theme along with this mod (optional).

## v0.5.3 (2026-11-25)

- Fixed: shared speed buffs (Katarakt der Wendigkeit) now really make the other heroes faster: attack, cast and move speed.
- New: Wieselflink, the Wood Elf's speed buff, is shared with the heroes nearby too (setting under Buffs, default 50%).
- Fixed: a companion you play no longer fights and runs away on their own when hit (needs Gear 0.10.1).

## v0.5.2 (2026-11-25)

- Fixed: party window drop-down lists work even where they reach past the window.
- Improved: drop-down lists open above their button when they would run off the screen.
- Improved: drop-down lists are as wide as their longest entry.
- Improved: party window is wider, so each hero row fits its buttons.

## v0.5.1 (2026-11-24)

- Improved: party window buttons have icons, and text buttons use the game's glow style.
- Fixed: a hero's behaviour list opens above everything in the party window.
- New: a close button in the party window's title bar.

## v0.5.0 (2026-11-24)

- New: skill priority arrows in Tactics; the ability at the top of the list is used first.
- New: companions can run away when their health drops below a share you choose.
- New: "Wait here" is a default behaviour choice for all companions.
- New: No combat arts, Combat arts on, All to me and To me buttons for the party.
- New: Keep all and Bring all; each hero keeps their tactics between sessions.
- New: ranged companions move to a better spot when their shots keep missing.

## v0.4.0 (2026-11-24)

- New: formations (line or square) facing your nearest enemy, and a spread between companions (setting).
- New: settings to focus the most wounded enemy near you, and to give each companion its own enemy.
- New: protector fighting style: guards you and attacks whatever comes nearest to you.
- New: "Wait here" behaviour: a companion holds its spot and fights what comes close.
- Improved: companions fight back when hit, and rejoin you after caves or when stuck.
- New: portrait size setting, and portraits per row when placed by hand.

## v0.3.5 (2026-11-24)

- Fixed: the portrait column lines up with the game's own portraits and stays on screen.

## v0.3.4 (2026-11-23)

- Improved: choices such as behaviour and class open as lists to pick from, not cycling on each click.

## v0.3.3 (2026-11-23)

- Fixed: portrait rings and experience bars are no longer too large on big screens.

## v0.3.2 (2026-11-23)

- Fixed: the party window and portraits are sized correctly on every screen.

## v0.3.1 (2026-11-21)

- No changes to this mod in this release.

## v0.3.0 (2026-11-21)

- Improved: the party window and companion portraits now use the game's own look.
- Improved: buttons keep their controller prompt on one line, and unavailable ones look greyed out.

## v0.2.0 (2026-11-20)

- New: separate purses (setting): each companion keeps their own gold, moved with Give and Take.
- Improved: Bring shows each kept hero's class, name and level, and warns of likely duplicates.

## v0.1.1 (2026-11-19)

- New: fallen companions get up beside you after a fight (optional hardcore mode: they stay gone).
- New: companions drink potions when low, heal the hero you play first, and share buffs.
- New: keep a hero for other savegames, then bring them into your party.
- New: tactics per companion: fighting style, combat arts switched on or off, ranged weapons.
- Improved: companion portraits look like the game's own, with health ring and experience beads.
- Improved: the party keys are now Page Down, Page Up and Home, as F8 is the quick load.

## v0.1.0 (2026-11-18)

- First release: recruit companions of any class and play any of them in single player.
