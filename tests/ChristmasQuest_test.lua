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

dofile("tools/shared/CKMudPager.lua")
dofile("tools/shared/CKMudWalk.lua")
dofile("packages/ChristmasQuest/src/ChristmasQuest.lua")
-- the moves sent without a line from the game in between: the walk to the keypad has to go out whole
local row, whole = "", false
do
  local send0, line0 = send, xmas.line
  function send(c)
    row = row .. c .. " "
    whole = whole or row:find("n e e e ", 1, true) ~= nil
    return send0(c)
  end
  function xmas.line(l) row = ""; return line0(l) end
end
local S = xmas.set
ok(S.attack == "kill" and S.moon == "finalk moon" and S.gift and S.santa and S.deer, "defaults: kill, finalk moon, everything on")

-- ---------------------------------------------------------------- the model
local W
local NAMES = { "North", "East", "South", "West", "Up", "Down" }
local function room(title, exits, stuff, map)
  say(title); say("Status:  Normal")
  W.exitsNow, W.stuffNow = exits, stuff
  if map then say("o---------------------------------o"); for _, r in ipairs(map) do say(r) end; say("o---------------------------------o") end
  say("Obvious exits:")
  for _, d in ipairs(NAMES) do if exits[d:lower()] then say(("%-6s-  %s"):format(d, exits[d:lower()])) end end
  for _, s in ipairs(stuff or {}) do say(s) end
  say(""); say("[Time: 15:00]")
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
-- the real lane (W.real): its exits and the map the game draws, from the package's own data
local FULL = { n = "north", s = "south", e = "east", w = "west" }
local function realExits(k)
  local e = {}
  for ch in (xmas.LANE_ROOMS[k] or ""):gmatch(".") do e[FULL[ch]] = LANE end
  if not xmas.LANE_ROOMS[k] then   -- a room nobody has seen: a dead end with the way back
    local x, y = k:match("^(-?%d+),(-?%d+)$"); x, y = tonumber(x), tonumber(y)
    for ch, d in pairs({ n = { 0, 1, "s" }, s = { 0, -1, "n" }, e = { 1, 0, "w" }, w = { -1, 0, "e" } }) do
      if (xmas.LANE_ROOMS[(x + d[1]) .. "," .. (y + d[2])] or ""):find(d[3], 1, true) then e[FULL[ch]] = LANE end
    end
  end
  if k == "0,0" then e.east = V .. "Snowy Path" end
  return e
end
local function window(x, y)   -- 11 rows of 33, you in the middle
  local rows = {}
  for r = 0, 10 do
    local t = {}
    for c = 0, 32 do
      local R = xmas.LANE_MAP[r - y + 1]
      local col = c + 2 * x - xmas.LANE_MAP_COL + 1
      t[#t + 1] = (R and col >= 1 and col <= #R) and R:sub(col, col) or " "
    end
    rows[#rows + 1] = r == 5 and (table.concat(t, "", 1, 17) .. "\240\159\167\141" .. table.concat(t, "", 19)) or table.concat(t)
  end
  return rows
end
local function laneRoom()
  local k = W.lane[1] .. "," .. W.lane[2]
  if W.real then
    return room(LANE, realExits(k), (k == (W.presentAt or xmas.LANE_PRESENT) and not W.got.lane) and { xmas.PRESENT } or { "A Gingerbread Cookie is looking for milk here." }, (not W.noMap) and window(W.lane[1], W.lane[2]) or nil)
  end
  room(LANE, LANEMAP[k], (k == "-1,-2" and not W.got.lane) and { xmas.PRESENT } or { "A Gingerbread Cookie is looking for milk here." })
end
-- the Snowy Path as stitched from the logs: x,y,floor from Gohan's crossroads; Candy Cane Lane is a floor up
local SNOWY = {}
do
  local D = { n = { 0, 1, 0 }, s = { 0, -1, 0 }, e = { 1, 0, 0 }, w = { -1, 0, 0 }, u = { 0, 0, 1 }, d = { 0, 0, -1 } }
  local W2 = { n = "north", s = "south", e = "east", w = "west", u = "up", d = "down" }
  for k, ex in pairs({
    ["0,-4,0"] = "n", ["0,-3,0"] = "ns", ["0,-2,0"] = "ns", ["0,-1,0"] = "ns", ["0,0,0"] = "esw", ["-1,0,0"] = "ew", ["-2,0,0"] = "e", ["1,0,0"] = "ew", ["2,0,0"] = "ew",
    ["3,0,0"] = "nsw", ["3,-1,0"] = "ns", ["3,-2,0"] = "ne", ["4,-2,0"] = "ew", ["5,-2,0"] = "w",
    ["3,1,0"] = "es", ["4,1,0"] = "nw", ["4,2,0"] = "es", ["5,2,0"] = "ew", ["6,2,0"] = "nw", ["6,3,0"] = "ns", ["6,4,0"] = "ns",
    ["6,5,0"] = "nes", ["7,5,0"] = "ew", ["8,5,0"] = "nw", ["8,6,0"] = "s", ["6,6,0"] = "ns", ["6,7,0"] = "sw", ["5,7,0"] = "ew",
    ["4,7,0"] = "ew", ["3,7,0"] = "ne", ["3,8,0"] = "su",
    ["3,8,1"] = "dn", ["3,9,1"] = "ns", ["3,10,1"] = "sw", ["2,10,1"] = "ew", ["1,10,1"] = "ew", ["0,10,1"] = "enw", ["-1,10,1"] = "ew",
    ["0,11,1"] = "ns", ["0,12,1"] = "s",
  }) do
    local x, y, z = k:match("^(-?%d+),(-?%d+),(-?%d+)$")
    x, y, z = tonumber(x), tonumber(y), tonumber(z)   -- Lua 5.3 makes "3" + 1 a float ("4.0")
    SNOWY[k] = {}
    for ch in ex:gmatch(".") do SNOWY[k][W2[ch]] = (x + D[ch][1]) .. "," .. (y + D[ch][2]) .. "," .. (z + D[ch][3]) end
  end
  SNOWY["-1,10,1"].west = "lane"
end
local DOOR, STOP = "5,-2,0", "0,-4,0"
local function snowyExits(at)
  local ex = {}
  for d, t in pairs(SNOWY[at]) do ex[d] = (t == "lane" and LANE) or (t == DOOR and V .. "Toy Workshop") or V .. "Snowy Path" end
  return ex
end
-- Gohan's junction, west, west, up into Hot Chocolate Central: three levels, each with dead ends,
-- then up to the Summit (the 2026-11-26 walks)
local CH = V .. "Hot Chocolate Central"
local HC = {
  g = { east = "x", south = "x", west = "h1" }, h1 = { east = "g", west = "h2" }, h2 = { east = "h1", up = "c1" },
  c1 = { north = "c2", down = "h2" }, c2 = { north = "c3", east = "c4", south = "c1", west = "c5" }, c4 = { west = "c2" }, c5 = { east = "c2" },
  c3 = { north = "c6", east = "c7", south = "c2", west = "c8" }, c7 = { west = "c3" }, c8 = { east = "c3" },
  c6 = { east = "c9", south = "c3" }, c9 = { south = "x", west = "c6", up = "d1" },
  d1 = { east = "d2", down = "c9" }, d2 = { north = "d7", east = "d3", west = "d1" }, d7 = { south = "d2" }, d3 = { east = "d4", west = "d2" },
  d4 = { east = "d5", west = "d3" }, d5 = { east = "d6", west = "d4" }, d6 = { west = "d5", up = "e1" },
  e1 = { east = "e2", down = "d6" }, e2 = { north = "e4", east = "e3", west = "e1" }, e4 = { south = "e2" }, e3 = { west = "e2", up = "summit" },
}
local function hcTitle(k) return (k == "summit" and V .. "Hot Chocolate Summit") or ((k == "g" or k == "h1" or k == "h2" or k == "x") and V .. "Snowy Path") or CH end
local function hcRoom(k)
  if k == "summit" then W.hc = nil; return room(V .. "Hot Chocolate Summit", { up = V .. "Hot Chocolate Peak", down = CH }, not W.got.summit and { xmas.PRESENT } or {}) end
  local ex = {}
  for d, t in pairs(HC[k]) do ex[d] = hcTitle(t) end
  W.hc = k
  room(hcTitle(k), ex, k == "g" and { "Gohan stands here, sheepish and very much himself again." } or {})
end
local DEAD = {}   -- kill target -> what dies
local function tracked(name) say("You have successfully tracked down " .. name .. "!") end

local function fresh()
  xmas.set.giftAt, xmas.set.trainAt, xmas.set.trainMine, xmas.set.join = nil, nil, nil, false
  W = { room = "Galactic Federation HeadQuarters", ticket = true, gift = true, moon = 3, got = {}, presents = 0, guards = 4,
        lane = nil, deerAt = 1, santaHp = 4, grinchHits = 0, keyed = false }
end

respond = function(c)
  if c == "recall" then W.room = "King Kai's Planet"; W.walk = {}; return end
  if c == "press button" then W.room = "Grand Atrium"; return end
  if W.walk and (c == "n" or c == "s" or c == "w") and W.room == "Grand Atrium" then table.insert(W.walk, c); return end
  if c == "enter vortex" and W.walk then
    local p = ({ ["s s"] = "Earth", ["n w w"] = "Iceria" })[table.concat(W.walk, " ")]
    W.walk = nil
    if p then W.planet = p; say("You step through the portal."); room("a grassy field", { north = "a lush forest" }, {}) end
    return
  end
  if c == "up" and W.room == V .. "Hot Chocolate Summit" then
    return room(V .. "Hot Chocolate Peak", { down = V .. "Hot Chocolate Summit" }, not W.lookoutDead and { "A snowman lookout stands watch on the peak, scanning the village below." } or {})
  end
  if c == "look" then return room(W.room, W.exitsNow or {}, W.stuffNow) end
  local who = c:match("^pursue (.+)$")
  if who then
    W.at, W.hc = nil, nil
    if who == "gohan" then
      if W.planet ~= "North Pole" then return say("You lose gohan's ki trail.") end
      hcRoom("g"); return tracked("Gohan")
    end
    say("You begin tracking " .. who .. "'s ki...")
    local need = ({ ["roshi clause"] = "Earth", grinch = "Earth", conductor = "Iceria" })[who]
    if who == "claus" then return say("You lose Android Santa Clause's ki trail.") end
    if who == "santa" and W.santaHp < 4 and W.planet ~= "Iceria" then return say("You lose " .. who .. "'s ki trail.") end   -- flew off to Iceria
    if need and W.planet ~= need then return say("You lose " .. who .. "'s ki trail.") end
    if who == "roshi clause" then room("Earth Spaceport", { north = "Central Boulevard" }, { "A old man stands inside the spaceport dressed as Santa Clause." })
      say("Roshi Clause asks, 'Merry Christmas from CKMud! Are you here to collect your daily gift?'"); tracked("Roshi Clause")
    elseif who == "conductor" then room("King Cold Square", { north = "Frost Plaza" }, W.trainUp and { xmas.TRAIN_UP, "A Conductor stands here punching train tickets." } or { "A Conductor stands here punching train tickets." }); tracked("Conductor")
    elseif who == "lookout" and W.lookoutDead then room("Upper Quarry Rim", { north = "Cable Anchor" }, { "[2] A quarry gang lookout checks the haul road while weighing a sling stone." }); tracked("a quarry gang lookout")
    elseif who == "lookout" then room(V .. "Hot Chocolate Peak", { down = V .. "Hot Chocolate Summit" }, { "A snowman lookout stands watch on the peak, scanning the village below." }); tracked("a snowman lookout")
    elseif who == "krillin" then room(V .. "Toy Workshop", { north = V .. "Toy Workshop", west = V .. "Snowy Path" }, W.guards > 0 and W.presents >= 3 and { "[4] A snowman guard stands here with coal eyes glaring." } or {}); W.door = true; W.at = not W.blocked and DOOR or nil; tracked("Krillin")
    elseif who == "candy" and W.noCandy then return say("No one is around by that name.")
    elseif who == "candy" then W.lane = W.laneStart or { 0, 0 }; laneRoom(); tracked("Orange Hard Candy")
    elseif who == "bulma" then
      local give = W.presents - (W.handed or 0)
      if give > 0 then say("You hand Bulma " .. give .. " of Santa's stolen presents and she stacks them beside the train.") end
      W.handed = W.presents
      if give == 0 and W.handed > 0 then say("very end of Candy Cane Lane. Get them and bring them to me. " .. W.handed .. " of 3 are back.'") end
      W.at = STOP; room(V .. "Snowy Path", snowyExits(STOP), { "The Polar Express is awaiting passengers here." }); tracked("Bulma")
      if give > 0 then say(W.handed >= 3 and "Bulma says, 'That is all of them! Santa's sack is full again. Krillin and Vegeta could use a hand "
        or ("Bulma says, 'Thanks! That makes " .. W.handed .. " of 3. The rest are still out where my radar says.'")) end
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
  if c == "inventory" then
    say(xmas.INV_START); say("o------------------------------------------------------------o"); say("(79) a power tab")
    if W.ticket then say(W.tickets and ("( " .. W.tickets .. ") " .. xmas.TICKET) or xmas.TICKET) end
    say("Zeno Button (Tier 6)"); say("o------------------------------------------------------------o"); say(xmas.INV_END)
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
    W.planet = "North Pole"
    say(xmas.BOARDED); say("Bulma says, 'Welcome to the North Pole! Piccolo's Winter Moon has to go first: fire your strongest ")
    room(V .. "Snowy Path", { north = V .. "Snowy Path" }, { "The Polar Express is awaiting passengers here." }); return
  end
  if c == "finalk moon" then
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
      or (W.room == LANE and W.lane and ((W.real and (W.lane[1] .. "," .. W.lane[2]) == (W.presentAt or xmas.LANE_PRESENT))
            or (not W.real and W.lane[1] == -1 and W.lane[2] == -2)) and "lane")
    if spot and not W.got[spot] then W.got[spot] = true; W.presents = W.presents + 1; say(xmas.GOT) else say("You do not see that here.") end
    return
  end
  if W.hc and HC[W.hc][c] and HC[W.hc][c] ~= "x" then return hcRoom(HC[W.hc][c]) end
  if W.at and SNOWY[W.at][c] and not (W.closed and W.closed == c .. " " .. W.at) then
    local to = SNOWY[W.at][c]
    if to == "lane" then W.at = nil; W.lane = { 0, 0 }; return laneRoom() end
    W.at = to
    if to == DOOR then return room(V .. "Toy Workshop", snowyExits(DOOR), {}) end
    return room(V .. "Snowy Path", snowyExits(to), {})
  end
  if W.room == LANE and STEP[c] then
    local d = STEP[c]
    local k = W.lane[1] .. "," .. W.lane[2]
    if (W.real and realExits(k) or LANEMAP[k])[c] ~= LANE then say("Alas, you cannot go that way..."); return end
    W.lane = { W.lane[1] + d[1], W.lane[2] + d[2] }; laneRoom(); return
  end
  -- from the Workshop Office back to the door
  if W.room == V .. "Workshop Office" and c == "south" then W.back = 1; return room(V .. "Toy Workshop", {}, {}) end
  if W.back == 1 and c == "west" then W.back = 2; return room(V .. "Toy Workshop", {}, {}) end
  if W.back == 2 and c == "south" then W.back = nil; W.at = DOOR; return room(V .. "Toy Workshop", snowyExits(DOOR), {}) end
  if c == "north" or c == "south" or c == "east" or c == "west" or c == "up" then say("Alas, you cannot go that way..."); return end
  -- Toy Workshop (from the 2026-12 logs): door -> n -> e -> n is the Workshop Office; door -> n -> e -> e -> e is the keypad
  if c == "n" or c == "e" or c == "s" then
    W.walk = (W.door and "" or (W.walk or "")) .. c; W.door = false; W.at = nil
    local t = ({ n = V .. "Toy Workshop", ne = V .. "Toy Workshop", nen = V .. "Workshop Office", nee = V .. "Toy Workshop", neee = V .. "Toy Workshop", neeen = V .. "Back Office", neeens = V .. "Toy Workshop" })[W.walk]
    if W.walk == "neeen" and not W.doorOpen then say("Alas, you cannot go that way..."); return end
    if not t then say("Alas, you cannot go that way..."); return end
    room(t, { south = "x" }, (t == V .. "Workshop Office" and not W.got.office) and { xmas.PRESENT } or (W.walk == "neee" and { xmas.KEYPAD_HERE } or {})); return
  end
  if c == "say buns" then say("You say, 'buns'"); if W.walk == "neee" then W.doorOpen = true; say("The door slides open.") end; return end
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
ok(s:find("recall|press button|s|s|enter vortex|pursue roshi clause|say yes|unwrap", 1, true), "gift: Zeno Button to Earth, pursue roshi clause, say yes, unwrap")
ok(s:find("pursue conductor|give polar conductor|board", 1, true), "train: the Conductor, the ticket, board")
ok(count("finalk moon") == 3, "the Winter Moon: finalk until it shatters (3)")
ok(s:find("pursue lookout|kill lookout|down|get present", 1, true), "the lookout, then the Summit present")
ok(s:find("pursue krillin|n|e|n|get present|south|west|south|west", 1, true), "the Workshop Office present, then Candy Cane Lane")
ok(W.got.summit and W.got.office and W.got.lane and W.presents == 3, "all three presents (the lane searched past a dead end)")
ok(s:find("pursue bulma|pursue krillin|kill snowman", 1, true) and W.guards == 0, "Bulma takes them, then the four snowman guards")
ok(s:find("n|e|e|e|say buns|n|get all safe|pursue jingle|kill jingle", 1, true), "Santa's house: the keypad, the safe's key, the elves")
ok(s:find("pursue elfie|kill elfie|get all|pursue santa|kill santa|pursue dasher", 1, true), "Robot Santa until he flies off, then the reindeer")
ok(W.deerAt == 10, "all nine reindeer")
ok(s:find("pursue rudolph|kill rudolph|get all|pursue piccolo|corner|recall|press button|n|w|w|enter vortex|pursue santa", 1, true), "corner Piccolo, then Robot Santa on Iceria")
ok(count("kill grinch") >= 3, "the raid: the attack goes out again while it drags on")
ok(W.santaHp == 0 and s:find("kill santa|get all|recall|press button|s|s|enter vortex|pursue grinch|kill grinch", 1, true), "Robot Santa followed until he's dead, then Grinch Piccolo on Earth")
ok(not s:find("pursue grinch.*pursue santa"), "Grinch Piccolo is last")
ok(LOG:find("Christmas done: Grinch Piccolo is beaten and Robot Santa too", 1, true), "ends saying so")
ok(not xmas._run().active and next(timers) == nil, "nothing left running")

-- ---------------------------------------------------------------- options and the odd cases
-- Vixen walks off before the attack lands (2026-12-21 live run); a pursue refused mid-fight; a trail gone cold
do
  local base = respond
  local walked, busy = false, false
  fresh(); sent, LOG = {}, ""; W.planet, W.room = "North Pole", V .. "Snowy Path"
  respond = function(c)
    if c == "kill vixen" and not walked then walked = true; say("Mechanoid Vixen leaves north."); say(xmas.WALKED); return end
    if c == "pursue comet" and not busy then busy = true; say(xmas.FIGHTING); return end
    base(c)
  end
  xmas.start("deer"); run(60)
  ok(count("pursue vixen") == 2 and count("kill vixen") == 2 and count("pursue comet") == 2 and has("kill rudolph"), "Vixen walks off: pursued again at once, then the rest")
  fresh(); sent, LOG = {}, ""; W.planet, W.room = "North Pole", V .. "Snowy Path"
  local gone = false
  respond = function(c)
    if c == "kill vixen" then gone = true; say(xmas.WALKED); return end
    if gone and c == "pursue vixen" then say("No one is around by that name."); W.deerAt = 5; return end
    base(c)
  end
  xmas.start("deer"); run(60)
  ok(count("kill vixen") == 1 and has("kill comet"), "Vixen walked off and no trail: on to the next one")
  fresh(); sent, LOG = {}, ""
  respond = function(c) if c == "kill grinch" then say(xmas.WALKED); return end base(c) end
  xmas.start("grinch"); run(200)
  ok(count("kill grinch") == 11 and LOG:find("keeps walking off", 1, true) and not xmas._run().active, "never there: gives up after 10 chases")
  respond = base
  xmas.stop(true); xmas.set.giftAt = nil
  xmas.line("Roshi Clause gives you A beautifully wrapped christmas present.")
  ok(xmas.set.giftAt ~= nil, "a present collected by hand counts")
  xmas.set.giftAt = nil
end

-- Robot Santa can't be reached or won't die: still on to Grinch Piccolo
do
  local base = respond
  fresh(); sent, LOG = {}, ""
  respond = function(c) if c == "pursue santa" then return end base(c) end
  xmas.start("robot"); run(400)
  ok(LOG:find("leaving Robot Santa", 1, true) and has("kill grinch") and LOG:find("Christmas done", 1, true), "stuck on the way to Robot Santa: on to Grinch Piccolo")
  fresh(); sent, LOG = {}, ""
  respond = function(c) if c == "kill santa" then say("[Target: Robot Santa] [Rage: 0%]"); return end base(c) end
  xmas.start("robot"); run(2400)
  ok(LOG:find("leaving Robot Santa", 1, true) and has("kill grinch") and LOG:find("Christmas done", 1, true), "Robot Santa's fight drags on: on to Grinch Piccolo")
  respond = base
end

-- nothing optional: no gift, no Santa, no reindeer; the ticket comes out of a bag
fresh(); sent, LOG = {}, ""
W.ticket, W.bagTicket = false, true
xmas.command("set", "gift off"); xmas.command("set", "santa off"); xmas.command("set", "deer off"); xmas.command("set", "bag cabinet")
xmas.start(); run(900)
s = table.concat(sent, "|")
ok(not has("pursue roshi clause") and not has("pursue jingle") and not has("pursue dasher") and not has("pursue santa"), "gift, Santa and reindeer off: none of them")
ok(s:find("inventory|get polar cabinet|recall", 1, true) and s:find("pursue conductor|give polar conductor|board", 1, true), "not in the inventory: out of the bag first, then given")
ok(LOG:find("Grinch Piccolo is beaten", 1, true) and not LOG:find("Robot Santa too", 1, true), "still beats Grinch Piccolo")
xmas.command("set", "gift on"); xmas.command("set", "santa on"); xmas.command("set", "deer on"); xmas.command("set", "bag none")

-- no ticket anywhere: says where to get one
fresh(); sent, LOG = {}, ""; W.ticket = false; W.gift = false
xmas.start(); run(120)
ok(LOG:find("already gave you today's present, the next one in 8h 13m", 1, true), "Roshi says too soon: says when the next one is")
ok(has("inventory") and LOG:find("No Ticket to the Polar Express in your inventory. Roshi Clause already gave you", 1, true) and not has("pursue conductor"), "no ticket in the inventory: stops and says so")
ok(xmas.set.giftAt and math.abs(xmas.set.giftAt + 24 * 3600 - 493 * 60 - getEpoch()) < 5, "remembers when the next present is due")

-- present collected within 24 hours: no Roshi, the ticket from the inventory
fresh(); sent, LOG = {}, ""; W.ticket = true; W.tickets = 2
xmas.set.giftAt = getEpoch() - 3600
xmas.start(); run(60)
ok(not has("pursue roshi clause") and LOG:find("already collected, the next one in 23h 00m", 1, true), "present collected an hour ago: Roshi skipped")
ok(sent[1] == "look" and sent[2] == "inventory" and has("pursue conductor") and has("give polar conductor"), "  the ticket found in the inventory ( 2), on to the Conductor")
xmas.stop(true)

-- present collected, no ticket either: says so before going anywhere
fresh(); sent, LOG = {}, ""; W.ticket = false
xmas.set.giftAt = getEpoch() - 600
xmas.start(); run(60)
ok(#sent == 2 and sent[2] == "inventory" and LOG:find("No Ticket to the Polar Express in your inventory. Roshi Clause's present is already collected, the next one in 23h 50m", 1, true), "present collected and no ticket: stops and says so")

-- a game that's behind (queued attacks): the list and the bag answer late (27 and 28 December 2026 logs)
do
  local plain = respond
  fresh(); sent, LOG = {}, ""; W.ticket = true
  xmas.set.giftAt = getEpoch() - 600
  respond = function(c) if c ~= "inventory" and c ~= "" then plain(c) end end
  xmas.start("ticket"); run(25)
  ok(not LOG:find("No Ticket", 1, true) and count("inventory") == 1, "inventory 25 s late: still waiting")
  respond = plain; plain("inventory"); run(30)
  ok(has("give polar conductor"), "  the ticket on it is found")
  xmas.stop(true)
  fresh(); sent, LOG = {}, ""; W.ticket = true
  respond = function(c) if c ~= "inventory" and c ~= "" then plain(c) end end
  xmas.start("ticket"); run(90)
  ok(LOG:find("The game never showed your inventory", 1, true) and not LOG:find("No Ticket", 1, true), "no inventory at all: says that, not `no ticket`")
  xmas.stop(true)
  fresh(); sent, LOG = {}, ""; W.ticket, W.bagTicket = false, true
  xmas.command("set", "bag cabinet")
  respond = function(c) if c ~= "get polar cabinet" then plain(c) end end
  xmas.start("ticket"); run(20)
  ok(has("get polar cabinet") and not LOG:find("No Ticket", 1, true), "the bag 20 s late: still waiting")
  respond = plain; plain("get polar cabinet"); run(30)
  ok(has("give polar conductor"), "  its ticket goes to the Conductor")
  xmas.stop(true); xmas.command("set", "bag none")
end

-- a present collected in the whole-event run: remembered
fresh(); sent, LOG = {}, ""
xmas.start(); run(60)
ok(has("pursue roshi clause") and xmas.set.giftAt and getEpoch() - xmas.set.giftAt < 120, "new present: when is remembered")
xmas.stop(true)

-- someone else's train is waiting (its call not seen): stop, don't ride their North Pole
fresh(); sent, LOG = {}, ""; W.ticket = true; W.trainUp = true
xmas.start("ticket"); run(30)
ok(has("pursue conductor") and not has("board") and not has("give polar conductor") and not xmas._run().active
  and LOG:find("Someone else's Polar Express is running", 1, true), "someone else's train waiting: stops, keeps the ticket")
xmas.stop(true)

-- their call heard while idle: stops before going anywhere, says how long it has left
fresh(); sent, LOG = {}, ""
now = now + 100
xmas.line("[Quest: Conductor] Alllllll Aboard!!! The Polar Express will be shuttling passengers for the next 60")
now = now + 600
xmas.start("ticket"); run(30)
ok(not has("pursue conductor") and not has("recall") and LOG:find("about 50 min left", 1, true), "someone else's call heard: stops before travelling (50 min left)")
xmas.stop(true)
-- their train leaves: on with ours
xmas.line("[Quest: Conductor] Thats it folks, The Polar Express is leaving the station, you don't have to go ")
sent, LOG = {}, ""
xmas.start("ticket"); run(30)
ok(has("give polar conductor") and has("board") and xmas.set.trainMine == true, "their train gone: ours called, and known to be ours")
xmas.stop(true)
-- ours is still waiting later (xmas from ticket again): boards it
sent, LOG = {}, ""; W.planet = nil; W.room = "Galactic Federation HeadQuarters"; W.ticket = true
xmas.start("ticket"); run(30)
ok(has("board") and not has("give polar conductor"), "our own train still waiting: boards it, keeps the ticket")
xmas.stop(true)
-- an hour later the call is stale
now = now + 3700
ok(not xmas._run().active, "  (idle)")

-- xmas set join on: ride along on someone else's train
fresh(); sent, LOG = {}, ""; W.ticket = true; W.trainUp = true
xmas.command("set", "join on")
xmas.start("ticket"); run(30)
ok(has("board") and not has("give polar conductor"), "join on: boards someone else's train without a ticket")
xmas.stop(true); xmas.command("set", "join off")

-- the real Candy Cane Lane: the map says where you are, the shortest way and the present in one go
local TOLANE = "west|west|north|north|north|east|north|east|east|north|north|north|north|north|west|west|west|north|up|north|north|west|west|west|west|west"
local INLANE = "south|west|west|west|west|north|north|north|north|east|east|east|south|south|west|west|north|get present"
local function lanePresents(setup)
  fresh(); sent, LOG = {}, ""; W.room = V .. "Hot Chocolate Peak"; W.real = true
  setup()
  xmas.start("presents"); run(400)
  xmas.stop(true)
  return table.concat(sent, "|")
end
local s1 = lanePresents(function() end)
ok(W.got.lane and s1:find("get present|south|west|south|" .. TOLANE .. "|" .. INLANE .. "|pursue bulma", 1, true),
  "Office to Candy Cane Lane (a floor up) and its present: the direct way, nothing searched or tracked")
s1 = lanePresents(function() W.noMap = true end)
ok(W.got.lane and s1:find(TOLANE .. "|" .. INLANE, 1, true), "a client that draws no map: the same direct way")
s1 = lanePresents(function() W.presentAt = "0,3" end)
ok(W.got.lane and LOG:find("wasn't where the map says", 1, true), "present somewhere else: searched for after the map's room")
-- one step of the route shut (the way north at 6,5): from Krillin again, by the exits, then the candy
s1 = lanePresents(function() W.closed = "north 6,5,0" end)
ok(LOG:find("again from Krillin", 1, true) and LOG:find("following the exits", 1, true) and s1:find("pursue candy", 1, true) and W.got.lane,
  "no way through: Krillin, the exits, then tracks the candy")
-- the exits alone find it from Krillin's door (they never went up: 'no way found in 60 moves')
do
  local keep = xmas.ROUTE.krillin
  local keepOffice = xmas.ROUTE.office
  xmas.ROUTE.krillin, xmas.ROUTE.office = "e", "e"
  s1 = lanePresents(function() end)
  xmas.ROUTE.krillin, xmas.ROUTE.office = keep, keepOffice
  ok(W.got.lane and LOG:find("following the exits", 1, true) and not s1:find("pursue candy", 1, true), "following the exits finds the lane too, up the stairs")
end
-- a rival in the middle of the walk: after the fight we could be anywhere, so again from Krillin
do
  local base, jumped = respond, false
  respond = function(c)
    if c == "up" and not jumped and W.at then jumped = true; base(c); say("Tavon the Human flies out of nowhere and attacks you!"); return end
    if c == "kill tavon" then say("Tavon the Human is dead!  R.I.P."); return end
    base(c)
  end
  s1 = lanePresents(function() end)
  respond = base
  ok(jumped and W.got.lane and LOG:find("attacked on the way): again from Krillin", 1, true), "a rival on the way to the lane: fought, then again from Krillin")
end
W.real, W.noMap, W.presentAt, W.laneStart = nil, nil, nil, nil

-- `xmas from presents` away from the North Pole (2026-12-20: started at the GFHQ, pursue lookout
-- found a quarry gang lookout): the train first, then the Summit on foot from Gohan
fresh(); sent, LOG = {}, ""; W.real = true
xmas.start("presents"); run(400)
local s0 = table.concat(sent, "|")
ok(LOG:find("Not at the North Pole", 1, true) and s0:find("give polar conductor|board", 1, true) and not s0:find("finalk moon", 1, true),
  "from presents, not at the North Pole: takes the train, skips the moon")
ok(s0:find("board|down|pursue gohan|west|west|up|north|north|north|east|up|east|east|east|east|east|up|east|east|up|look|get present", 1, true) and not s0:find("pursue lookout", 1, true) and W.got.summit,
  "  walks to the Summit from Gohan (no pursue lookout) and gets its present")
ok(W.got.office and W.got.lane and W.guards == 0, "  then the other two, Bulma and the guards")
xmas.stop(true)

-- `xmas from lookout` with Piccolo's lookout dead: pursue finds a quarry lookout, so walk up to the Peak
fresh(); sent, LOG = {}, ""; W.planet = "North Pole"; W.room = V .. "Snowy Path"; W.exitsNow = { north = V .. "Snowy Path" }; W.lookoutDead = true
xmas.start("lookout"); run(300)
s0 = table.concat(sent, "|")
ok(LOG:find("isn't on the Hot Chocolate Peak", 1, true) and s0:find("pursue gohan", 1, true) and s0:find("|up|", 1, true)
  and not s0:find("kill lookout", 1, true) and LOG:find("No snowman lookout on the Hot Chocolate Peak", 1, true),
  "from lookout, Piccolo's already dead: no quarry lookout fight, walks up to check, on to the presents")
ok(W.got.summit and W.got.office and W.got.lane, "  and the presents after")
xmas.stop(true)

-- already at the North Pole: no train
fresh(); sent, LOG = {}, ""; W.planet = "North Pole"; W.room = V .. "Snowy Path"; W.exitsNow = { north = V .. "Snowy Path" }
xmas.start("presents"); run(60)
s0 = table.concat(sent, "|")
ok(s0:find("^look|down|pursue gohan") and not s0:find("conductor", 1, true), "from presents at the North Pole: straight to the Summit, no train")
xmas.stop(true)
W.real = nil

-- Bulma has 2 of 3 (the lane's was missed): back for it, then Bulma again
fresh(); sent, LOG = {}, ""; W.room = V .. "Workshop Office"; W.real = true
W.got.summit, W.got.office, W.presents = true, true, 2
xmas.start("bulma"); run(300)
local s = table.concat(sent, "|")
ok(LOG:find("Bulma has 2 of 3", 1, true) and W.got.lane and W.handed == 3 and s:find("pursue bulma|north|north|north|north|east|east|east|north|east|north", 1, true) and select(2, s:gsub("pursue bulma", "")) == 2,
  "Bulma has 2 of 3: fetches the lane's present and hands it in")
ok(LOG:find("Bulma has all of Santa's presents", 1, true) and W.guards == 0, "  then on to the snowman guards")
xmas.stop(true)
W.real, W.noCandy = nil, nil

-- the first two handed in earlier (walked past her): she takes nothing, but says how many are back
fresh(); sent, LOG = {}, ""; W.room = V .. "Workshop Office"; W.real = true
W.got.summit, W.got.office, W.presents, W.handed = true, true, 2, 2
xmas.start("bulma"); run(300)
s = table.concat(sent, "|")
ok(not LOG:find("didn't take the presents", 1, true) and LOG:find("Bulma has 2 of 3", 1, true) and W.got.lane and W.handed == 3 and W.guards == 0,
  "Bulma took two earlier: goes for the third instead of stopping")
xmas.stop(true)
W.real = nil

-- a moon that's already broken
fresh(); sent, LOG = {}, ""; W.moon = 0; W.room = V .. "Snowy Path"
xmas.start("moon"); run(60)
ok(count("finalk moon") == 3 and LOG:find("No hit on the Winter Moon", 1, true) and has("pursue lookout"), "moon already broken: 3 tries, then on to the lookout")
xmas.stop(true)

-- 2026-12-21, Vorricer: all presents handed in by hand, the snowmen next. xmas went for the presents, then
-- (from the start again, by train) at a moon that's gone. The people there say which step it is.
local SNOWMEN = "Gohan says to you, 'Thank you for stopping me. Piccolo's snowmen are out at the door of the Toy "
local function atSnowmen(down)
  fresh(); sent, LOG = {}, ""; W.real = true; W.planet = "North Pole"; W.room = V .. "Snowy Path"; W.exitsNow = { north = V .. "Snowy Path" }
  W.got = { summit = true, office = true, lane = true }; W.presents, W.handed, W.moon, W.lookoutDead = 3, 3, 0, true
  W.guards = 4 - (down or 0)
end
local modelled = respond
respond = function(c)
  if W.speak and (c == "pursue gohan" or c == "pursue bulma") then
    say(SNOWMEN); say("Workshop. Kill them with Krillin and Vegeta. 0 of 4 are down.'")
  elseif W.speak and c == "pursue krillin" and W.guards > 0 then
    say("Vegeta says to you, 'Piccolo's snowmen think they can stand against the prince of all Saiyans. Kill ")
    say("them, all four. " .. (4 - W.guards) .. " of 4 are down.'")
  end
  if c == "finalk moon" and W.speak then return say("There is nothing left of the Winter Moon to hit. It returns with the next Polar Express.") end
  modelled(c)
  if c == "board" and W.speak then say("Bulma says, 'Welcome to the North Pole! Piccolo's snowmen are at the Toy Workshop door, and Krillin ") end
end
atSnowmen(); W.speak = true
xmas.start("presents"); run(60)
local v = table.concat(sent, "|")
ok(v:find("look|down|pursue gohan|pursue krillin|kill snowman", 1, true) and W.guards == 0, "from presents, all handed in: Gohan says snowmen, straight there")
atSnowmen(); W.speak = true
xmas.start("bulma"); run(60)
ok(table.concat(sent, "|"):find("look|pursue bulma|pursue krillin|kill snowman", 1, true), "from bulma, all handed in: on to the snowmen")
atSnowmen(2); W.speak = true
xmas.start(); run(60)
v = table.concat(sent, "|")
ok(v:find("^look|pursue bulma|pursue krillin|kill snowman|kill snowman|") and count("kill snowman") == 2 and not has("inventory") and not has("finalk moon"),
  "no stage, at the North Pole: asks Bulma, on from the snowmen (2 of 4 down already: 2 more)")
xmas.stop(true)
atSnowmen(); W.speak = true; W.planet = nil; W.room = "Galactic Federation HeadQuarters"; W.trainUp = true
xmas.set.trainAt, xmas.set.trainMine, xmas.set.giftAt = getEpoch() - 600, true, getEpoch() - 600
xmas.start(); run(120)
v = table.concat(sent, "|")
ok(v:find("|board|pursue krillin|kill snowman", 1, true) and not has("finalk moon") and not has("pursue lookout"), "no stage, back on our own train: Bulma's welcome says snowmen, no moon, no lookout")
xmas.stop(true)
atSnowmen(); W.speak = true
xmas.start("moon"); xmas._run().quest = nil; run(6)
ok(count("finalk moon") == 1 and LOG:find("The Winter Moon is gone already", 1, true), "a moon that's gone: one shot, then on")
xmas.stop(true)
xmas.start("snowmen")
for _, q in ipairs({
  { "Bulma says, 'Welcome to the North Pole! Piccolo's Winter Moon has to go first: fire your strongest ", "moon" },
  { "everyone. He left a snowman lookout on the Hot Chocolate Peak: go west from here into Hot Chocolate ", "lookout" },
  { "Bulma says, 'Welcome to the North Pole! Santa's stolen presents are out in the village. Ask me about ", "presents" },
  { "very end of Candy Cane Lane. Get them and bring them to me. 2 of 3 are back.'", "presents" },
  { "Krillin says to you, 'Goku found Piccolo in the Stall at the top of the Reindeer Run: east from the ", "corner" },
  { "Gohan says to you, 'Piccolo is sitting on Santa's sack in the wilds northwest of Roshi Island on Earth. ", "grinch" },
  { "[OOC: Someone] Piccolo's snowmen are hard", "grinch" },
}) do xmas.line(q[1]); assert(xmas._run().quest == q[2], q[1]) end
ok(true, "every step's line from the logs is understood; chat isn't")
xmas.stop(true)
respond = modelled; W.speak, W.real = nil, nil

-- a custom moon attack
xmas.command("set", "moon kamehameha moon")
ok(S.moon == "kamehameha moon", "xmas set moon")
xmas.command("set", "moon finalk moon")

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

-- the other rival line, on the way to Grinch Piccolo (2026-12-20 live run)
fresh(); sent, LOG = {}, ""; jumped = false
respond = function(c)
  if c == "pursue grinch" and not jumped then
    jumped = true
    say("You begin tracking Grinch Piccolo's ki..."); say("a grassy field")
    say("The sky splits open as Tavon the Human crashes down upon you, wreathed in a blazing aura!")
    say("This is no ordinary rival."); say("You are attacked and lose the trail!"); say("[Target: Tavon the Human] [Rage: 5%]")
    return
  end
  if c == "kill tavon" then say("Tavon the Human is dead!  R.I.P."); return end
  base(c)
end
xmas.start("grinch"); run(120)
respond = base
ok(has("kill tavon") and count("pursue grinch") == 2 and has("kill grinch") and LOG:find("Rival: Tavon the Human", 1, true), "a rival from the sky on the way to Grinch: fought, then pursue grinch again")
xmas.stop(true)

-- jumped with no rival line we know (another package fights it): pursue again once it's dead
fresh(); sent, LOG = {}, ""; jumped = false
respond = function(c)
  if c == "pursue grinch" and not jumped then
    jumped = true
    say("You begin tracking Grinch Piccolo's ki..."); say("Something strange happens."); say("You are attacked and lose the trail!")
    tempTimer(20, function() say("Odd Thing is dead!  R.I.P.") end)
    return
  end
  base(c)
end
xmas.start("grinch"); run(120)
respond = base
ok(count("pursue grinch") == 2 and has("kill grinch") and LOG:find("Attacked on the way to grinch", 1, true), "jumped, rival unknown: waits for the kill, then pursue grinch again")
xmas.stop(true)

-- reinstalled mid-run: the old copy's pursue timer doesn't stop the new run (2026-12-20 live run)
fresh(); sent, LOG = {}, ""
respond = function(c) if c == "pursue grinch" then say("You begin tracking Grinch Piccolo's ki...") return end base(c) end
xmas.start("grinch"); run(30)            -- stuck on the pursue: its 300 s timer is running
respond = base
ok(whole, "the moves of a walk go out together")
dofile("packages/ChristmasQuest/src/ChristmasQuest.lua")
fresh(); sent, LOG = {}, ""
respond = function(c)
  if c == "kill grinch" then say("[Target: Grinch Piccolo] [Rage: 5%]") return end   -- a long fight
  base(c)
end
xmas.start("grinch"); run(400)
respond = base
ok(not LOG:find("Timed out waiting for grinch", 1, true) and xmas._run().active and xmas._run().fight, "reinstalled mid-run: the old timer is gone, the new fight goes on")
xmas.stop(true)

-- killed by Grinch Piccolo: heal in the Afterlife, then back to him
do
  local plain, P = respond, nil
  local function prompt() say("[Pl: 206,132,943,370 " .. P.shown .. "% | Ki: 50% | Fatigue: 50%] [SP] [FLY][1/64214x G]"); P.shown = P.pl end
  local function heal(n) P.pl = math.min(100, P.pl + n); prompt() end   -- this prompt still shows the old %
  local function setup(o)
    fresh(); sent, LOG = {}, ""
    P = o; P.pl, P.shown, P.kills = 100, 100, 0
    respond = function(c)
      if c == "kill grinch" then
        if P.dead then return say(xmas.WALKED) end
        if P.kills < P.lives then
          P.kills = P.kills + 1; P.dead, P.pl, P.shown = true, 3, 3; W.planet = nil
          say("[Target: Grinch Piccolo] [Rage: 5%]"); say(" Grinch Piccolo killed Vorricer!"); say(xmas.DIED); say("Gateway to the Afterlife")
          return prompt()
        end
        return say("Grinch Piccolo is dead!  R.I.P.")
      end
      if c == "recall" then P.dead = false; P.left = P.pl end
      if c == "look" and P.dead then say("Gateway to the Afterlife"); if not P.noPrompt then if P.regen then P.pl = P.pl + P.regen; P.shown = P.pl end; prompt() end; return end
      if c == "swallow senzu" then
        if P.senzu == "wait" then return say("You can not swallow a senzu bean again for 2 minutes.") end
        if P.senzu then P.senzu = "wait"; say("You pluck the bean from Korin's Sacred Sprout and swallow it."); return heal(50) end
        return say("You don't seem to have a senzu.")
      end
      if c:find("^swallow ") then
        if c ~= "swallow cig medicine" or (P.cigs or 0) <= 0 then return say("You don't seem to have a vitamin.") end
        P.cigs = P.cigs - 1
        say("You get Rum soaked Cigarettes from Medicine Cabinet."); say("You swallow Rum soaked Cigarettes.")
        say("You feel healthier after eating Rum soaked Cigarettes. [79,474,637,209]"); return heal(20)
      end
      plain(c)
    end
  end
  ok(xmas.set.deaths == 3 and xmas.set.vitamin == "vitamin", "a death at Grinch: 3 comebacks by default")
  xmas.command("set", "vitamin vitamin, cig medicine")
  setup({ lives = 1, senzu = true, cigs = 9 })
  xmas.start("grinch"); run(200)
  ok(count("swallow senzu") >= 1 and count("swallow cig medicine") == 2 and P.left == 93, "  a senzu first, then vitamins up to 90%, not one too many")
  ok(count("swallow vitamin") == 1, "  a vitamin you don't have is asked for once")
  ok(count("kill grinch") == 2 and count("enter vortex") == 2 and LOG:find("Christmas done", 1, true), "  then back to Earth and Grinch Piccolo beaten")
  setup({ lives = 1, senzu = "wait", cigs = 9 })
  xmas.start("grinch"); run(200)
  ok(count("swallow senzu") == 1 and count("swallow cig medicine") == 5 and LOG:find("Christmas done", 1, true), "  senzu on cooldown: straight to the vitamins")
  setup({ lives = 1, regen = 7 })
  xmas.start("grinch"); run(600)
  ok(LOG:find("resting until 90%", 1, true) and P.left >= 90 and LOG:find("Christmas done", 1, true), "  nothing to swallow: rests, then goes back")
  setup({ lives = 1 })
  xmas.start("grinch"); run(900)
  ok(LOG:find("Out of vitamins and still at 3%", 1, true) and count("recall") == 1 and not xmas._run().active, "  never recovers: stops in the Afterlife")
  setup({ lives = 1, cigs = 9, noPrompt = true })
  xmas.start("grinch"); run(200)
  ok(count("swallow cig medicine") == 3 and LOG:find("Christmas done", 1, true), "  no % to read: three vitamins and back")
  setup({ lives = 99, cigs = 99 })
  xmas.start("grinch"); run(900)
  ok(P.kills == 4 and LOG:find("Killed at Grinch Piccolo 4 times", 1, true) and not xmas._run().active, "  after 3 comebacks it stops")
  xmas.command("set", "deaths 0"); setup({ lives = 99, cigs = 99 })
  xmas.start("grinch"); run(200)
  ok(P.kills == 1 and count("swallow senzu") == 0 and not xmas._run().active, "  deaths 0: stops at the first")
  xmas.command("set", "deaths lots"); ok(xmas.set.deaths == 0, "  deaths takes a number")
  xmas.command("set", "deaths 3"); xmas.command("set", "vitamin vitamin")
  setup({ lives = 0 }); local before = respond
  respond = function(c) if c == "pursue grinch" and not P.jumped then P.jumped = true; W.planet = nil; P.dead, P.pl, P.shown = true, 95, 95
    say("Rivalo flies out of nowhere and attacks you!"); say(xmas.DIED); return end before(c) end
  xmas.start("grinch"); run(200)
  ok(LOG:find("Christmas done", 1, true), "  killed by a rival on the way: back too")
  xmas.stop(true); respond = plain
end

-- the pager on: the ticket on the inventory's second page
do
  local plain, seen = respond, nil
  respond, seen = dofile("tests/paged_model.lua")(plain, inbox, { inventory = true })
  fresh(); sent, LOG = {}, ""
  xmas.set.giftAt = getEpoch() - 3600
  xmas.start(); run(60)
  ok(seen.paged == 1 and seen.refused == 0 and has("give polar conductor"), "pager on: the ticket on page 2 is found, on to the Conductor")
  xmas.stop(true)
  -- a rival in the middle of the list: fought first, then the inventory is read again
  fresh(); sent, LOG = {}, ""
  xmas.set.giftAt = getEpoch() - 3600
  respond = function(c) if c == "inventory" and W.first == nil then W.first = true; say("Rivalo flies out of nowhere and attacks you!"); return end; plain(c) end
  xmas.start(); run(20)
  ok(count("inventory") == 1 and count("") == 0 and has("kill rivalo"), "a rival during the list: the list is dropped")
  say("Rivalo is dead!  R.I.P."); run(60)
  ok(count("inventory") == 2 and has("give polar conductor"), "  and read again once the rival is dead")
  xmas.stop(true); respond = plain
end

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
