# GomahQuest

Does **Glorio's quest against King Gomah** in the Third Demon Realm, starting at Glorio's Corner in
the Rust Market. Type `gom help`.

Every walk checks the room name (the line above "Status:") as it goes. With the **MSDP** package
each character keeps its own progress.

| Command | What it does |
|---|---|
| `gom start` | Finds Glorio (`pursue glorio`), hears what he wants next and does it, then on to the next job |
| `gom <job>` | One job and on from there: `thieves`, `neva`, `ball`, `kuu`, `sift`, `conduits`, `duu`, `arinsu`, `key` (or `bow`, `teeth`, `shaft`), `forge`, `degesu`, `king` |
| `gom status` | Seal fragments, conduits, Duu, Arinsu, key pieces |
| `gom attack <cmd>` | The command that starts each fight, sent as `<cmd> <keyword>` (default `kill`, saved) |
| `gom chocolate on\|off` | Buy a slab of chocolate (50,000 tokens) and `say chocolate` to Majin Duu before the fight (default on, saved) |
| `gom suppress on\|off` | `suppress 1` while walking Kadan Castle, so Juggernaut (Hollow Emberway) leaves you be; powers back up (`suppress`) before every fight and at Glorio (default on, saved) |
| `gom reset` | Forget this character's fragments, conduits and the rest |
| `gom stop` | Stop |
| `gom update` | Update GomahQuest to the latest release |

## How it works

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

### Unconfirmed

These come from hints, not from a run yet; tell Vorrac what the game says:

- **The blacksmith** (Royal Forge, east wing) only works for guards: it buys a Gendarmerie collar
  from the scrap peddler (`buy collar`, 25,000,000 zenni) if you have none, kills palace guards at
  the Palace Hatch until one drops a visor, wears both and says `collar toss`. If he doesn't hand
  you the mended key it stops and shows what he said.
- **Degesu** past the crimson wall north of the Throne Room Approach, then **King Gomah** on his
  throne. The collar is worn for the King (it keeps his Magic Collar off).

## The map

The rooms and exits come from Vorricer's walks (10-12 December 2026): the Rust Market, the back
streets, the slums and the badlands by name, the Hatch Road walked straight through, and the
palace (where most rooms are called Palace Hall, East Wing Corridor or Statue Walk) by place, from
the Gate to Gomah's Hideout and the Throne Wing Landing. Lost somewhere it doesn't know, it pursues
Glorio to get its bearings.
