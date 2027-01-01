# GomahQuest

Does **Glorio's quest against King Gomah** in the Third Demon Realm, starting at Glorio's Corner in
the Rust Market. Type `gom help`.

Every walk checks the room name (the line above "Status:") as it goes. With the **MSDP** package
each character keeps its own progress.

| Command | What it does |
|---|---|
| `gom start` | Goes to the Third Demon Realm if you're elsewhere (see below), finds Glorio (`pursue glorio`), hears what he wants next and does it, then on to the next job |
| `gom <job>` | One job and on from there: `thieves`, `neva`, `ball`, `kuu`, `sift`, `conduits`, `duu`, `arinsu`, `key` (or `bow`, `teeth`, `shaft`), `forge`, `degesu`, `king` |
| `gom status` | Seal fragments, conduits, Duu, Arinsu, key pieces |
| `gom attack <cmd>` | The command that starts each fight, sent as `<cmd> <keyword>` (default `kill`, saved) |
| `gom powerup <n>` | `powerup` this often in Degesu's room before the King (default 2, 0 for none, saved) |
| `gom heal <%>\|off` | During the King's fight BossHelpers' `boss vitamin` waits until you are below this (default 40, saved); your own setting is back afterwards |
| `gom chocolate on\|off` | Buy a slab of chocolate (50,000 tokens) and `say chocolate` to Majin Duu before the fight (default on, saved) |
| `gom suppress on\|off` | `suppress 1` while walking Kadan Castle, so Juggernaut (Hollow Emberway) leaves you be; powers back up (`suppress`) before every fight and at Glorio (default on, saved) |
| `gom reset` | Forget this character's fragments, conduits and the rest |
| `gom stop` | Stop |
| `gom update` | Update GomahQuest to the latest release |

## How it works

Start from anywhere: outside the realm it sends `touch pride` (Pride of King Kadan, lands in Kadan
Castle), or without it goes by Duu's Golden Wrapper and Sir Warp's south wormhole
(`use wrapper`, `s`, `s`, `w`, `enter`).

Glorio says where you are whenever you arrive (or on `say progress`), so `gom start` always picks
up from the right job:

| Glorio says | Job |
|---|---|
| "N of 5 thieves so far" | Round the back streets east of the market, killing every demon thief, until "5 of 5 thieves beaten." |
| "Five thieves!", "Neva is handling you now" | **Neva**, behind the door south of the Broken Fountain. The door is shut: `knock`. Without his spectacles he won't open, so it walks the slums until "Neva's spectacles lie here", `get spectacles` and knocks again. Then whatever Neva asks for: |
| (Neva) "Tamagami guards the Three-Star Ball" | `suppress 1`, `pursue kadan`, `pursue king` (again when the Hall of Judgment throws it off), north, `enter tunnel`, e n n w n n through the Abandoned Village, power up and kill Tamagami Number Three, `get drago`, suppress again and back the same way, power up, then `say ball` to Neva |
| (Neva) "Kuu is at the Ambush Rocks" | Majin Kuu jumps you at the Ambush Rocks: kill him, back to Neva |
| (Neva) "Kuu's membrane!" | `sift` in the Slum Ruins, the Badlands Crater and the Back Street Rubble, then `say forge` to Neva: the palace seal |
| "A palace seal!" | North up the Hatch Road to the Palace Hatch, `unseal hatch` (once), up, then `smash conduit` in the Hall of Mirrors, the Barracks and the East Tower, killing the captain and two patrols each alarm brings |
| "All three conduits!" | A slab of chocolate from the Rust Market scrap peddler (`gom chocolate off` skips it), `say chocolate` to Majin Duu at the lab door, kill him, then Dr. Arinsu in her lab: `say deal`, kill her (a Lab Majin Test Subject joins in), her keycard |
| "Arinsu's keycard!", "Still no key?" | The three pieces of the gallery key, in the throne wing upstairs: the **Bow** in the portrait where the King shares (`inspect portrait` in each gallery room, `cut portrait` only on that one: the wrong one calls the guards), the **Teeth** in a cake (`search cake` in the King's Snack Pantry until it crunches; a servant may call the guards), the **Shaft** from the prisoner (kill the Honour Warden, then `unchain prisoner`; never hit the prisoner, the piece is lost with him) |

Fights are `<attack> <keyword>` (`de thief`, `de kuu`, `de warden`, ...). "The Magic Collar
tightens around your neck!" is answered with `struggle`.

### The key, Degesu and the King

- **The blacksmith** (Royal Forge, east wing) only works for guards: it kills palace guards at the
  Palace Hatch until one drops a visor, wears it (and tells you what came off your face for it) and
  says `collar toss`. Only if he still refuses does it buy and wear a Gendarmerie collar (25,000,000
  zenni).
- **Degesu**, north of the Throne Room Approach: the key opens the crimson lock once and for all.
  After that `gom degesu` pursues him straight from the open world.
- **King Gomah**, north of Degesu. It answers his Magic Collar with `struggle`. He punishes healing in
  front of him, so it powers up twice first and has `boss vitamin` heal you later than usual.
- After each of them it kills the Gendarmerie Enforcers that are left and sends `get all`; the first
  time it then goes to Glorio for the reward. Both come back about 20 minutes after they fall:
  `gom degesu` fights them again.

## The map

The rooms and exits come from Vorricer's walks (10-26 December 2026): the Rust Market, the back
streets, the slums and the badlands by name, the Hatch Road walked straight through, and the
palace (where most rooms are called Palace Hall, East Wing Corridor or Statue Walk) by place, from
the Gate to Gomah's Hideout and the Throne Wing Landing. Lost somewhere it doesn't know, it pursues
Glorio to get its bearings.

**Walking.** The moves of a walk go out together and the game works through them in order. If a fight or a shut way breaks one off, it waits, steps back over any later moves that still went through, and goes on from there. The Hatch Road goes one room at a time, as its length isn't known.
