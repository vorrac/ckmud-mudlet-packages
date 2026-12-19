# ChristmasQuest

Runs the **Christmas event**, from Roshi Clause's daily present to beating **Grinch Piccolo**. Type `xmas help`.

| Command | What it does |
|---|---|
| `xmas start` | The whole event, in order (below) |
| `xmas from <stage>` | Start at a stage: `gift`, `ticket`, `moon`, `lookout`, `presents`, `bulma`, `snowmen`, `santa`, `deer`, `corner`, `grinch`, `robot` |
| `xmas set attack <cmd>` | Attack used on everything that fights back (default `kill`) |
| `xmas set moon <cmd>` | Any ki attack at the Winter Moon (default `kishot moon`: every race has kishot) |
| `xmas set travel <cmds>` | Gets you to space, `;`-separated (default `crecall;leave`; `off` skips it) |
| `xmas set bag <container>` | Where you keep the Polar Express ticket (default: carried) |
| `xmas set gift on\|off` | Roshi Clause's daily present first (default on) |
| `xmas set santa on\|off` | Santa's house, the three elves and Robot Santa (default on) |
| `xmas set deer on\|off` | The nine mechanoid reindeer (default on) |
| `xmas set loot on\|off` | `get all` after each boss (default on) |
| `xmas stop` | Stop |
| `xmas update` | Update ChristmasQuest to the latest release |

Settings are saved in `christmasquest.lua` in your profile folder. While a run is going, Gumshoe's
repeat waits for it (instant transmission doesn't work in Santa's Village anyway).

## How it works

1. **Gift** (optional): to space, `pursue claus` (Roshi Clause at the Earth Spaceport), `say yes`,
   `unwrap`. The present has a Ticket to the Polar Express. One a day: if it's too soon it says how long.
2. **Ticket:** to space, `pursue conductor` (King Cold Square, Zero Nexus), `give polar conductor`
   (from your bag first if you set one), `board`. If someone already called the train it just boards.
   The train runs for 60 minutes.
3. **Winter Moon:** your moon attack until it shatters.
4. **Lookout:** `pursue lookout` and kill Piccolo's snowman lookout on the Hot Chocolate Peak.
5. **Presents:** down to the Hot Chocolate Summit, then the Workshop Office (from Krillin at the Toy
   Workshop door: north, east, north), then Candy Cane Lane (`pursue candy`, then it searches the
   lane room by room for the present).
6. **Bulma:** `pursue bulma`; she takes the three presents.
7. **Snowmen:** the four snowman guards at the Toy Workshop door.
8. **Santa's house** (optional): north, east, east from the door to the keypad, `say buns`, the
   Snowglobe Safe in the Back Office has the Key to Santa's House. Then Jingle Twizzlestix, Tinsel
   Jollygood and Elfie the Elf, and Robot Santa in the Big Man's Bedroom until he flies off to Iceria.
9. **Reindeer** (optional): Mechanoid Dasher, Dancer, Prancer, Vixen, Comet, Cupid, Donner, Blitzen
   and Rudolph, each by name.
10. **Corner Piccolo** in the Stall at the top of the Reindeer Run: he flies to Earth with Santa's sack.
11. **Grinch Piccolo:** to space, `pursue grinch` (the wilds south of Roshi Island) and fight him.
    He's a raid boss (20 trillion PL): bring friends.
12. **Robot Santa on Iceria** (optional): his death closes the North Pole, so he's last. From space,
    `pursue santa`, and after him again each time he flies off.

A rival that jumps you is fought, then the step starts again.

Unconfirmed: what the game says to `give` without a ticket, a moon that's already broken (it
carries on after 3 tries with no hit), whether the reindeer are there before Robot Santa's first
fight, and getting into Santa's house without the key.
