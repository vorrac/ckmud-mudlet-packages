# BossHelpers — boss respawn timer, boss finder, space boss farming and auto vitamin

Command: `boss`

Counts down to CKMud's boss respawn so you can be there first. With the **MSDP** package installed, the server reports the next respawn itself (`BOSS_RESPAWN_AT`), so the countdown is exact from the start and the package sends nothing. Without MSDP the time comes from `uptime`:

```
 Boss Respawn:    16 min 35 sec remaining
```

## How it works

- **Whenever `uptime` is shown**, by you or by the package, it reads the Boss Respawn line and starts a countdown to that exact moment. Server time zones don't matter.
- **After a respawn or a copyover it assumes the next respawn is 20 minutes away** and starts counting down straight away, warnings included, then checks `uptime` and switches to the exact time. Until then the time shows with a `~` (e.g. `~19m 30s`).
- **It warns you** 5 minutes and 1 minute before (`boss warn` changes this), says when the bosses have respawned, and flashes Mudlet's taskbar icon.
- **It keeps itself in sync.** It quietly asks `uptime` 10 seconds after you log in, 1 minute after each respawn, and 5 seconds after a **copyover** (`Copyover recovery complete.`), which restarts the server and its uptime, to learn when the next one is. Whenever it doesn't know the respawn time (just installed, or a check went unanswered) it also asks 5 seconds after loading and then every 5 minutes until it knows, but not while you're disconnected. With MSDP these checks read the server's respawn time instead of sending `uptime`. Those automatic checks are hidden from your screen; an `uptime` you type yourself is always shown.

## Commands

| Command | Effect |
|---|---|
| `boss` | Time left until the respawn |
| `boss check` | Ask `uptime` now (shown on screen) |
| `boss window on\|off` | A small movable window with a live countdown |
| `boss warn <times>` | When to warn before the respawn: minutes (`boss warn 10,5,1`), decimals (`boss warn 1,0.5`) or seconds (`boss warn 2,30s`). Default 5,1 |
| `boss flash on\|off` | Flash Mudlet's taskbar icon at the respawn |
| `boss find` | Walk to the nearest boss (👹) on the world map, for bosses `pursue` can't reach. See below |
| `boss find stop` | Stop walking |
| `boss vitamin on\|off` | Swallow a senzu, or a vitamin while that is on cooldown, in a fight when your powerlevel drops low. See below |
| `boss vitamin at <percent>` | How low (default 40%) |
| `boss vitamin use <keyword, ...>` | What to swallow when no senzu is ready, best first (default `vitamin`) |
| `boss spawn <name or #> [runs]` | Summon a space boss and kill it and everything it brings; with a number of runs, that many times (`boss spawn golden cell 5`, `boss spawn 10 5`). See below |
| `boss farm <name> [runs]` | Again and again: that many runs, or until your tokens run out or you `boss stop` |
| `boss spawn list` | Show the space boss list (`request boss`) |
| `boss attack <cmd>` | How each fight starts: `<cmd> <boss>` (default `kill`) |
| `boss space <commands>` | How to get to space before each summon, `;`-separated (default `crecall;leave`) |
| `boss loot <keyword, ...>` | What to pick up after every kill: `get all` by default, `boss loot gemstone` for just that, `boss loot off` for nothing |
| `boss stop` | Stop spawning, farming or `boss find` |
| `boss help` | List the commands |

`boss window`, `boss warn`, `boss flash`, `boss attack`, `boss loot` and the `boss vitamin` settings are saved (in `BossHelpers.lua` in your profile folder) and come back when Mudlet restarts; the window reopens where you left it.

## Space bosses

`boss spawn golden cell` (or `boss spawn gamma`, `boss spawn 10`) sends `request boss` and finds the boss in the list **by name**: the numbers move whenever a boss is added. It checks the row first. **Already Spawned**: it looks again every minute (15 times) rather than chase it, since it may be someone else's raid. **R1 Required**, or not enough tokens: it says so and stops. Summoned bosses appear in space, so before each summon it sends `look`: in space ("Gravity: Vacuum", Galactic Federation HeadQuarters too) it carries on, anywhere else it sends `boss space` (`crecall;leave`) and waits for "You can 'land' here.". Then `request boss <n>`, and on *You successfully summon Golden Cell in Space* it pursues the boss and fights it with `boss attack` (`kill golden`).

After every kill it picks up the loot right there (`get all`, see `boss loot`), looks around and fights the next boss in the room (whoever is fighting you first). When the room is clear it pursues any follower that announced itself, and after 8 quiet seconds the chain is done and, if farming, the next summon goes out. Anything still fighting you (the `[Target: ...]` in your prompt) counts as in the room, even when the `look` comes back late in a crowded fight.

While a run is going, Gumshoe's repeat (`gum set repeat on`) waits: when its next case is due it holds until the run ends, then goes to Jaco (Gumshoe 1.19.6 or later keeps repeat on however long that takes).

When the run ends (done, `boss stop`, or something went wrong) it lists everything it picked up over all the runs, under the boss that dropped it, one line per item with how many: the Legendary and Celestial versions of an item are their own lines. In Mudlet each item keeps the game's colours; on the CKMud clients the names are plain (the clients can't read a line's colours). If BossHelpers is updated or uninstalled in the middle of a run, the run stops there (it can't carry on in the new copy): it says how far it got and lists the loot so far first.

**Bosses pursue can't sense** (Dream Devourer: `where` shows *Lavos the Dream Devourer - The dark expanse of space*, but `p lavos` says *You sense no ki.*): it walks the space map to the 👹 the way `boss find` does, sweeping the map when none is in sight, and fights it once it's there. Dream Devourer goes straight to the map; any other boss falls back to it when every pursue keyword fails. Be in space when you start (the map that gets swept is the one you're on). What follows each boss, from the logs:

| Boss | What comes after it |
|---|---|
| Tapion | Hirudegarn ("[Quest: Hirudegarn] RaaaarRrGGggGg!", pursued), or Fused Zamasu right there, now and then Goku Black |
| Bio-Marquis | Bio-Oozaru Marquis Glacius, now and then the whole Ginyu Force dropping into the room |
| The Gamma Brothers | Gamma-2 and Gamma-1, now and then Cell Max's Exposed Cranium, Cell Max, its Juniors and Orange Piccolo |
| Dabura | Demon King Dabura, now and then Innocent Buu and Ultimate Buu, or Majin Vegeta (pursued) |
| Vegito | Vegito, SSJ, SSJ2, SSJ3, SSJG and SSJB Vegito in turn |
| Dark Prince Magus | Magus the Dark Prince, then Shadow Lord Draza and (Super) Shadow Lord Draza, pursued (`draza`, `2.draza`) |
| Beerus | Beerus, now and then Awakened Beerus with Whis, Hit, Frost and Cabba |
| Golden Cell | now and then Hell Fighter 17 and Android 17, who merge into Super 17 (Dr. Gero and Dr. Myuu too) |

`[RAID: …]` and `[Quest: …]` lines are channels that show every player's raids, so only followers known for the boss you summoned are chased from them; bosses standing in your room are always fought. **Rivals** ("The sky splits open as Xyran the Saiba crashes down upon you, ...", "... flies out of nowhere and attacks you!", or a nemesis: "The air falls deathly still. ...") come first: it drops what it was doing and hits the rival every 15 seconds (`sense` if it moves off) until it's dead, then looks around and pursues again whatever it was after. A rival still standing after 10 minutes is left alone. In a long fight it looks every 45 seconds: if the boss isn't there any more (Hell Fighter 17 merges into Super 17 and never dies), it fights whoever is. If something attacks you on the way (*You can not concentrate while fighting.*), it fights that first and then pursues again.

The other bosses in the list are pursued by a keyword guessed from their name (`boss spawn` says *Can't find* if it's wrong): Golden Cell, Tapion, Bio-Marquis, Dabura, Gamma, Magus, Raifujin, SSJ Gogeta, UI Temporalis and Beerus are the ones seen in the logs.

## Finding a boss on the map

`boss find` sends `look`, finds you (🧍) and the nearest 👹 on the room map, and walks there one room at a time, reading the map again after every move (bosses wander). When the boss is 10 or more rooms away along the way it's going, it uses `dash <direction>` (10 rooms at once) and looks again once the dash is over (*You fly quickly through the area!*). When the 👹 disappears under your 🧍 you're there: *You're on the boss*.

**No 👹 in sight: it searches the map.** It dashes north until the dash can't go on (*Alas, you cannot go that way...* / *Your dash is halted by an obstacle.* / *You can't dash in that direction.*), then west the same way, into the north-west corner. From there it sweeps: east to the other side, one dash (10 rooms) south, back west, south again, and so on. The map shows 5 rows above and below you, so 10-room strips leave no gaps. As soon as a 👹 shows up on any map (also the ones drawn during a dash) it lets the dash finish, looks, and walks to it. If the south dash hits the bottom edge, the whole map has been swept and it says so.

It also stops after 40 moves towards a boss or 150 search dashes, when a step is blocked, or when a move brings nothing back for 15 seconds. `boss find stop` stops it any time. The dash command can be changed with `lua BossHelpers.dashCmd = "dash %s"`.

## Auto vitamin

`boss vitamin on` watches your powerlevel during a fight. When it drops below the threshold (`boss vitamin at 40`), it sends `swallow senzu` first. If the senzu is on cooldown or you have none, it sends `swallow <keyword>` for a vitamin instead and waits for *You feel healthier after eating ...* before swallowing another, so it never spams. The game still reports your old powerlevel for a moment after one, so it waits 3 more seconds; if you're still low then, it swallows the next.

It knows the senzu's cooldown from the game's own lines (*You can not swallow a senzu bean again for 3 minutes.*, *You can now swallow senzu beans again.*), beans you swallow by hand included, so it doesn't waste a command while it's cooling down. Korin's Sacred Sprout works too.

Other packages never swallow alongside it: GomahQuest only lowers the threshold for King Gomah, and asks it to hold off for 15 seconds once he's dead (`BossHelpers.vitPause(seconds)`).

`boss vitamin use rum, lotus, vitamin` sets the order: the first keyword you still have is used. On *You don't seem to have a rum.* it moves straight to the next one and skips rum until the fight ends (you may have restocked by the next one). With none left it warns once. A keyword that matches something you can't swallow is skipped too.

With the **MSDP** package the powerlevel comes from the server and it only swallows while you have an opponent. Without MSDP it reads the prompt's `[Pl: 1,234 56% |` and swallows whenever you're below the threshold.

Doesn't need any other package.
