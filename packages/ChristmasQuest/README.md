# ChristmasQuest

Runs the **Christmas event**, from Roshi Clause's daily present to beating **Grinch Piccolo**. Type `xmas help`.

| Command | What it does |
|---|---|
| `xmas start` | The whole event, in order (below) |
| `xmas from <stage>` | Start at a stage: `gift`, `ticket`, `moon`, `lookout`, `presents`, `bulma`, `snowmen`, `santa`, `deer`, `corner`, `grinch`, `robot`. From `moon` to `corner`, away from the North Pole, it takes the Polar Express first |
| `xmas set attack <cmd>` | Attack used on everything that fights back (default `kill`) |
| `xmas set moon <cmd>` | Any ki attack at the Winter Moon (default `finalk moon`) |
| `xmas set bag <container>` | Where you keep the Polar Express ticket (default: carried) |
| `xmas set gift on\|off` | Roshi Clause's daily present first (default on) |
| `xmas set santa on\|off` | Santa's house, the three elves and Robot Santa (default on) |
| `xmas set deer on\|off` | The nine mechanoid reindeer (default on) |
| `xmas set join on\|off` | Board a Polar Express someone else called (default off) |
| `xmas set loot on\|off` | `get all` after each boss (default on) |
| `xmas stop` | Stop |
| `xmas update` | Update ChristmasQuest to the latest release |

Settings are saved in `christmasquest.lua` in your profile folder. While a run is going, Gumshoe's
repeat waits for it (instant transmission doesn't work in Santa's Village anyway).

## How it works

1. **Gift** (optional): Roshi Clause gives one present a day, so it only goes to him when 24 hours
   have passed since the last one (it remembers, and if he says it's too soon it remembers when the
   next is due). To Earth, `pursue roshi clause`, `say yes`, `unwrap`: the present has a Ticket to
   the Polar Express.
2. **Ticket:** looks in your `inventory` for a Ticket to the Polar Express (then your bag, if set).
   None: it stops and says why (present already collected and when the next one is, or the gift
   off). Then to Iceria, `pursue conductor`, `give polar conductor`, `board`. The train runs for
   60 minutes. Someone else's train is left alone: if their Conductor call was heard (it goes out
   to everyone) or "The Polar Express is awaiting passengers here." shows at the Conductor and the
   train isn't yours, it stops and keeps the ticket, saying how long theirs has left. Your own
   train still waiting (`xmas from ticket` again) is boarded. `xmas set join on` rides along on
   theirs.
3. **Winter Moon:** your moon attack until it shatters.
4. **Lookout:** `pursue lookout` and kill Piccolo's snowman lookout on the Hot Chocolate Peak. If the trail leads
   anywhere but the Peak (Piccolo's is dead already), it walks up to the Peak to check instead.
5. **Presents:** down to the Hot Chocolate Summit (from anywhere else at the North Pole it walks there:
   Gohan's spot on the Snowy Path, west, west, then up through Hot Chocolate Central), then the Workshop Office (from Krillin at the Toy
   Workshop door: north, east, north), then Candy Cane Lane (`pursue candy`; when there's no candy to track, it walks there along the
   Snowy Path from Krillin's door, following the exits until one leads into the lane). The lane is a fixed maze and
   the present is always in the same dead end, so it works out which lane room you're in from the
   room's map and sends the shortest way there with `get present` in one go. If the map doesn't
   match, it searches the lane room by room.
6. **Bulma:** `pursue bulma`; she takes the presents. If she says she only has 2 of 3, it goes back
   for the one on Candy Cane Lane and brings it to her.
7. **Snowmen:** the four snowman guards at the Toy Workshop door.
8. **Santa's house** (optional): north, east, east, east from the door to the keypad, `say buns`, the
   Snowglobe Safe in the Back Office has the Key to Santa's House. Then Jingle Twizzlestix, Tinsel
   Jollygood and Elfie the Elf, and Robot Santa in the Big Man's Bedroom until he flies off to Iceria.
9. **Reindeer** (optional): Mechanoid Dasher, Dancer, Prancer, Vixen, Comet, Cupid, Donner, Blitzen
   and Rudolph, each by name.
10. **Corner Piccolo** in the Stall at the top of the Reindeer Run: he flies to Earth with Santa's sack.
11. **Grinch Piccolo:** to Earth, `pursue grinch` (the wilds south of Roshi Island) and fight him.
    He's a raid boss (20 trillion PL): bring friends.
12. **Robot Santa on Iceria** (optional): his death closes the North Pole, so he's last. To Iceria,
    `pursue santa`, and after him again each time he flies off.

To get to a planet it uses the Zeno Button (`recall`, `press button`, the walk to the vortex,
`enter vortex`): pursue doesn't pick up a trail from space. You need the Zeno Button.

A rival that jumps you is fought, then the step starts again.

Unconfirmed: what the game says to `give` without a ticket, a moon that's already broken (it
carries on after 3 tries with no hit), whether the reindeer are there before Robot Santa's first
fight, and getting into Santa's house without the key.
