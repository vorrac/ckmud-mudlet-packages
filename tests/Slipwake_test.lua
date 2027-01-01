-- Slipwake: the map, walking, flying in and the training deck's four jobs. Run from the repo root:
-- lua tests/Slipwake_test.lua
-- Dace's lines are the game's own (1 January 2027 log); the reminders for the gasket and the lens are made up.
local now, id, timers, inbox, sent = 0, 0, {}, {}, {}
local respond
function send(c) sent[#sent + 1] = c; if respond then respond(c) end end
function cecho(s) LOG = (LOG or "") .. s end
function tempTimer(d, f) id = id + 1; timers[id] = { at = now + d, f = f }; return id end
function killTimer(i) if i then timers[i] = nil end end
MSDP = { Player = { name = "Tester" } }
local function say(...) for _, l in ipairs({ ... }) do inbox[#inbox + 1] = l end end
local function pump() while #inbox > 0 do slip.line(table.remove(inbox, 1)) end end
local function run(secs)
  pump()
  for _ = 1, secs * 2 do
    now = now + 0.5
    local due = {}
    for i, t in pairs(timers) do if t.at <= now then due[#due + 1] = i end end
    table.sort(due)
    for _, i in ipairs(due) do local t = timers[i]; if t then timers[i] = nil; t.f(); pump() end end
    worldTurn(now); pump()
  end
end
-- what the game does by itself, in its own time
function worldTurn(t)
  local due = {}
  for i, w in pairs(WORLD or {}) do if w.at <= t then due[#due + 1] = { w.at, i } end end
  table.sort(due, function(a, b) return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]) end)
  for _, d in ipairs(due) do local w = WORLD[d[2]]; WORLD[d[2]] = nil; w.f() end
end
local function ok(c, what) assert(c, what); print("OK  " .. what) end
local function count(s) local n = 0 for _, c in ipairs(sent) do if c == s then n = n + 1 end end return n end
local function logged(s) return (LOG or ""):find(s, 1, true) ~= nil end
dofile("packages/Slipwake/src/Map.lua")
dofile("tools/shared/CKMudWalk.lua")
dofile("packages/Slipwake/src/Slipwake.lua")
-- how many moves went out without a line from the game in between
local inARow, together = 0, 0
do
  local send0, line0 = send, slip.line
  function send(c)
    inARow = (#c == 1 or c == "north" or c == "south" or c == "east" or c == "west" or c == "up" or c == "down") and inARow + 1 or 0
    together = math.max(together, inARow)
    return send0(c)
  end
  function slip.line(l) inARow = 0; return line0(l) end
end
local G = slip
local function setMember(v) G.members[G.me()] = v end      -- the phone client has its own name for everybody
local function isMember() return G.members[G.me()] end
ok(G.attack == "kill" and G.travel == "crecall;leave", "defaults: kill, crecall and leave")

-- ---------------------------------------------------------------- the map
local BACK = { n = "s", s = "n", e = "w", w = "e", u = "d", d = "u" }
local rooms = 0
for r, ex in pairs(G.MAP) do
  rooms = rooms + 1
  for d, t in pairs(ex) do assert(G.MAP[t] and G.MAP[t][BACK[d]] == r, r .. " " .. d .. " -> " .. t .. " has no way back") end
end
ok(rooms > 380, rooms .. " rooms, every exit leads back")
setMember(true)
for _, p in ipairs(G.PLACES) do
  assert(G.MAP[p[2]], "no such room: " .. p[2])
  assert(p[2] == "Slipwake Landing Pad" or G.path("Slipwake Landing Pad", p[2]), "no way to " .. p[2])
end
ok(true, "every named place exists and can be walked to from the pad")
local function cmds(a, b) local t = {} for _, s in ipairs(G.path(a, b) or {}) do t[#t + 1] = s[1] end return table.concat(t, " ") end
ok(cmds("Deck Gate", "Deck Express Lift") == "n press button", "members take the express lift")
setMember(nil)
ok(not cmds("Deck Gate", "Deck Express Lift"):find("button") and cmds("Deck Gate", "Deck Express Lift") ~= "", "others walk round")
ok(not G.path("Deck Gate", "Med Bay") and G.path("Undermarket, Market Cross", "Reactor Heart"), "the deck is shut to others, Oss's level is the gate's business")
ok(G.find("Corle") == "Customs Safehouse" and G.find("rapids") == "Meltwater Run, Rapids", "places by name, rooms by part of theirs")
local r, hits = G.find("undermarket"); ok(r == nil and #hits > 3, "more than one room: none is picked")

-- ---------------------------------------------------------------- the customs side, Oss and the crate
-- Corle's jobs in order: her line (all from the 1 January 2027 log), and what has to be done for it
local W
local WARE = "Warehouse Row"
local CORLE = {
  { "Use copy at either location to get both weights.", { copy = "Lift Lobby, Manifest Rack" } },
  { "Use dig at the Slag Bins or sift at the Sorting Grates.", { dig = "Bulk Hold, Slag Bins" } },
  { "Carry the docket and match all three deliveries.", { match = { WARE, "Freight Apron", "Seized Cargo Bay" } } },
  { "You can still walk away. To join customs, say wire.", { ["say wire"] = "Customs Safehouse" } },
  { "Use record at each stop. Listen with replay wire.", { record = { "Private Booths", "Counting House Door", "Cargo Way, Weigh Station", "Bulk Hold, Cage Side" } } },
  { "At the Counting House Door, ring the bell to call Vosk.", { vosk = true } },
  { "The first job you do starts the six-minute clock.", { ["tag ship"] = "Ore Hauler Bay", ["jam winch"] = "Door Winch House", ["trip chute"] = "Bulk Hold, Gate Chute" }, 360 },
  { "Once you wedge or spike, finish the other in three minutes.", { ["wedge crane"] = "Dry Hold, Stacker Rails", ["spike lever"] = "Ore Lift Head" }, 180 },
  { "Once you shut the Chiller Units, you have two minutes.", { file = "Duty Clerk's Counter" } },
  { "At the Camp Lookout, blow the whistle to call Rook.", { rook = true } },
  { "Use seal at each drop. Seal at least two yourself.", { seal = { "Smugglers' Corner", "Namek drop", "Vegeta drop" } } },
  { "Entry can call Oss once per boss cycle across the station.", {} },
}
-- Ruel's jobs: his lines (1 January 2027 log), what he hands over, and what has to be done for it
local BROKER = "Tether Back Room"
local RUEL = {
  { { "Cassen Ruel the broker says, 'My buyer works out of Smugglers' Corner on Earth. Take the alley west ", "Cassen Ruel hands you a sealed ore crate." }, { ["deliver ore"] = "Smugglers' Corner" } },
  { { "ready to go, if I can get customs to stamp the manifest. Take this to Ostrander at Berth ", "Cassen Ruel hands you a berth manifest." }, { ["ask ostrander nets"] = "Berth Junction" } },
  { { "Ruel sends the stamped manifest down to the tug.", "Cassen Ruel hands you a parcel for Zenkonia." }, { ["deliver parcel"] = { "Zenkonia Spaceport", "Namek drop", "Zero Nexus - Spaceport" } } },
  { { "their pay going? Get me Marchbank's tally book from the Cargo Way Weigh Station. Buy it or catch him", "You can also fight Brack for the book." }, { ["ask marchbank initials"] = "Cargo Way, Weigh Station" } },
  { { "Cassen Ruel the broker says, 'I sign the cart slips. I've never signed Marchbank's book in my life.'", "For the customs lead, say customs at the Manifest Rack.", "Use pledge to join the ring." }, { pledge = BROKER } },
  { { "you. These forged clearances should get the whole crew through customs. Deliver them at Konaria ", "Cassen Ruel hands you a packet of forged papers." }, { ["deliver case"] = "Counting House Door" } },
  { { "Cassen Ruel the broker says, 'The Counting House got the Konack money. Five crews still owe us for ", "Cassen Ruel hands you a takings satchel." }, { ["deliver satchel"] = "Counting House Door" } },
  { { "their rifles. Look for the crates marked MACHINE PARTS in the Dry Hold. The buyer's in the ", "To hire the tug, pay hesper 250,000,000." }, { ["deliver crate"] = "Rebel Camp: Propagandist's Tent" } },
  { { "saw him at the meltwater sump below the Deep Shaft. Find out what the hell's got into him before you" }, { purse = true } },
  { { "Cassen Ruel the broker says, 'Found it in the sump, did you? All right. I'll put that down.'", "deliver this decoy at Earth Spaceport in Central City. I let it slip we had rifles headed there. I'd", "Cassen Ruel hands you a decoy crate." }, { ["deliver crate"] = "Earth Spaceport" } },
  { { "wants to know how much of Marchbank's book you read. He's afraid you'll tell the miners who took ", "Entry can call Oss once per boss cycle across the station." }, {} },
}
local function jobDone(list, n)
  for cmd, where in pairs(list[n][2]) do
    if type(where) == "table" then for _, at in ipairs(where) do if not W.did[cmd .. at] then return false end end
    elseif not W.did[cmd] then return false end
  end
  return n < #list
end
local function ruelSays()
  say("[OOC: Someone] anyone got a decoy, a satchel, a parcel or MACHINE PARTS?")
  if W.refused then return say("Cassen Ruel the broker says, 'Corle got her warrant for Oss. I won't hire the runner who helped her ", "get it.'", "Cassen Ruel the broker says, 'For new papers, see Penhallow behind the Stamp Shop.'") end
  if W.ring and jobDone(RUEL, W.ring) and not W.stingy then W.ring, W.did, W.have = W.ring + 1, {}, {} end
  if not W.ring then return say("To take the delivery, ask ruel work.") end
  if W.vague then return say("Cassen Ruel the broker says, 'You know what to do.'") end
  say((unpack or table.unpack)(RUEL[W.ring][1]))
end
-- the steps that only count after another one
local AFTER = { ["ask ostrander nets"] = "packet", ["deliver case"] = "coins", ["deliver satchel"] = "dues", ["ask marchbank initials"] = "book" }
local FRONTS = { ["Loft Corner Still"] = true, ["Trailing Bend, Pawn Window"] = true, ["Cold Hold, Ice Drums"] = true, ["Undermarket, Liquor Barrows"] = true, ["Noodle Counter"] = true }
local function ringStory(c)
  if not W.ring and not W.freshRing and not W.refused then return end
  W.have = W.have or {}
  local h, j = W.have, W.ring
  if c == "ask ruel work" and W.at == BROKER then
    if W.freshRing then W.freshRing, W.ring, W.did = nil, 1, {} end
    ruelSays(); return true
  elseif c == "ask ostrander favour" and j == 2 and W.at == "Berth Junction" then h.pay = true; say("Ostrander hands you a pay packet."); return true
  elseif c == "deliver packet" and h.pay and W.at == "Senpao Fish Market" then h.packet = true; say("The mender signs."); return true
  elseif c == "shovel" and j == 4 and W.at == "Upper Drift, Cart Wreck" then h.sack = true; return true
  elseif c == "weigh" and h.sack and W.at == "Cargo Way, Weigh Station" then h.caught = true; return true
  elseif c == "ask marchbank book" and h.caught then h.book = true; return true
  elseif c == "deliver papers" and j == 6 and W.at == "Konaria Prime Spaceport" then h.coins = true; say("You receive a sealed coin case."); return true
  elseif c == "collect dues" and j == 7 and FRONTS[W.at] then
    h["at" .. W.at] = true
    local n = 0; for k in pairs(FRONTS) do if h["at" .. k] then n = n + 1 end end
    h.dues = n == 5; return true
  elseif c == "shoulder crate" and j == 8 and W.at == "Dry Hold, Rifle Crates" then h.rifles = true; return true
  elseif c == "ask wick purse" and j == 9 and W.at == "Meltwater Sump" then h.met = true; return true
  elseif c == "ask hesper passage" and h.met and W.at == "Berth One" then h.chit = true; return true
  end
  local need = AFTER[c] or (c == "deliver crate" and j == 8 and "rifles") or nil
  if need and not h[need] then return end
  local where = j and RUEL[j][2][c]
  if type(where) == "table" then for _, at in ipairs(where) do if at == W.at then W.did[c .. at] = true; return true end end
  elseif where and where == W.at then W.did[c] = true; return true end
end
local function caseDone()
  for cmd, where in pairs(CORLE[W.case][2]) do
    if type(where) == "table" then for _, at in ipairs(where) do if not W.did[cmd .. at] then return false end end
    elseif not W.did[cmd] then return false end
  end
  return W.case < #CORLE
end
local function did(c)
  local j = W.case and CORLE[W.case]
  local where = j and j[2][c]
  if not where or where == true then return end
  if type(where) == "table" then
    for _, at in ipairs(where) do if at == W.at then W.did[c .. at] = true; say("Done: " .. c); return true end end
    return
  end
  if where ~= W.at then return end
  if c == "file" and not W.tape then return end
  if j[3] then W.clock = W.clock or now; if now - W.clock > j[3] then W.late = true; return end end
  W.did[c] = true
  say("Done: " .. c)
  return true
end
-- away from the rock: what `way` has to be, and the room it ends in
local PLANETS = {
  ["Withered Planet"] = { way = "land n", room = "Freight Apron" },
  ["Prison Planet"] = { way = "land n n n n e e s", room = "Seized Cargo Bay", way2 = "land n n n n n n n n u n", room2 = "Duty Clerk's Counter" },
  ["Galactic Patrol Station"] = { way = "enter n n d n n w", room = "Interview Room" },
  ["West Capital"] = { way = "enter w s s w s s s e", room = WARE, way2 = "enter w w w d w w w w w w", room2 = "Smugglers' Corner" },
  ["Guru's Compound"] = { way = "enter n e e n n e e e e e", room = "Namek drop" },
  ["Senpao Village"] = { way = "enter w w w w w w", room = "Senpao Fish Market" },
  ["City of Zero Nexus"] = { way = "enter n n n w", room = "Zero Nexus - Spaceport" },
  ["Konaria Prime"] = { way = "enter s s", room = "Konaria Prime Spaceport" },
  ["Rebel Camp"] = { way = "enter n n w w s w", room = "Rebel Camp: Propagandist's Tent" },
  ["Central Capital"] = { way = "enter n" .. (" e"):rep(9) .. (" n"):rep(8) .. (" w"):rep(7) .. " s s", room = "Earth Spaceport" },
  ["Derelict City of Plantopolis"] = { way = "enter s s s s s w w w s s s s s s s s s", room = "Vegeta drop" },
}
local SKY = { [2] = "Planet Earth", [4] = "Planet Vegeta", [6] = "Planet Iceria", [8] = "Planet Konats", [9] = "Planet Namek", [10] = "Galactic Patrol Station", [12] = "Prison Planet", [13] = "Withered Planet" }
local GROUND = { ["Planet Earth"] = { [13] = "Central Capital", [21] = "West Capital" }, ["Planet Namek"] = { [9] = "Guru's Compound", [14] = "Senpao Village" },
  ["Planet Vegeta"] = { [8] = "Rebel Camp", [10] = "Derelict City of Plantopolis" }, ["Planet Iceria"] = { [5] = "City of Zero Nexus" }, ["Planet Konats"] = { [5] = "Konaria Prime" } }
local BOSS = { vosk = { "Ledra Vosk the tally master", "Counting House" }, rook = { "Tamsin Rook the tunnel boss", "Tunnel Boss's Den" },
  tavish = { "Sorne Tavish the lieutenant", "Lieutenant's Office" }, oss = { "Malgrave Oss", "Reactor Heart" }, ysra = { "Ysra Ondrel", "Seizure Cage, Back Corner" } }
local function later(secs, f) id = id + 1; local i = "w" .. id; WORLD[i] = { at = now + secs, f = f } end
WORLD = {}
local show
local function story(c)
  if c == "say evidence" and W.at == "Customs Safehouse" and W.case then
    if caseDone() and not W.stingy then W.case, W.did, W.clock = W.case + 1, {}, nil end
    say("You say, 'evidence'", CORLE[W.case][1]); return true
  elseif c == "say case" and W.at == "Customs Safehouse" and W.fresh then
    W.fresh, W.case, W.did = nil, 1, {}
    say("You say, 'case'", CORLE[1][1]); return true
  elseif c == "ring" and W.at == "Counting House Door" then
    if now < (W.ringAt or 0) then return true end
    W.ringAt, W.up.vosk = now + 1200, true
    say("The grille slides open. Vosk beckons from the east.", "You cannot call again for 20 minutes, even if you leave."); return true
  elseif c == "blow whistle" and W.at == "Camp Lookout" then
    W.up.rook = true
    say("An answering whistle comes from Rook's den past the camp."); return true
  elseif c == "shut chillers" and W.at == "Cold Hold, Chiller Units" then W.shut = now; say("The chillers stop."); return true
  elseif c == "cut alarm" and W.at == "Cold Hold Gate" and W.shut then W.cut = true; say("You cut it."); return true
  elseif c == "override" and W.at == "Cold Hold, Cryo Racks" and W.cut and now - W.shut < 120 then
    W.banks = (W.banks or 0) + 1; say("Bank " .. W.banks .. " of 3 unlocks."); return true
  elseif c == "signal tug" and W.at == "Berth Two" and W.banks == 3 then W.tug = true; say("Three flashes"); return true
  elseif c == "interview" and W.at == "Interview Room" and W.tug then W.spoke = true; say("For a message home, use interview message here before filing."); return true
  elseif c == "interview message" and W.at == "Interview Room" and W.spoke then W.message = true; say("You tuck a copy of the tape into the book."); return true
  elseif c == "replay message" and W.at == WARE and W.message then W.tape = true; say("One truck has Leta's picture"); return true
  elseif c == "use manifest" and W.at == "Terminal Room" and W.manifest then
    W.manifest = nil
    if W.called then return true end
    W.up.oss = true
    say("The reader bites through the red wax.", "Oss is in the Reactor Heart. Get there quickly."); return true
  elseif c == "dial notes" then
    if W.at ~= "Seizure Cage, Back Corner" then return true end
    if W.slot then say("The seizure report lists cage slot 32.") end
    if W.serial then say("The serial number on the receipt ends in 59.") end
    if W.beats then say("At the pool you counted 55 beats before each pause.") end
    return true
  elseif c:find("^dial ") then
    if W.loose then say("The crate is empty. Its sleeper is still loose.")
    elseif c == "dial 59 55 32" then W.up.ysra = true; say("The last wheel clicks. The hum under your boots stops.", "Ysra Ondrel steps out of the crate without a sound.") end
    return true
  elseif c == "tally" and W.at == "Dry Hold, Tally Desk" then W.serial = true; say("The serial number on the receipt ends in 59."); return true
  elseif c == "listen" and W.at == "Ice Seep, Dead End Pool" then W.beats = true; say("55 beats, a pause, then the same count again."); return true
  elseif c == "riffle files" and W.at == "Customs Safehouse" and not W.noSlot then W.slot = true; say("An unlogged report"); return true
  elseif c == "get all" and W.loot then
    local l = W.loot
    W.loot = nil
    later(6, function() say("a pile of scorched ash: you can't take that!", "You get " .. l .. "."); if l == "a sealed manifest" then W.manifest = true end end)
    return true
  end
  if ringStory(c) then return true end
  local foe = c:match("^kill (%a+)$")
  if foe and BOSS[foe] then
    local b = BOSS[foe]
    if not W.up[foe] or W.at ~= b[2] then say("They aren't here."); return true end
    W.killed[foe] = (W.killed[foe] or 0) + 1
    say("[Target: " .. b[1] .. "] [Rage: 10%]")
    for t = 3, 27, 3 do later(t, function() say("[Target: " .. b[1] .. "] [Rage: 50%]") end) end
    later(30, function()
      W.up[foe] = nil
      if W.did then W.did[foe] = true end
      W.loot = foe == "tavish" and "a sealed manifest" or "Tithe Signet [Set]"
      say(b[1] .. " is dead!  R.I.P.")
    end)
    return true
  end
  return did(c)
end

-- ---------------------------------------------------------------- the game
local SPACE = "The dark expanse of space"
show = function(name)
  W.at = name
  if name == "Reactor Heart" and (W.case == #CORLE or W.ring == #RUEL) and not W.called then W.called, W.up.oss = true, true end
  say(name, "Status:  Normal", "Gravity: Normal    Regen: Normal")
  if name == "The Slack Tether, Wall Booths" and W.ring then say("A miner mutters about a decoy and the Reactor Heart ready for a fight.") end
  if name == BROKER and (W.ring or W.refused) then ruelSays() end
  if name == "Meltwater Sump" and W.have and W.have.chit then W.did.purse = true; say("Wick hands you a fat leather purse.") end
end
local function fresh(at, member)
  for k in pairs(timers) do timers[k] = nil end
  W = { at = at, member = member, job = 0, kills = 0, up = {}, killed = {}, gate = true }
  WORLD = {}
  G.progress[G.me()] = nil
  inbox, sent, LOG = {}, {}, ""
end
local DACE = {
  { "Dace Morrow the gate warden says, 'We've got four jobs to do. Get me some clean ice first. Rinse the", "dust off or it'll clog the feed.'", "  At the Ice Fall in the Ice Cavern, use chip ice.", "  Use rinse ice at the Meltwater Run rapids. Return to Dace." },
  { "  In the West Tunnel, use borrow gasket at the Tool Cache.", "  Use fit gasket in the Pump Sump. Return to the Deck Gate." },
  { "  Use haul pane at the Deck Express Lift in the hangar." },
  { "  At the Abandoned Rig, defeat three echoes for the lens." },
}
respond = function(c)
  if W.mute then return end
  if story(c) then return end
  if W.trail then                                             -- down on a planet, or in the Patrol's station
    if c ~= "crecall" and c ~= "survey" and not c:find("^survey %d+ fly$") and c ~= "look" and (c == "enter" or c == "land" or BACK[c]) then
      if W.ambush and #W.trail > 8 then W.ambush = W.ambush - 1; if W.ambush == 0 then W.ambush = nil end; return say("No way!  You're fighting for your life!") end
      local last = W.trail:match("(%a+)$")
      if BACK[c] and last == BACK[c] then W.trail = W.trail:gsub("%s*%a+$", "")     -- a step back
      else W.trail = W.trail .. (W.trail == "" and "" or " ") .. c end
      local p = PLANETS[W.world]
      if p and p.way == W.trail then return show(p.room) end
      if p and p.way2 == W.trail then return show(p.room2) end
      return show("Somewhere on " .. W.world)
    end
    if c == "survey" and GROUND[W.world] then
      say("Nearby Locations:")
      for i = 1, 30 do if GROUND[W.world][i] then say(string.format("%2d. %s, go North", i, GROUND[W.world][i])) end end
      return
    end
    if c == "pursue pod master" and W.world == "Planet Vegeta" then
      if W.ambush then W.ambush = nil; return say("No way!  You're fighting for your life!") end
      say("You begin tracking the pod master's ki...")
      return later(20, function() show("Zenkonia Spaceport"); say("You have successfully tracked down the pod master!") end)
    end
    local there = GROUND[W.world] and GROUND[W.world][tonumber(c:match("^survey (%d+) fly$") or "")]
    if there then
      W.world, W.trail = there, ""
      return say("You land on the ground in front of " .. W.world .. ".")
    end
  end
  if c == "crecall" then W.trail = nil end
  local n = tonumber(c:match("^survey (%d+) fly$") or "")
  if n and SKY[n] and W.at == SPACE then W.world, W.trail = SKY[n], ""; return say("You have arrived at " .. SKY[n] .. ".") end
  if c == "look" then return show(W.at) end
  if #c == 1 and BACK[c] then
    if W.fight and W.fight > 0 then W.fight = W.fight - 1; return say("No way!  You're fighting for your life!") end
    if W.slip then local s = W.slip; W.slip = nil; return show(s) end          -- someone else's command moved us
    local to = (G.MAP[W.at] or {})[c]
    if not to then return say("Alas, you cannot go that way...") end
    if W.at == "Deck Gate" and c == "e" and not W.member then
      return say("The barrier arm stays down. A camera eye turns to you,", "and a red lamp blinks: MEMBERS AND STAFF ONLY.", "To join, find Dace Morrow and ask warden membership.")
    end
    if W.at == "Inner Gate" and c == "e" and not W.gate then
      return say("The scanner arch blinks red and the blast gate stays shut.", "You have no appointment with Oss and no codes for the gate.")
    end
    return show(to)
  end
  if c == "crecall" then return show("Clan Hall") end
  if c == "leave" then return show(SPACE) end
  if c == "survey" and W.at == SPACE then return say("Nearby Locations:", " 1. Galactic Federation HeadQuarters (you are here)", " 2. Planet Earth, go East", " 4. Planet Vegeta, go East", " 6. Planet Iceria, go East", " 8. Planet Konats, go East",
    " 9. Planet Namek, go East", "10. Galactic Patrol Station, go East", "12. Prison Planet, go East", "13. Withered Planet, go East",
    "14. Slipwake Rock, go East") end
  if c == "survey 14 fly" then show(SPACE); show("Slipwake Rock"); return say("You can 'land' here.", "You have arrived at Slipwake Rock.") end
  if c == "enter" and W.at == "Slipwake Rock" then return show("Slipwake Landing Pad") end
  if c == "press button" then
    if not W.member then return say("The lamp stays dark.") end
    return show(W.at == "Deck Express Lift" and "Express Lift Landing" or "Deck Express Lift")
  end
  if c == "ask warden membership" then
    if W.at ~= "Deck Gate" then return say("They don't seem to be here.") end
    if W.member then return say("Dace Morrow the gate warden says, 'Go on through. The arm is up.'") end
    if W.got == 4 then
      W.member = true
      return say("Dace Morrow the gate warden says, 'There you are, right under my name. You can ride the express lift", "now.'", "Membership lasts until your next remort.")
    end
    return say((unpack or table.unpack)(DACE[(W.got or 0) + 1]))
  end
  local function at(room, text) if W.at == room then say(text); return true end say("You can't do that here.") end
  if c == "chip ice" and at("Ice Cavern, Ice Fall", "You chip ice.") then W.ice = true
  elseif c == "rinse ice" and at("Meltwater Run, Rapids", "You rinse ice.") and W.ice and (W.got or 0) == 0 then W.got = 1
  elseif c == "borrow gasket" and at("West Tunnel, Tool Cache", "You borrow it.") then W.gasket = true
  elseif c == "fit gasket" and at("West Tunnel, Pump Sump", "You fit it.") and W.gasket and W.got == 1 then W.got = 2
  elseif c == "haul pane" and at("Deck Express Lift", "You pull the pane.") and W.got == 2 and not W.noPane then W.got = 3
  elseif c:find("echo", 1, true) then
    if W.at ~= "Worked-Out Face, Abandoned Rig" or now < (W.next or 0) then return say("They don't seem to be here.") end
    W.kills, W.next = W.kills + 1, now + 62
    if W.kills == 3 then W.got = 4; return say("The lens drops out of the projector.", "You pocket it for Dace at the Deck Gate.") end
    say("The echo stutters, folds into a spark and is gone.", "Echo " .. W.kills .. " of 3. The wheel on the projector slips a notch.")
  end
end

-- ---------------------------------------------------------------- walking
fresh("Slipwake Landing Pad")
G.command("go", "corle"); run(60)
ok(W.at == "Customs Safehouse" and logged("Here: Customs Safehouse"), "slip go corle from the pad")
ok(count("crecall") == 0, "already on the rock: no flight")
fresh("Jaco's Mansion")
G.command("go", "market"); run(90)
ok(W.at == "Undermarket, Market Cross" and count("survey 14 fly") == 1, "from elsewhere: into space, the number from the list, land, walk")
fresh("Slipwake Landing Pad"); W.fight, W.slip = 2, "Cargo Way, Weigh Station"
G.command("go", "dace"); run(90)
ok(W.at == "Deck Gate", "a fight is waited out, a detour is planned round")
fresh("Slipwake Landing Pad")
G.command("go", "kit"); run(60)
ok(W.at ~= "Med Bay" and logged("the training deck is for members"), "the deck needs membership")
fresh("Deck Gate"); setMember(true)                                     -- remorted: it only thinks so
G.command("go", "kit"); run(30)
ok(W.at == "Deck Gate" and not isMember() and logged("the training deck is for members"), "turned away at the barrier: noticed")
fresh("Express Lift Landing"); setMember(true)
G.command("go", "hangar"); run(120)
ok(W.at == "Deck Express Lift" and count("press button") == 1, "the lift doesn't take you any more: walks round")
fresh("Slipwake Landing Pad"); W.mute = true
G.command("go", "dace"); run(60)
ok(logged("No answer from the game") and not G.run().active, "silence: gives up")
fresh("Slipwake Landing Pad")
W.mute = true; G.command("go", "dace"); run(2); G.command("stop"); local n = #sent; run(30)
ok(#sent == n and logged("Stopped"), "slip stop")

fresh("Deck Gate"); W.member = true; setMember(nil)
respond("e"); pump()
ok(isMember(), "walking through the barrier yourself: it knows you are a member")

-- ---------------------------------------------------------------- the deck
fresh("Slipwake Landing Pad"); setMember(nil)
G.command("deck"); run(900)
ok(W.member and isMember() and logged("You are on the deck's roll"), "slip deck: all four jobs, on the roll")
ok(W.kills == 3 and count("chip ice") == 1 and count("fit gasket") == 1 and count("haul pane") == 1, "each job once, three echoes")
ok(not G.run().active, "and it stops")
sent = {}; G.command("deck"); run(120)
ok(count("ask warden membership") == 1 and count("chip ice") == 0, "a member already: nothing to do")
fresh("Deck Gate"); W.got = 3; setMember(nil); G.command("attack", "ki blast")
G.command("deck"); run(600)
ok(W.member and count("chip ice") == 0 and count("ki blast echo") >= 3, "carries on from the lens, with its own attack")
G.command("attack", "kill")
fresh("Deck Gate"); W.got, W.noPane = 2, true; setMember(nil)
G.command("deck"); run(600)
ok(count("haul pane") == 2 and logged("didn't count twice") and not G.run().active, "a job that doesn't count: twice, then it stops")
for _, c in ipairs(sent) do assert(c ~= "pledge" and c ~= "say wire", "joined a side") end

-- ---------------------------------------------------------------- customs
local function never() for _, c in ipairs(sent) do assert(c ~= "pledge" and c ~= "say wire" and c ~= "say deal" and c ~= "say cutter", "sent " .. c) end end
fresh("Slipwake Landing Pad"); W.fresh, W.gate = true, false
G.command("customs"); run(3000)
ok(W.case == 4 and logged("slip customs again") and not G.run().active, "slip customs: three jobs, then it stops at the wire (case " .. tostring(W.case) .. ")")
ok(count("match") == 3 and count("copy") == 1 and count("dig") == 1, "  one sheet, one sample, three deliveries")
never()
G.command("customs"); run(200)
ok(W.case == 4, "  and it never joins by itself")
W.did["say wire"] = true; W.ambush = 3
G.command("customs"); run(8000)
ok(W.case == #CORLE and logged("slip oss") and not G.run().active, "after the wire: every job up to Oss (case " .. tostring(W.case) .. ")")
ok(W.killed.vosk == 1 and W.killed.rook == 1 and not W.late, "  Vosk and Rook once each, the clocks kept")
ok(count("override") == 3 and count("file") == 1 and count("seal") == 3 and not W.ambush, "  pods, statements, seals, an ambush on the way waited out")
never()
-- picks up where it was: two of the three deliveries done
fresh("Slipwake Landing Pad"); W.case, W.did = 3, { ["matchFreight Apron"] = true, ["match" .. WARE] = true }
G.progress[G.me()] = { step = "docket", n = 2 }
G.command("customs"); run(800)
ok(W.case == 4 and count("match") == 1, "stopped halfway: only the delivery that was left")
-- remorted since: what it remembers isn't Corle's job any more
fresh("Slipwake Landing Pad"); W.fresh = true; G.progress[G.me()] = { step = "seals", n = 2 }
G.command("customs"); run(300)
ok(count("copy") == 1, "after a remort it starts from her first job")
fresh("Slipwake Landing Pad"); W.case, W.did, W.stingy = 2, {}, true
G.command("customs"); run(600)
ok(logged("didn't count twice") and not G.run().active, "a job that doesn't count: twice, then it stops")
fresh("Slipwake Landing Pad"); W.case, W.did, W.ringAt = 6, {}, now + 600
G.command("customs"); run(900)
ok(W.killed.vosk == 1 and logged("20 minutes between calls"), "Vosk was called already: rings again every minute")
fresh("Slipwake Landing Pad")
G.command("customs"); run(200)
ok(logged("Corle said nothing this package knows") and not G.run().active, "no case for you: it says so")

-- ---------------------------------------------------------------- the ring
local function free() never(); for _, c in ipairs(sent) do assert(not c:find("^pay ") and not c:find("^bribe ") and c ~= "forge papers", "paid: " .. c) end end
ok(G.MAP["Meltwater Sump"].n == "Meltwater Run, Shelf", "the sump is on the map")
fresh("Slipwake Landing Pad"); W.freshRing, W.gate = true, false
G.progress[G.me()] = { step = "docket", n = 2 }; W.ambush = 1
G.command("ring"); run(4000)
ok(W.ring == 5 and logged("slip ring again") and not G.run().active, "slip ring: four jobs, then it stops at the pledge (job " .. tostring(W.ring) .. ")")
ok(count("deliver ore") == 1 and count("deliver parcel") == 3 and count("shovel") == 1 and not W.ambush, "  ore, three parcels (a fight on the way waited out), the book")
ok(G.progress[G.me()].step == "docket", "  Corle's case is still remembered"); free()
G.command("ring"); run(200)
ok(W.ring == 5, "  and it never joins by itself")
W.ring, W.did, W.have, W.gate, W.vague = 6, {}, {}, true, true        -- you pledged: he hands the papers over at once
say("Cassen Ruel hands you a packet of forged papers."); pump()
G.command("status"); ok(logged("Ruel's work: forged papers"), "  status names his job")
LOG = ""; later(20, function() W.vague = nil end)
G.command("ring"); run(6000)
ok(W.ring == #RUEL and logged("slip oss") and not G.run().active, "after the pledge: every job up to Oss, even when his reminder is unclear (job " .. tostring(W.ring) .. ")")
ok(count("deliver papers") == 1 and count("collect dues") == 5 and count("deliver satchel") == 1 and count("ask hesper passage") == 1 and count("deliver crate") == 2, "  each delivery once"); free()
G.command("oss"); run(400)
ok(W.killed.oss == 1 and not W.killed.tavish and G.progress[G.me()].ring == nil and G.progress[G.me()].step == nil, "  slip oss finishes it")
fresh("Slipwake Landing Pad"); W.ring, W.did = 3, { ["deliver parcelZenkonia Spaceport"] = true, ["deliver parcelNamek drop"] = true }
G.progress[G.me()] = { ring = "parcels", rn = 2 }
G.command("ring"); run(700)
ok(W.ring >= 4 and count("deliver parcel") == 1, "stopped halfway: only the parcel that was left")
fresh("Slipwake Landing Pad"); W.ring, W.did, W.stingy = 4, {}, true
G.command("ring"); run(900)
ok(logged("didn't count twice") and not G.run().active, "a job that doesn't count: twice, then it stops")
fresh("Slipwake Landing Pad"); W.refused = true
G.command("ring"); run(200)
ok(logged("forge papers") and count("forge papers") == 0 and not G.run().active, "Ruel won't have you: says what new papers cost, doesn't buy them")
fresh("Slipwake Landing Pad")
G.command("ring"); run(200)
ok(logged("Ruel said nothing this package knows") and not G.run().active, "no work for you: it says so")

-- ---------------------------------------------------------------- Oss
fresh("Slipwake Landing Pad"); W.case, W.did = #CORLE, {}; G.progress[G.me()] = { step = "oss" }
G.command("oss"); run(400)
ok(W.killed.oss == 1 and not W.killed.tavish and logged("Malgrave Oss is dead. Loot: Tithe Signet [Set]"), "slip oss, the first time: walking in calls him")
W.case, W.called, W.up.tavish = nil, nil, true
G.command("oss"); run(600)
ok(W.killed.oss == 2 and W.killed.tavish == 1 and count("use manifest") == 1, "slip oss again: Tavish, the manifest, Oss")
W.manifest, W.called = true, true; G.progress[G.me()].manifest = true
LOG = ""; G.command("oss"); run(400)
ok(W.killed.tavish == 1 and logged("once per boss cycle") and not G.run().active, "a manifest in hand: no Tavish. Oss called already: it says so")
fresh("Slipwake Landing Pad"); W.gate = false
G.command("oss"); run(200)
ok(W.at == "Inner Gate" and logged("Oss's gate is shut to you"), "no codes: stops at the gate")
fresh("Lieutenant's Office"); later(150, function() W.up.tavish = true end)
G.command("oss"); run(900)
ok(W.killed.oss == 1 and logged("Tavish isn't here"), "Tavish away: waits for him")

-- ---------------------------------------------------------------- Ysra
fresh("Slipwake Landing Pad")
G.command("ysra"); run(900)
ok(W.killed.ysra == 1 and count("dial 59 55 32") == 1 and logged("Ysra Ondrel is dead. Loot: Tithe Signet [Set]"), "slip ysra: three numbers found, the crate opened, Ysra dead")
sent = {}; G.command("ysra"); run(300)
ok(W.killed.ysra == 2 and count("listen") == 0, "again: the numbers are in the notes")
W.loose = true; LOG = ""; G.command("ysra"); run(200)
ok(W.killed.ysra == 2 and logged("someone let her out already"), "the crate is empty and she is gone: it says so")
W.up.ysra = true; G.command("ysra"); run(200)
ok(W.killed.ysra == 3, "the crate is empty but she stands beside it: fights her")
fresh("Slipwake Landing Pad"); W.noSlot = true
G.command("ysra"); run(900)
ok(logged("Still without a number: the report in Corle's files") and count("dial 59 55 32") == 0, "a number missing: names it, doesn't guess")
G.command("go", "undermarket"); ok(logged("Which one?") and not G.run().active, "an unclear place asks")
G.command("help"); ok(logged("slip deck"), "help")
if not rawget(_G, "mud") then ok(together >= 10, "the moves of a walk go out together (" .. together .. ")") end
print("All Slipwake tests passed")
