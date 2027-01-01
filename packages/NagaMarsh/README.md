# NagaMarsh

Does the **Naga Marsh** on Namek: Elder Moru's five seals, the five seal bosses, the Dragon
Ascension Relic, Drakkorym on the altar, and then **Ultimate Omega Porunga** (the raid boss with the
seals, not the plain Omega Porunga). Type `naga help`.

Needs **MSDP**, since every walk goes by room number. The CKMud clients have it built in; in Mudlet, use the MSDP package (or just MSDP turned on: it reads `msdp.ROOM_VNUM` itself).

| Command | What it does |
|---|---|
| `naga start` | Everything from where you are: travel, the seals, the bosses, the relic, the altar, Porunga |
| `naga farm` | The same, but stops once Elder Moru gives you the Dragon Ascension Relic: no altar, no Porunga. A relic you already carry doesn't send it to the altar |
| `naga go` | Only travel into the Naga Marsh |
| `naga relic` | Take the five seals to Elder Moru for the relic, then the altar and Porunga |
| `naga altar` | Drakkorym on the altar, then raise and fight Ultimate Omega Porunga |
| `naga porunga` | Hunt (`pursue porunga`) and fight Ultimate Omega Porunga |
| `naga status` | Which guardians' seals are done, which seals you carry, Porunga kills |
| `naga attack <cmd>` | The command that starts each fight, sent as `<cmd> <keyword>` (default `kill`, saved) |
| `naga area <cmd\|off>` | An area attack for the marshlings when two or more share a room (saved) |
| `naga reset` | Forget this character's guardian seals |
| `naga stop` | Stop |
| `naga update` | Update NagaMarsh to the latest release |

## How it works

1. **Getting there:** `recall`, `press button`, `s`, `w`, `w`, `enter vortex` (the Zeno Button to
   Namek), `survey` for the Naga Marsh's number, `survey <n> fly`, and `enter` when the game says
   "You can 'enter' the area here." Already on Namek or in the marsh, it skips what it doesn't need.
2. **Elder Moru** (Secluded Haven): the first time it answers `say I will`.
3. **The guardians**, in order, each followed by its boss:

   | Guardian | Task | Boss (seal) |
   |---|---|---|
   | Caretaker Pell | kill 100 Corrupted Naga Marshlings in the Poisoned Reeds (round and round, waiting for the reset when they run out) | Zaal'Thek (Seal of Living Root) |
   | Watcher Kalo | escort him through the maze to the Heart of the Mire, clearing his attackers in every room and waiting for "Watcher Kalo has arrived." each step | Mirelord Ssessh (Seal of Silent Vigil) |
   | Archivist Torin | find the Ritual Tablet in the Hall of Sacred Scripts and bring it back | High Ritualist Kraxxis, behind the Naga Script Keeper (Seal of Sacred Spirit) |
   | Seer Naava | `sit` when she says "Sit with me." and send nothing until she lets go, then `stand` | Vesh'kara the Coil Prophet (Seal of Foretold Paths) |
   | Hunter Rek | kill the Naga Coilstriker and bring back the Fallen Namekian Crest | Broodmother Xal'enthra, behind the Naga Coilstriker (Seal of Ancestral Oath) |

   A guardian who says "I have put my faith in you" is already done and is skipped; it remembers
   this per character. Each boss: through the antechamber (the seal opens the way), kill it,
   `get seal`, `up` back to the guardian. A boss that is already dead is skipped,
   but its seal is picked up if it still lies there, and at the end it tells
   you which seals are still missing.
4. **The relic:** with the five seals loose in your inventory, `say yes` to Elder Moru for the
   Dragon Ascension Relic. Stay with him until he hands it over (about half a minute):
   leaving earlier can cost you the seals. After a Porunga kill he talks about Elder Guru first, but
   still makes the relic.
5. **The altar:** to the Altar of Dragon Ascension (the relic lowers the barrier), fight Ascended
   Guardian Drakkorym until he is dead (as the Ascended or the Corrupted one), then `put relic porunga`.
6. **Ultimate Omega Porunga** rises and roams the Namek map: `pursue porunga` until it finds him,
   fight him (`<attack> porunga`), `get all`. Three times he "spreads his wings and flies above the
   clouds" and sends Nagas into a village (Moori's, Kiromba's in Senpao Village, Elder Guru's
   compound). It doesn't defend the villages: it waits for him to come back and pursues him again.

It stops if you die, if a walk can't go on, or if something doesn't answer.

## Not seen in the logs yet

Everything above comes from Vorricer's own runs. These are guesses, so tell me what the game says:

- Seer Naava's failure line (it waits for "You lack the will to carry the future.", stands and
  tries again a minute later).
- What happens if Watcher Kalo is still with you and you `recall` after a wrong turn into the
  Devouring Mire (it recalls and tries the escort again after 30 seconds, or 5 minutes if he died).
- The Ritual Tablet's room changes; it searches every hall room once.

While it runs, Gumshoe's repeat waits for it to finish before opening the next case.

**Walking.** The moves of a walk go out together and the game works through them in order. If a fight or a shut way breaks one off, it waits and finds the way again from where it is. Near the Devouring Mire, in the maze and into the last room it goes one room at a time.
