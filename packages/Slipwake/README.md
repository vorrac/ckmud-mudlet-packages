# Slipwake

For **Slipwake Rock**, the space zone. Type `slip help`.

| Command | What it does |
|---|---|
| `slip go <place>` | Walks to a person or room from anywhere, flying to the rock first. Part of a room's name will do |
| `slip places` | The people and places it knows by a short name |
| `slip deck` | The gate warden's four jobs: membership of the training deck, until your next remort |
| `slip customs` | Inspector Corle's side, job by job, up to Malgrave Oss. Run it again to carry on where it stopped |
| `slip ring` | Cassen Ruel's side, job by job, up to Malgrave Oss. Run it again to carry on where it stopped |
| `slip oss` | Malgrave Oss (24 trillion): after either side, and again each boss cycle |
| `slip ysra` | The secret boss, Ysra Ondrel (36 trillion): finds the crate's three numbers, opens it, fights |
| `slip stop` | Stop |
| `slip status` | Where you are, membership and settings |
| `slip attack <cmd>` | For every fight (default `kill`, saved) |
| `slip travel <cmds>` | Your way from anywhere out into space, `;` between commands (default `crecall;leave`, saved) |
| `slip update` | Update to the latest release |

**The deck.** Membership paid 500,000,000 zenni and 5,000 tokens, and opens the call rooms and the express
lift. The jobs: ice, a pump gasket, a pane of glass, then three echoes at the Abandoned Rig, about a minute
apart. Already a member? Run `slip deck` once, or walk through the barrier, so that it knows.

**Customs.** Three jobs commit you to nothing. Then Corle offers the wire, and the package stops: `say wire`
joins customs and erases your work for Ruel's ring, so you type it yourself, then `slip customs` again. After
that come Ledra Vosk (1.5 trillion), two jobs against a clock, the people in the pods, Tamsin Rook (2.5 trillion)
and the three drops, with several trips to other planets. It never pays for a job: where money would do, it fights.
It doesn't change your gear or buffs.

**Oss.** The first time, walking into the Reactor Heart calls him. After that it kills Sorne Tavish (3 trillion)
for a sealed manifest and uses it in the Terminal Room. Oss comes once per boss cycle for the whole rock;
`uptime` shows the next one.

**Ysra.** The crate opens once per boss cycle for everybody. The package looks for a number only when
`dial notes` doesn't have it yet.

**The ring.** Four jobs commit you to nothing. Then Ruel wants your pledge, and the package stops: `pledge` joins
the ring and erases your work for Corle, so you type it yourself, then `slip ring` again. After that come the
forged papers, the dues from five fronts, the rifles, Wick's purse and the decoy, then Oss. It always takes the free way:
no bribes, no hired tug. To switch sides after a finish you need new papers, 5 billion zenni at Penhallow
(`forge papers`): the package tells you, and never buys them. It never pays for a call room either.

## Not confirmed

The map comes from walking the rock on 1 January 2027: 383 rooms, a few known only from their neighbours' exits.
Every job, both bosses and the crate were done by hand that day and the game's lines come from that log, but
`slip deck`, `slip customs`, `slip ring`, `slip oss` and `slip ysra` themselves haven't run in the game yet. Finding the crate's
numbers before joining customs hasn't been tried.

**Walking.** The moves of a walk go out together and the game works through them in order. If a fight or a shut way breaks one off, it waits, looks where it is and goes on from that room.
