-- ChristmasQuest: the Christmas event. Run from the repo root: lua tests/ChristmasQuest_test.lua
-- A model of the event answers the commands with the lines from the game logs.
local now, id, timers, inbox, sent = 0, 0, {}, {}, {}
local respond
function send(c) sent[#sent + 1] = c; if respond then respond(c) end end
function cecho(s) LOG = (LOG or "") .. s end
function getEpoch() return now end
function tempTimer(d, f) id = id + 1; timers[id] = { at = now + d, f = f }; return id end
function killTimer(i) if i then timers[i] = nil end end
local function say(l) inbox[#inbox + 1] = l end
local function pump() while #inbox > 0 do xmas.line(table.remove(inbox, 1)) end end
local function run(secs, keep)
  pump()
  for _ = 1, secs * 2 do
    now = now + 0.5
    local due = {}
    for i, t in pairs(timers) do if t.at <= now then due[#due + 1] = i end end
    table.sort(due)
    for _, i in ipairs(due) do local t = timers[i]; if t then timers[i] = nil; t.f(); pump() end end
    if not keep and not xmas._run().active then break end
  end
end
local function ok(c, what) assert(c, what); print("OK  " .. what) end
local function has(c) for _, s in ipairs(sent) do if s == c then return true end end end
local function count(c) local n = 0; for _, s in ipairs(sent) do if s == c then n = n + 1 end end; return n end

dofile("packages/ChristmasQuest/src/ChristmasQuest.lua")
local S = xmas.set
ok(S.attack == "kill" and S.moon == "kishot moon" and S.gift and S.santa and S.deer, "defaults: kill, kishot moon, everything on")

-- ---------------------------------------------------------------- the model
local W
local NAMES = { "North", "East", "South", "West", "Up", "Down" }
local function room(title, exits, stuff)
  say(title)
  say("Obvious exits:")
  for _, d in ipairs(NAMES) do if exits[d:lower()] then say(("%-6s-  %s"):format(d, exits[d:lower()])) end end
  for _, s in ipairs(stuff or {}) do say(s) end
  W.room = title
end
local V = "Santa's Village: "
local LANE = V .. "Candy Cane Lane"
-- Candy Cane Lane: a dead end east, the present at the end of the west branch
local LANEMAP = {
  ["0,0"] = { east = V .. "Snowy Path", south = LANE },
  ["0,-1"] = { north = LANE, east = LANE, west = LANE },
  ["1,-1"] = { west = LANE },
  ["-1,-1"] = { east = LANE, south = LANE },
  ["-1,-2"] = { north = LANE },
}
local STEP = { n = { 0, 1 }, s = { 0, -1 }, e = { 1, 0 }, w = { -1, 0 }, north = { 0, 1 }, south = { 0, -1 }, east = { 1, 0 }, west = { -1, 0 } }
local function laneRoom()
  local k = W.lane[1] .. "," .. W.lane[2]
  room(LANE, LANEMAP[k], (k == "-1,-2" and not W.got.lane) and { xmas.PRESENT } or { "A Gingerbread Cookie is looking for milk here." })
end
local DEAD = {}   -- kill target -> what dies
local function tracked(name) say("You have successfully tracked down " .. name .. "!") end

local function fresh()
  W = { room = "Galactic Federation HeadQuarters", ticket = true, gift = true, moon = 3, got = {}, presents = 0, guards = 4,
        lane = nil, deerAt = 1, santaHp = 4, grinchHits = 0, keyed = false }
end

respond = function(c)
  if c == "crecall" then W.room = "Galactic Federation HeadQuarters"; return end
  if c == "leave" then say("You fly up into the air."); room("Galactic Federation HeadQuarters", { north = "The dark expanse of space" }, { xmas.SPACE }); return end
  local who = c:match("^pursue (.+)$")
  if who then
    say("You begin tracking " .. who .. "'s ki...")
    if who == "claus" then room("Earth Spaceport", { north = "Central Boulevard" }, { "A old man stands inside the spaceport dressed as Santa Clause." })
      say("Roshi Clause asks, 'Merry Christmas from CKMud! Are you here to collect your daily gift?'"); tracked("Roshi Clause")
    elseif who == "conductor" then room("King Cold Square", { north = "Frost Plaza" }, W.trainUp and { xmas.TRAIN_UP, "A Conductor stands here punching train tickets." } or { "A Conductor stands here punching train tickets." }); tracked("Conductor")
    elseif who == "lookout" then room(V .. "Hot Chocolate Peak", { down = V .. "Hot Chocolate Summit" }, { "A snowman lookout stands watch on the peak, scanning the village below." }); tracked("a snowman lookout")
    elseif who == "krillin" then room(V .. "Toy Workshop", { north = V .. "Toy Workshop", west = V .. "Snowy Path" }, W.guards > 0 and W.presents >= 3 and { "[4] A snowman guard stands here with coal eyes glaring." } or {}); W.door = true; tracked("Krillin")
    elseif who == "candy" then W.lane = { 0, 0 }; laneRoom(); tracked("Orange Hard Candy")
    elseif who == "bulma" then
      if W.presents >= 3 then say("You hand Bulma 3 of Santa's stolen presents and she stacks them beside the train.") end
      room(V .. "Snowy Path", { north = V .. "Snowy Path" }, { "The Polar Express is awaiting passengers here." }); tracked("Bulma")
    elseif who == "jingle" or who == "tinsel" or who == "elfie" then
      local n = ({ jingle = "Jingle Twizzlestix", tinsel = "Tinsel Jollygood", elfie = "Elfie the Elf" })[who]
      if who == "jingle" then if not W.keyed then say("You can't seem to sense Jingle Twizzlestix's ki from here."); return end; say("*Click*"); say("Key to Santa's House crumbles to dust as the lock clicks open!") end
      room(V .. "Elf's Bedroom", { south = V .. "Hallway" }, { "[BOSS] " .. n .. " is standing here." }); tracked(n); DEAD[who] = n
    elseif who == "santa" then
      if W.santaHp <= 0 then say("No one is around by that name."); return end
      if W.santaHp < 4 and W.iceriaWait and W.iceriaWait > 0 then W.iceriaWait = W.iceriaWait - 1; say("No one is around by that name."); return end
      room(W.santaHp == 4 and V .. "Big Man's Bedroom" or "a frozen plain", { south = "x" }, { "[RAID] Robot Santa is spreading holiday cheer here." }); tracked("Robot Santa")
    elseif xmas.DEER[W.deerAt] and who == xmas.DEER[W.deerAt]:lower() then
      local n = "Mechanoid " .. xmas.DEER[W.deerAt]
      room(V .. "Reindeer Run", { north = V .. "Reindeer Run" }, { "[BOSS] " .. n .. " is standing here." }); tracked(n); DEAD[who] = n
    elseif who == "piccolo" then room(V .. "Stall", { south = V .. "Reindeer Run" }, { "Piccolo hunches over Santa's bulging sack in the corner of the stall." }); tracked("Piccolo")
    elseif who == "grinch" then room("a grassy field", { north = "a grassy field" }, { "[RAID] Grinch Piccolo squats on a bulging red sack of stolen presents, scowling at the noise." }); tracked("Grinch Piccolo")
    else say("You can't seem to sense " .. who .. "'s ki from here.") end
    return
  end
  if c == "say yes" then
    say("You say, 'yes'")
    if W.gift then say("Roshi Clause gives you A beautifully wrapped christmas present.")
    else say("Roshi Clause says, 'My list says you you still have 493 minutes till your eligible again, Nice try ") end
    return
  end
  if c == "unwrap" then say("With childlike excitement you speedily unwrap A beautifully wrapped christmas present."); say("- A Ticket to the Polar Express (1)"); W.ticket = true; return end
  if c == "give polar conductor" then
    if not W.ticket then say("You don't seem to have a polar."); return end
    W.ticket = false; W.trainUp = true
    say("[Quest: Conductor] Alllllll Aboard!!! The Polar Express will be shuttling passengers for the next 60"); say("minutes!")
    say("You give A Ticket to the Polar Express to Conductor."); return
  end
  if c:match("^get polar ") then if W.bagTicket then W.ticket = true; say("You get A Ticket to the Polar Express from Medicine Cabinet.") end; return end
  if c == "board" then
    if not W.trainUp then say("There is no train here."); return end
    say(xmas.BOARDED); say("Bulma says, 'Welcome to the North Pole! Piccolo's Winter Moon has to go first: fire your strongest ")
    room(V .. "Snowy Path", { north = V .. "Snowy Path" }, { "The Polar Express is awaiting passengers here." }); return
  end
  if c == "kishot moon" then
    if W.moon <= 0 then say("They aren't here."); return end
    W.moon = W.moon - 1
    if W.moon > 0 then say("Your ki shot slams into the Winter Moon for 1,000,000 damage!")
    else say("Your ki shot tears straight through the Winter Moon, and it shatters into glowing debris!")
      say("[Quest: Bulma] The Winter Moon is gone and Gohan is himself again! Piccolo stole Santa's sack, so ") end
    return
  end
  if c == "down" then
    if W.room ~= V .. "Hot Chocolate Peak" then say("Alas, you cannot go that way..."); return end
    room(V .. "Hot Chocolate Summit", { up = V .. "Hot Chocolate Peak" }, not W.got.summit and { xmas.PRESENT } or {}); return
  end
  if c == "get present" then
    local spot = (W.room == V .. "Hot Chocolate Summit" and "summit") or (W.room == V .. "Workshop Office" and "office")
      or (W.room == LANE and W.lane and W.lane[1] == -1 and W.lane[2] == -2 and "lane")
    if spot and not W.got[spot] then W.got[spot] = true; W.presents = W.presents + 1; say(xmas.GOT) else say("You do not see that here.") end
    return
  end
  if W.room == LANE and STEP[c] then
    local d = STEP[c]
    local k = W.lane[1] .. "," .. W.lane[2]
    if LANEMAP[k][c] ~= LANE then say("Alas, you cannot go that way..."); return end
    W.lane = { W.lane[1] + d[1], W.lane[2] + d[2] }; laneRoom(); return
  end
  -- Toy Workshop: door -> n -> e -> n is the Workshop Office; door -> n -> e -> e is the keypad
  if c == "n" or c == "e" or c == "s" then
    W.walk = (W.door and "" or (W.walk or "")) .. c; W.door = false
    local t = ({ n = V .. "Toy Workshop", ne = V .. "Toy Workshop", nen = V .. "Workshop Office", nee = V .. "Toy Workshop", neen = V .. "Back Office", neens = V .. "Toy Workshop" })[W.walk]
    if W.walk == "neen" and not W.doorOpen then say("Alas, you cannot go that way..."); return end
    if not t then say("Alas, you cannot go that way..."); return end
    room(t, { south = "x" }, (t == V .. "Workshop Office" and not W.got.office) and { xmas.PRESENT } or (W.walk == "nee" and { "A Magical Keypad is affixed to the locked door." } or {})); return
  end
  if c == "say buns" then say("You say, 'buns'"); if W.walk == "nee" then W.doorOpen = true; say("The door slides open.") end; return end
  if c == "get all safe" then if W.room == V .. "Back Office" then W.keyed = true; say("You get Key to Santa's House from Snowglobe Safe.") end; return end
  if c == "corner" then
    say("You box Piccolo into the corner of the stall, and Goku appears behind him with two fingers to his forehead.")
    say("Piccolo blasts a Special Beam Cannon through the roof, hauls Santa's sack onto his back and shoots ")
    say("[RAID: Grinch Piccolo] Noise, noise, NOISE! I have heard enough Christmas for one lifetime. I took "); return
  end
  if c == "get all" then say("You get Dragonball Token and 2 more, 3 tokens in all."); return end
  local kw = c:match("^kill (.+)$")
  if kw then
    if kw == "lookout" then say("a snowman lookout is dead!  R.I.P."); say("[Quest: Gohan] Piccolo's lookout on the Hot Chocolate Peak is down! He dropped Santa's presents on ")
    elseif kw == "snowman" then
      if W.guards <= 0 then say("They aren't here."); return end
      W.guards = W.guards - 1; say("The snowman guard bursts apart into a spray of slush and coal."); say("a snowman guard is dead!  R.I.P.")
      if W.guards == 0 then say(xmas.SLUSH .. " Kakarot, your green friend is hiding in") end
    elseif DEAD[kw] then
      local n = DEAD[kw]; DEAD[kw] = nil
      say(n .. " is dead!  R.I.P.")
      if kw == "elfie" then say(xmas.SUMMONED .. " Who dares slaughter my elven slaves whilst I recharge my ") end
      if n:find("^Mechanoid ") then W.deerAt = W.deerAt + 1 end
    elseif kw == "santa" then
      W.santaHp = W.santaHp - 1
      if W.santaHp > 0 then say("[Target: Robot Santa] [Rage: 0%]"); say(xmas.FLED); W.iceriaWait = W.firstWait or 0; W.firstWait = 0
      else say("[Quest: Robot Santa] Your all so very Naughty! Santa will be sure to stuff you full of coal next "); say("Robot Santa is dead!  R.I.P.") end
    elseif kw == "grinch" then
      -- a raid: a few rounds, the attack sent again while it drags on
      W.grinchHits = W.grinchHits + 1
      say("[Target: Grinch Piccolo] [Rage: 41%]")
      if W.grinchHits >= 3 then say("Grinch Piccolo is dead!  R.I.P."); say("Grinch Piccolo drops a mean green Namekian gi [Set] (Legendary).") end
    end
    return
  end
end

-- ---------------------------------------------------------------- the whole event
fresh(); W.firstWait = 2
xmas.start(); run(900)
local s = table.concat(sent, "|")
ok(s:find("crecall|leave|pursue claus|say yes|unwrap", 1, true), "gift: to space, pursue claus, say yes, unwrap")
ok(s:find("pursue conductor|give polar conductor|board", 1, true), "train: the Conductor, the ticket, board")
ok(count("kishot moon") == 3, "the Winter Moon: kishot until it shatters (3)")
ok(s:find("pursue lookout|kill lookout|down|get present", 1, true), "the lookout, then the Summit present")
ok(s:find("pursue krillin|n|e|n|get present|pursue candy", 1, true), "the Workshop Office present, then Candy Cane Lane")
ok(W.got.summit and W.got.office and W.got.lane and W.presents == 3, "all three presents (the lane searched past a dead end)")
ok(s:find("pursue bulma|pursue krillin|kill snowman", 1, true) and W.guards == 0, "Bulma takes them, then the four snowman guards")
ok(s:find("n|e|e|say buns|n|get all safe|pursue jingle|kill jingle", 1, true), "Santa's house: the keypad, the safe's key, the elves")
ok(s:find("pursue elfie|kill elfie|get all|pursue santa|kill santa|pursue dasher", 1, true), "Robot Santa until he flies off, then the reindeer")
ok(W.deerAt == 10, "all nine reindeer")
ok(s:find("pursue rudolph|kill rudolph|get all|pursue piccolo|corner|crecall|leave|pursue grinch|kill grinch", 1, true), "corner Piccolo, then Grinch Piccolo on Earth")
ok(count("kill grinch") >= 3, "the raid: the attack goes out again while it drags on")
ok(W.santaHp == 0 and s:find("pursue grinch.*crecall|leave|pursue santa"), "Robot Santa last, on Iceria, followed each time he flies off")
ok(LOG:find("Christmas done: Grinch Piccolo is beaten and Robot Santa too", 1, true), "ends saying so")
ok(not xmas._run().active and next(timers) == nil, "nothing left running")

-- ---------------------------------------------------------------- options and the odd cases
-- nothing optional: no gift, no Santa, no reindeer; the ticket comes out of a bag
fresh(); sent, LOG = {}, ""
W.ticket, W.bagTicket = false, true
xmas.command("set", "gift off"); xmas.command("set", "santa off"); xmas.command("set", "deer off"); xmas.command("set", "bag cabinet")
xmas.start(); run(900)
s = table.concat(sent, "|")
ok(not has("pursue claus") and not has("pursue jingle") and not has("pursue dasher") and not has("pursue santa"), "gift, Santa and reindeer off: none of them")
ok(s:find("give polar conductor|get polar cabinet|give polar conductor|board", 1, true), "no ticket on you: out of the bag, then given")
ok(LOG:find("Grinch Piccolo is beaten", 1, true) and not LOG:find("Robot Santa too", 1, true), "still beats Grinch Piccolo")
xmas.command("set", "gift on"); xmas.command("set", "santa on"); xmas.command("set", "deer on"); xmas.command("set", "bag none")

-- no ticket anywhere: says where to get one
fresh(); sent, LOG = {}, ""; W.ticket = false; W.gift = false
xmas.start(); run(120)
ok(LOG:find("next present in 493 minutes", 1, true) and LOG:find("No Ticket to the Polar Express", 1, true), "gift too soon and no ticket: stops and says so")

-- the train is already there: board without a ticket
fresh(); sent, LOG = {}, ""; W.ticket = false; W.trainUp = true
xmas.start("ticket"); run(30)
ok(has("board") and not has("give polar conductor"), "train already called: just boards")
xmas.stop(true)

-- a moon that's already broken
fresh(); sent, LOG = {}, ""; W.moon = 0; W.room = V .. "Snowy Path"
xmas.start("moon"); run(60)
ok(count("kishot moon") == 3 and LOG:find("No hit on the Winter Moon", 1, true) and has("pursue lookout"), "moon already broken: 3 tries, then on to the lookout")
xmas.stop(true)

-- a custom moon attack
xmas.command("set", "moon kamehameha moon")
ok(S.moon == "kamehameha moon", "xmas set moon")
xmas.command("set", "moon kishot moon")

-- a rival on the way: fought, then the pursue again
fresh(); sent, LOG = {}, ""; W.room = V .. "Snowy Path"
local base = respond
local jumped = false
respond = function(c)
  if c == "pursue lookout" and not jumped then
    jumped = true
    say("You begin tracking lookout's ki..."); say("Phlox the Konatsu flies out of nowhere and attacks you!"); say("You are attacked and lose the trail!")
    return
  end
  if c == "kill phlox" then say("Phlox the Konatsu is dead!  R.I.P."); return end
  base(c)
end
xmas.start("lookout"); run(40)
respond = base
ok(has("kill phlox") and count("pursue lookout") == 2 and has("kill lookout"), "a rival: fought, then pursue lookout again")
xmas.stop(true)

-- Gumshoe waits while a run is going (CKMudBusy)
local holds = {}
gum = { hold = function(n) holds[n] = true end, release = function(n) holds[n] = nil end }
local handlers = {}
function registerNamedEventHandler(_, name, ev, fn) handlers[ev] = fn end
CKMudBusy = nil
dofile("tools/shared/CKMudBusy.lua")
dofile("packages/ChristmasQuest/src/ChristmasQuest.lua")
fresh(); W.room = V .. "Snowy Path"
xmas.start("moon")
handlers["gumshoe.repeat.starting"]()
ok(holds.ChristmasQuest, "Gumshoe's repeat waits for the run")
xmas.stop(true); run(20, true)
ok(not holds.ChristmasQuest, "  and goes once it stops")

print("xmas: ALL PASSED")
