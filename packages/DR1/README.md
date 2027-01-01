# DR1

The quests of the First Demon Realm: Registrar Nera's investigation in **Cinderfall**, Odo's portal pin,
**Tamagami Number One**, and the side jobs. Type `dr1 help`.

| Command | What it does |
|---|---|
| `dr1 start` | Nera's investigation from wherever you are in it, then the portal pin |
| `dr1 witness publish` / `shelter` | Your answer to Nera, **permanent**: `dr1 start` stops to ask |
| `dr1 anise help` / `oppose` | Your answer at the laboratory, **permanent**: `dr1 start` stops to ask |
| `dr1 pin` | Only Odo's pin: Sir Warp then knows the First Demon Realm |
| `dr1 tamagami` | The guardian's trial, then Tamagami Number One, for the One-Star Dragon Ball |
| `dr1 side [job]` | The fourteen side jobs (150 tokens each, no fights), or one of them |
| `dr1 city [job]` | The city's next paid job (650 tokens, one every twenty minutes) |
| `dr1 boss <name>` | One boss again: `varr`, `rusk`, `ulm`, `engine`, `draz`, `tamagami`, `custodian`, `anise` |
| `dr1 answer on\|off` | Answer the bosses' announced blows (default `on`, saved) |
| `dr1 stop` | Stop |
| `dr1 status` | Jobs done, choices and settings |
| `dr1 attack <cmd>` | Sent when a challenge is taken up (default `kill`: the challenge itself starts the fight, so nothing is sent) |
| `dr1 travel <cmds>` | Your own way from anywhere to this realm's map, `;` between commands (default `warp`, saved) |
| `dr1 reset` | Forget this character's progress and choices |
| `dr1 update` | Update to the latest release |

**Getting there.** By itself, from anywhere, with Duu's Golden Wrapper. Once Odo's pin is registered
(`dr1 start` or `dr1 pin`) Sir Warp's wormhole two rooms north of his tail opens right at Cinderfall.
Before that it goes through the Second Demon Realm and the First Demon Realm Tunnel, which needs the seed
bell first (`dr2 bell`, in the [DR2](../DR2) package). It suppresses your powerlevel in the tunnel, where
fiends attack otherwise, and powers back up at the far end.

**The bosses** (all solo so far): Varr 16 trillion, Rusk 18, Ulm 20, the Crown Engine 26, Draz 30,
Tamagami 36, the Custodian or Anise 45. Each pays 10,000 tokens and about 845 million zenni. They announce
a charged blow and give you two rounds to answer it; the package sends the answer, also in a challenge you
start yourself. `dr1 answer off` leaves that to you.

## The investigation

`look docket` says which part is next; the fieldbooks say which checks are left.

1. **Names in the Ash:** the docket, the axle and Dema, then the first choice.
2. **Water Before Iron** (Cinder Aqueducts), Warden Varr.
3. **The Names on the Wagon** (Deadwood Convoy Road), Marshal Rusk.
4. **A Boat Worth Trusting** (Ashglass Coast), Salvage Warden Ulm.
5. **Bring Them Out Alive** (Abandoned Crown Works), the Crown Engine.
6. **Crown Forgemaster Draz.**
7. **Anise:** the second choice, then the Unbound Custodian or Anise herself.
8. **Odo's pin:** a marker at three area entrances.

If a boss is away it waits, looking every minute. If it stops, it says why; `dr1 start` carries on.

## Side and city jobs

The side jobs follow the game's own `route <job>`. A job you did by hand is noticed and skipped. The city
allows one paid job every twenty minutes from the moment you take it, so `dr1 city` does one and says when
the next opens.

## On the phone client

It names every profile the same, so all your characters share one list of finished jobs: `dr1 reset` clears
it for the next one. The two permanent choices are never carried over; it asks each character again.

## Not confirmed

It is built from one whole run (26 December 2026), played by hand. In the game the package itself has done
three city jobs so far (`lastverse`, `watercheck` and `seatcheck`), not a delivery yet. Not seen yet: Anise's own fight (her answer is read from her room), what
the game says about a job or a pin done before, a boss that is away, and what Sir Warp says before the pin.

**Walking.** The moves of a walk go out together and the game works through them in order. If a fight or a shut way breaks one off, it waits, steps back over any later moves that still went through, and goes on from there.
