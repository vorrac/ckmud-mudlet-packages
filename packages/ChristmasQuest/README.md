# ChristmasQuest

Runs the **Christmas event**, from Roshi Clause's daily present to beating **Grinch Piccolo**. Type `xmas help`.

| Command | What it does |
|---|---|
| `xmas start` | The whole event, in order (below). Already at the North Pole: asks Bulma how far it is and goes on from there. `xmas from` without a stage does the same |
| `xmas from <stage>` | Start at a stage: `gift`, `ticket`, `moon`, `lookout`, `presents`, `bulma`, `snowmen`, `santa`, `deer`, `corner`, `robot`, `grinch`. From `moon` to `corner`, away from the North Pole, it takes the Polar Express first |
| `xmas set attack <cmd>` | Attack used on everything that fights back (default `kill`) |
| `xmas set moon <cmd>` | Any ki attack at the Winter Moon (default `finalk moon`) |
| `xmas set bag <container>` | Where you keep the Polar Express ticket (default: carried) |
| `xmas set gift on\|off` | Roshi Clause's daily present first (default on) |
| `xmas set santa on\|off` | Santa's house, the three elves and Robot Santa (default on) |
| `xmas set deer on\|off` | The nine mechanoid reindeer (default on) |
| `xmas set join on\|off` | Board a Polar Express someone else called (default off) |
| `xmas set loot on\|off` | `get all` after each boss (default on) |
| `xmas set deaths <n>` | Killed by Grinch Piccolo: heal and go back this many times (default 3, `0` stops) |
| `xmas set vitamin <keyword, ...>` | What to swallow for that after a senzu, best first (default `vitamin`). A container works too: `cig medicine, vitamin` sends `swallow cig medicine` |
| `xmas stop` | Stop |
| `xmas update` | Update ChristmasQuest to the latest release |

Settings are saved in `christmasquest.lua` in your profile folder. While a run is going, Gumshoe's
repeat waits for it (instant transmission doesn't work in Santa's Village anyway).

## How it works

1. **Gift** (optional): Roshi Clause gives one present a day, so it only goes to him when 24 hours
   have passed since the last one (it remembers, also when you collect it by hand, and if he says it's too soon it remembers when the
   next is due). To Earth, `pursue roshi clause`, `say yes`, `unwrap`: the present has a Ticket to
   the Polar Express.
2. **Ticket:** looks in your `inventory` for a Ticket to the Polar Express, every page of it if your `pager` is on (then your bag, if set).
   It waits up to a minute for the list and 45 seconds for the bag, as queued attacks hold the answers back.
   None: it stops and says why (present already collected and when the next one is, or the gift
   off). Then to Iceria, `pursue conductor`, `give polar conductor`, `board`. The train runs for
   60 minutes. Someone else's train is left alone: if their Conductor call was heard (it goes out
   to everyone) or "The Polar Express is awaiting passengers here." shows at the Conductor and the
   train isn't yours, it stops and keeps the ticket, saying how long theirs has left. Your own
   train still waiting (`xmas from ticket` again) is boarded. `xmas set join on` rides along on
   theirs.
   Steps that are already done are skipped, going by what Bulma, Gohan and the others say ("2 of 3 are back",
   "0 of 4 are down"), so you can do parts by hand or take the train again halfway.
3. **Winter Moon:** your moon attack until it shatters.
4. **Lookout:** `pursue lookout` and kill Piccolo's snowman lookout on the Hot Chocolate Peak. If the trail leads
   anywhere but the Peak (Piccolo's is dead already), it walks up to the Peak to check instead.
5. **Presents:** down to the Hot Chocolate Summit (from anywhere else at the North Pole: `pursue gohan`, then
   the direct way: w, w, u, n, n, n, e, u, e x5, u, e, e, u), then the Workshop Office (from Krillin at the
   Toy Workshop door: north, east, north), then the direct way to Candy Cane Lane. From Krillin that's
   w, w, n, n, n, e, n, e, e, n x5, w, w, w, n, **u**, n, n, w x5: the lane is a floor up. From the lane's
   entrance to the present: s, w x4, n x4, e x3, s, s, w, w, n. If a step doesn't work, it starts again
   from Krillin, then follows the exits, and last tracks the candy on the lane.
6. **Bulma:** `pursue bulma`; she takes the presents. If she says she only has 2 of 3, it goes back
   for the one on Candy Cane Lane and brings it to her. If she took some earlier
   (you walked past her), it goes by how many she says are back.
7. **Snowmen:** the four snowman guards at the Toy Workshop door.
8. **Santa's house** (optional): north, east, east, east from the door to the keypad, `say buns`, the
   Snowglobe Safe in the Back Office has the Key to Santa's House. Then Jingle Twizzlestix, Tinsel
   Jollygood and Elfie the Elf, and Robot Santa in the Big Man's Bedroom until he flies off to Iceria.
9. **Reindeer** (optional): Mechanoid Dasher, Dancer, Prancer, Vixen, Comet, Cupid, Donner, Blitzen
   and Rudolph, each by name.
10. **Corner Piccolo** in the Stall at the top of the Reindeer Run: he flies to Earth with Santa's sack.
11. **Robot Santa on Iceria** (optional): to Iceria, `pursue santa`, and after him again each time he
    flies off. His death closes the North Pole, so he waits until Piccolo is cornered. If he can't be
    found or the fight takes too long, it goes on to Grinch Piccolo.
12. **Grinch Piccolo:** to Earth, `pursue grinch` (the wilds south of Roshi Island) and fight him.
    He stays there after Robot Santa dies. He's a raid boss (20 trillion PL): bring friends.
    If he kills you, it waits 10 seconds (for your own triggers to transform and buff), swallows a senzu
    (unless it's on cooldown) and then vitamins in the Afterlife up to 90% powerlevel, and goes back to him.
    Out of both, it rests there for up to 10 minutes. After 3 comebacks it stops (`xmas set deaths`).
    He heals to full when nobody is left fighting him, so alone each comeback is a new fight.

To get to a planet it uses the Zeno Button (`recall`, `press button`, the walk to the vortex,
`enter vortex`): pursue doesn't pick up a trail from space. You need the Zeno Button.

A rival that jumps you is fought, then the step starts again. A boss that walks off is pursued again.

Unconfirmed: the comeback after a death as a whole (each step is from the logs), what the game says to `give` without a ticket, a moon that's already broken (it
carries on after 3 tries with no hit), whether the reindeer are there before Robot Santa's first
fight, and getting into Santa's house without the key.

**Walking.** The moves of a walk go out together and the game works through them in order. If a fight or a shut way breaks one off, it waits, steps back over any later moves that still went through, and goes on from there.
