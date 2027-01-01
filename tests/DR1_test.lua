-- DR1: Nera's investigation, the pin, Tamagami, the side and city jobs. Run from the repo root:
-- lua tests/DR1_test.lua
-- The lines are the game's own (26 December 2026 log); what a boss says while it is away, a job done
-- before and Anise's own fight are made up.
local now, id, timers, inbox, sent = 0, 0, {}, {}, {}
local respond
function send(c) sent[#sent + 1] = c; if respond then respond(c) end end
function cecho(s) LOG = (LOG or "") .. s end
function tempTimer(d, f) id = id + 1; timers[id] = { at = now + d, f = f }; return id end
function killTimer(i) if i then timers[i] = nil end end
function registerAnonymousEventHandler() return 1 end
MSDP = { Player = { name = "Tester" } }
local function say(...) for _, l in ipairs({ ... }) do inbox[#inbox + 1] = l end end
local function pump() while #inbox > 0 do dr1.line(table.remove(inbox, 1)) end end
local events = {}
local function later(secs, fn) events[#events + 1] = { at = now + secs, f = fn } end
local function run(secs)
  pump()
  for _ = 1, secs * 2 do
    now = now + 0.5
    for i = #events, 1, -1 do
      if events[i].at <= now then local e = table.remove(events, i); e.f(); pump() end
    end
    local due = {}
    for i, t in pairs(timers) do if t.at <= now then due[#due + 1] = i end end
    table.sort(due)
    for _, i in ipairs(due) do local t = timers[i]; if t then timers[i] = nil; t.f(); pump() end end
  end
end
local function ok(c, what) assert(c, what); print("OK  " .. what) end
local function count(s) local n = 0 for _, c in ipairs(sent) do if c == s then n = n + 1 end end return n end
local function logged(s) return (LOG or ""):find(s, 1, true) ~= nil end
local function at(s) for i, c in ipairs(sent) do if c == s then return i end end end
local FIX = dofile("tests/fixtures/dr1_lines.lua")
os.time = function() return 1000000 + math.floor(now) end
dofile("tools/shared/CKMudWalk.lua")
dofile("packages/DR1/src/DR1.lua")
-- how many moves went out without a line from the game in between
local inARow, together = 0, 0
do
  local send0, line0 = send, dr1.line
  function send(c)
    inARow = (#c == 1 or c == "north" or c == "south" or c == "east" or c == "west" or c == "up" or c == "down") and inARow + 1 or 0
    together = math.max(together, inARow)
    return send0(c)
  end
  function dr1.line(l) inARow = 0; return line0(l) end
end
local G = dr1
ok(G.attack == "kill" and G.travel == "warp" and G.answer == "on", "defaults: kill, Sir Warp, answers on")

-- ---------------------------------------------------------------- the game's own lines
local n = 0
for _, r in ipairs(FIX.routes) do
  local way, room, cmd = G.route(table.concat(r, " "):gsub("%s+", " "))
  assert(way and cmd and (#way == 0) == (room == nil), "route not read: " .. table.concat(r, " / "))
  n = n + 1
end
ok(n > 60, "all " .. n .. " real answers to route are read")
local way, room, cmd = G.route("To The Practice Bell: east, east, down, north. Then rehearse handoff.")
ok(table.concat(way) == "eedn" and room == "The Practice Bell" and cmd == "rehearse handoff", "directions, room and command")
ok(G.route("To The Bin: east. Then drop all.") == nil and select(3, G.route("Your next task is here. quit now.")) == nil, "commands no job asks for are refused")
way, room, cmd = G.errand("At Drill Court, inspect mealboard. From here: north, west, north 3 times, west 2 times, south 2 times, east. Return here and say report suppercount.")
ok(table.concat(way) == "nwnnnwwsse" and room == "Drill Court" and cmd == "inspect mealboard", "a city job's directions")
for _, j in ipairs({
  { "At Old Toll Recess, inspect outlet. From here: north, east 6 times, south 2 times. Return here and say report watercheck.", "neeeeeess", "inspect outlet", true },
  { "At Scale Hall, give chainsample dekk. From here: north, east 8 times, north 4 times, east 20 times, south, east 7 times, south. Read the parcel for its address; say parcel measure here if it is lost.",
    "n" .. ("e"):rep(8) .. "nnnn" .. ("e"):rep(20) .. "s" .. ("e"):rep(7) .. "s", "give chainsample dekk", false },
  { "At Players Yard, inspect access. From here: south, east. Return here and say report seatcheck.", "se", "inspect access", true },
  { "At Freight Receiving Hall, give freightnotice lonn. From here: north, west, north 6 times, west 10 times, north 10 times, west 2 times, south. Read the parcel",
    "nwnnnnnn" .. ("w"):rep(10) .. ("n"):rep(10) .. "wws", "give freightnotice lonn", false },
  { "At Clinic Waiting Room, give cliniclamp osha. From here: north, west, south 7 times, west 3 times, south. Read the parcel", "nw" .. ("s"):rep(7) .. "wwws", "give cliniclamp osha", false },
  { "At Delivery Scullery, give suppercard hessa. From here: north, east 6 times, south. Read the parcel", "neeeeees", "give suppercard hessa", false } }) do
  local w, _, c, back = G.errand(j[1])
  assert(w and table.concat(w) == j[2] and c == j[3] and back == j[4], "city job not read: " .. j[1])
end
ok(true, "the other city jobs' real directions, deliveries too")
ok(not G.errand("At The Bin, give all somebody. From here: north.") and not G.errand("At The Bin, give 1000000 zenni somebody. From here: north."), "never gives away everything, or money")
local WANT = { Varr = "ground chain", Rusk = "brace sweep", Ulm = "cut tether", Draz = "quench hammer" }
G.line("Your challenge is accepted. The coming attacks will be announced before they land.")
for _, w in ipairs(FIX.warnings) do
  local t = table.concat(w, " "):gsub("Vorricer", "Tester")
  local want = WANT[t:match("^%a+")] or t:find("Crown Engine") and "vent furnace" or t:find("Custodian") and "ground coil"
    or t:find("feint stance") and "yield feint" or t:find("weight stance") and "yield weight"
  sent = {}
  for _, l in ipairs(w) do G.line((l:gsub("Vorricer", "Tester"))) end
  assert(#sent == 1 and sent[1] == want, "warning answered wrong: " .. t .. " -> " .. tostring(sent[1]))
end
ok(#FIX.warnings >= 35, "all " .. #FIX.warnings .. " real warnings get their own answer, once")
local function warn(name, c)
  sent = {}
  G.line("Rusk marks " .. name .. " and draws the barricade chain across his shield for a physical sweep. Only the ")
  G.line("marked fighter can " .. c .. "; two rounds to respond!")
  return sent[1]
end
if MSDP then ok(warn("Somebody", "brace sweep") == nil, "somebody else's warning is left alone")
else ok(warn("Tester", "brace sweep") == "brace sweep", "no name from the game: every warning is answered") end
ok(warn("Tester", "quit now") == nil and logged("Answer this one yourself"), "an unknown answer is only shown")
G.line("When your local quest permits: challenge anise. Scatter lens when the lamps flicker.")
ok(warn("Tester", "scatter lens") == "scatter lens", "the boss's own room can name a new answer")
G.command("answer", "off"); ok(warn("Tester", "brace sweep") == nil, "dr1 answer off"); G.command("answer", "on")
G.line("Marshal Rusk is dead!  R.I.P.")
ok(warn("Tester", "brace sweep") == nil, "no answers outside a challenge")

-- ---------------------------------------------------------------- the model
local W
local HOME = { nera = "Cinderfall Registry", dema = "The Blue Washing Stoop", ilex = "Ilex's Gauge House", tavi = "Tavi's Road Shelter",
  pela = "Pela's Boat Shed", sorel = "Sorel's Refuge", mevi = "The Calibration Vestibule", odo = "The Wayfarers' Hall",
  noll = "The Keeper's Hut", guardian = "The Guardian's Court", varr = "Warden Varr's Sluice", rusk = "Marshal Rusk's Roadblock",
  ulm = "Warden Ulm's Capstan", ["2.engine"] = "The Crown Engine", tamagami = "The One-Star Dais" }
local LABEL = {}
for k, w in pairs(G.WHO) do LABEL[w[1]] = w[2] end
for _, b in pairs(G.BOSS) do if b.find then LABEL[b.find] = b.name end end
for _, l in ipairs({ G.SIDE, G.CITY }) do for _, j in ipairs(l) do LABEL[j[2]] = j[3]; HOME[j[2]] = "Home of " .. j[2] end end
-- "from > directions" = room: the ways walked in the game; everything between has no name
local WAYS = { ["Cinderfall Registry"] = { n = "The Copying Room", sss = "The Axle Shed", seeeeeennee = "The Forgemaster's Hearth" },
  ["Ilex's Gauge House"] = { w = "The Chalk Intake", ee = "The Spill Tower", eeed = "The Valve Gallery", eeede = "The Bypass Landing" },
  ["Tavi's Road Shelter"] = { w = "The Deadwood Mile", e = "The Last Watch Post", ee = "The Split Lay-by", eeed = "Underbridge Refuge" },
  ["Pela's Boat Shed"] = { w = "The Glass Strand", e = "The Bell Buoy Lookout", ee = "The Relief Wreck", eee = "The Keeper's Hut" },
  ["Sorel's Refuge"] = { e = "The Breathing Shaft", ee = "The Lift Head", eede = "The Assembly Lantern" },
  ["The Calibration Vestibule"] = { e = "Anise's Resonance Laboratory", en = "The Containment Vault" },
  ["The Keeper's Hut"] = { w = "The Relief Wreck", ww = "The Bell Buoy Lookout" },
  ["The Guardian's Court"] = { n = "The Balance Stone", nss = "The Silent Gong", nssne = "The Distance Line", nssnew = "The Guardian's Court" },
  ["First Demon Realm Tunnel"] = { [table.concat(G.dirs(G.TUNNEL))] = "Second Demon Realm Tunnel" } }
local function room(name) W.at = name; say(name, "Status:  Normal", "Gravity: Normal    Regen: Normal") end
local function go(name) W.from, W.path = name, ""; room(name) end
local BOOKS = {
  waterbook = { "ilex", "water", "Ilex's Gauge House", "varr", { ["read gauge"] = { "The Spill Tower", "Read gauge at the Spill Tower, two rooms east of Ilex." },
    ["trace diversion"] = { "The Valve Gallery", "Trace diversion in the Valve Gallery: east three times from Ilex, then down." },
    ["isolate main"] = { "The Bypass Landing", "Isolate main at the Bypass Landing, east of the Valve Gallery." } } },
  roadbook = { "tavi", "road", "Tavi's Road Shelter", "rusk", { ["read signal"] = { "The Last Watch Post", "Read signal at the Last Watch Post, east of Tavi." },
    ["inspect tracks"] = { "The Split Lay-by", "Inspect tracks at the Split Lay-by, two rooms east of Tavi." },
    ["say passengers"] = { "Underbridge Refuge", "Say passengers to Kora beneath the bridge: east three times from Tavi, then down." } } },
  shorebook = { "pela", "passage", "Pela's Boat Shed", "ulm", { ["sight buoy"] = { "The Bell Buoy Lookout", "Sight buoy at the lookout immediately east of Pela." },
    ["inspect hull"] = { "The Relief Wreck", "Inspect hull at the Relief Wreck, two rooms east of Pela." },
    ["say departure"] = { "The Keeper's Hut", "Say departure to Noll in the Keeper's Hut, three rooms east of Pela." } } },
  rescuebook = { "sorel", "rescue", "Sorel's Refuge", "engine", { ["open vent"] = { "The Breathing Shaft", "Open vent at the Breathing Shaft, east of Sorel." },
    ["test lift"] = { "The Lift Head", "Test lift at the Lift Head, two rooms east of Sorel." },
    ["light beacon"] = { "The Assembly Lantern", "Light beacon at the Assembly Lantern: east twice from Sorel, down, then east." } } },
}
local ORDER = { "waterbook", "roadbook", "shorebook" }
local function bookDone(b) return W.book[b] and W.book[b].done end
local function docket()
  if not W.docket then return say("You do not see that here.") end
  say("Names in the Ash", "A convoy is declared dead. Nera needs an account she can defend.")
  if W.docket == "names" then
    if not W.did["read docket"] then say("Investigate: read docket in the copying room, north of Nera.") end
    if not W.did["inspect axle"] then say("Investigate: inspect axle in the shed, two rooms south of the public ledger. Orvek works beside it.") end
    if not W.did["say convoy"] then say("Investigate: say convoy to Dema, two rooms south of Shift Change Square beneath the blue washing.") end
    say("THE WIDER SEARCH", "First complete and file the missing-convoy investigation with Nera.")
  elseif W.docket == "filed" then say("Say search to Nera to follow the convoy trail beyond the city.")
  elseif W.docket == "regions" then say("Help Ilex secure water, Tavi open the road, and Pela prepare coastal relief; then help Sorel rescue", "the survivors. From Nera: south, east four times, south twice to Odo in the Wayfarers' Hall; say")
  elseif W.docket == "draz" then say("The survivors are out and the true list is home. From Nera: south, east six times, north twice, east", "twice to the Forgemaster's Hearth; challenge forgemaster.")
  elseif W.docket == "anise" then say("The signed orders lead to Chief Scientist Anise. From Nera: south, east nine times, north, up, east", "twice to the Calibration Vestibule. Say terms to Technician Mevi to review the laboratory terms and")
  elseif W.docket == "done" then say("The investigation is complete. Odo handles the separate First Realm pin commission: say pin at the", "Wayfarers Hall.") end
end
local PLACE = { varr = "Warden Varr's Sluice", rusk = "Marshal Rusk's Roadblock", ulm = "Warden Ulm's Capstan", engine = "The Crown Engine",
  forgemaster = "The Forgemaster's Hearth", tamagami = "The One-Star Dais", custodian = "The Containment Vault", anise = "Anise's Resonance Laboratory" }
local function permitted(k)
  for b, d in pairs(BOOKS) do if d[4] == k then return W.book[b] and (W.book[b].ready or W.book[b].done) end end
  if k == "forgemaster" then return W.docket == "draz" end
  if k == "tamagami" then return W.trial == "true" end
  return W.chosen == (k == "custodian" and "help" or "oppose")
end
local function sideOf(at) for _, j in ipairs(G.SIDE) do if HOME[j[2]] == at then return j, j[4] or j[1] end end end
local function cityOf(at) for _, j in ipairs(G.CITY) do if HOME[j[2]] == at then return j end end end
local CMD = {
  ["look docket"] = docket,
  ["say missing"] = function(a) if a == HOME.nera and not W.docket then W.docket = "names"; say("Nera gives you a brass docket. Look docket whenever you need your notes.") end end,
  ["read docket"] = function(a) assert(a == "The Copying Room", a); W.did["read docket"] = true end,
  ["inspect axle"] = function(a) assert(a == "The Axle Shed", a); W.did["inspect axle"] = true end,
  ["say convoy"] = function(a) if a == HOME.dema then W.did["say convoy"] = true end end,
  ["say shelter"] = function(a) if a == HOME.nera and W.docket == "names" and W.reported then W.docket, W.witness = "filed", "shelter" end end,
  ["say publish"] = function(a) if a == HOME.nera and W.docket == "names" and W.reported then W.docket, W.witness = "filed", "publish" end end,
  ["say search"] = function(a) if a == HOME.nera and W.docket == "filed" then W.docket = "regions" end end,
  ["say account"] = function(a)
    if a ~= HOME.nera then return end
    if W.docket == "regions" and bookDone("waterbook") and bookDone("roadbook") and bookDone("shorebook") then W.ready = true end
    if W.docket == "regions" and bookDone("rescuebook") then W.docket = "draz"
    elseif W.docket == "draz" and W.killed.forgemaster then W.docket = "anise"
    elseif W.docket == "anise" and (W.killed.custodian or W.killed.anise) then W.docket = "done" end
  end,
  ["say choose help"] = function(a) if a == HOME.mevi then W.chosen = W.chosen or "help" end end,
  ["say choose oppose"] = function(a) if a == HOME.mevi then W.chosen = W.chosen or "oppose" end end,
  ["say pin"] = function(a)
    if a ~= HOME.odo then return end
    if W.pin == "done" then return say("Odo nods at his map.") end
    if W.marks["The Chalk Intake"] and W.marks["The Deadwood Mile"] and W.marks["The Glass Strand"] then
      W.pin = "done"
      return say('Odo lays the three readings over the city return mark. The lines meet. "That is a road I can put my ', 'name to." Your First Demon Realm pin is registered with Sir Warp. This commission is complete.')
    end
    say('Odo sets three unmarked anchor plates beside his map. "Sir Warp needs a destination that will bring ', "a traveller home safely. I will not certify it from a palace drawing. Attune marker at the Cinder ")
  end,
  ["attune marker"] = function(a) W.marks[a] = true; say("recorded. Return to Odo and say pin when all three are done.") end,
  -- Tamagami's trial, in its order
  ["say trial"] = function(a) if a == HOME.guardian then W.trial = W.trial or 1 end end,
  ["survey"] = function() say("  1. Collarhold", "  2. First Demon Realm Tunnel", "  3. Hollowroot") end,
  ["survey 2 fly"] = function() W.map2 = "tunnel"; say("You land on the ground in front of First Demon Realm Tunnel.") end,
  ["suppress 1"] = function() W.quiet = true end, ["suppress"] = function() W.quiet = false end,
}
local TRIAL = { { "ask noll guardian", "The Keeper's Hut" }, { "inspect wardseal", "The Relief Wreck" }, { "align sight", "The Bell Buoy Lookout" },
  { "balance weight", "The Balance Stone" }, { "still gong", "The Silent Gong" }, { "respect line", "The Distance Line" } }
for i, t in ipairs(TRIAL) do CMD[t[1]] = function(a) if W.trial == i and a == t[2] then W.trial = i + 1 end end end
local LONG = { n = "north", s = "south", e = "east", w = "west", u = "up", d = "down" }
local function fight(k)
  local b = G.BOSS[k]
  if W.at ~= PLACE[k] or not permitted(k) or (W.away[k] or 0) > now then return say("Your challenge goes unanswered.") end
  say("Your challenge is accepted. The coming attacks will be announced before they land.")
  later(6, function() W.warned = (W.warned or 0) + 1; say("Varr locks the sluice lever toward Tester, drawing his chain taut for a physical blow. Only the ", "marked fighter can ground chain; two rounds to respond!") end)
  later(30, function()
    W.killed[k] = true; W.away[k] = now + 300
    for n, d in pairs(BOOKS) do if d[4] == k and W.book[n] then W.book[n].won = true end end
    say(b.name .. " is dead!  R.I.P.")
  end)
end
respond = function(c)
  local a = W.at
  if WAYS[W.from or ""] and c:match("^[nsewud]$") or W.side and c:match("^[nsewud]$") then
    W.path = W.path .. c
    if W.side then return room(W.path == W.side[1] and W.side[2] or "a side passage") end
    return room(WAYS[W.from][W.path] or "a nameless room")
  end
  if c == "use wrapper" then W.realm = 0; return go("Sir Warp's Tail") end
  if a == "Sir Warp's Tail" and (c == "n" or c == "w") then
    if c == "n" then W.north = (W.north or 0) + 1; return go(a) end
    W.hole = W.north == 2 and "first" or "second"; W.north = nil
    return go("Wormhole")
  end
  if c == "enter" then
    if a == "Wormhole" and W.hole == "first" then
      if W.pin ~= "done" then return say("You have not been authorized by Sir Warp to enter here.") end
      W.realm = 1
      return go("Cinderfall")
    end
    if W.map2 == "tunnel" then W.map2 = nil; assert(W.quiet, "went into the tunnel without suppressing"); return go("First Demon Realm Tunnel") end
    return go("a grassy field")
  end
  if c == "leave" then W.realm = 1; return go("Second Demon Realm Tunnel") end
  local who = c:match("^pursue (.+)$")
  if who then
    assert(LABEL[who], "nobody to pursue: " .. who)
    if W.realm ~= 1 then return say("You begin tracking " .. LABEL[who] .. "'s ki...", "You lose " .. LABEL[who] .. "'s ki trail.") end
    for k, b in pairs(G.BOSS) do if b.find == who and (W.away[k] or 0) > now then return say("No one is around by that name.") end end
    W.side = nil
    go(HOME[who])
    if who == "guardian" and W.trial == "true" and W.killed.tamagami then say('The attendant inclines his head. "Your victory is recorded. The guardian will meet you again on the ') end
    return say("You have successfully tracked down " .. LABEL[who] .. "!")
  end
  local k = c:match("^challenge (.+)$")
  if k then return fight(k) end
  local b = c:match("^look (%l+book)$")
  if b then
    local s = W.book[b]
    if not s then return say("You do not see that here.") end
    if s.done then return say("Local story complete. For another normal fight, challenge varr at Warden Varr's Sluice. Optional ") end
    for x, d in pairs(BOOKS[b][5]) do say(s[x] and "Recorded: it is written down." or d[2]) end
    return
  end
  for name, d in pairs(BOOKS) do
    if c == "say " .. d[2] and a == d[3] then
      if name == "rescuebook" and not W.ready then return say("Sorel shakes her head.") end
      W.book[name] = W.book[name] or {}
      return
    end
    if d[5][c] and W.book[name] and a == d[5][c][1] then W.book[name][c] = true; return end
  end
  if c == "say report" then
    if a == HOME.nera then W.reported = W.did["read docket"] and W.did["inspect axle"] and W.did["say convoy"]; return end
    if a == HOME.guardian and W.trial == 7 then W.trial = "true"; return say('The attendant strikes one clear note. Across the court, Tamagami raises his head. "The trial is true ', 'again. Challenge tamagami on the dais. Yield feint for the false opening; yield weight when both ') end
    for name, d in pairs(BOOKS) do
      local s = W.book[name]
      if a == d[3] and s then
        if s.won then s.done = true; return end
        local all = true
        for x in pairs(d[5]) do all = all and s[x] end
        if all then s.ready = true; say("The preparations are sound. At Warden Varr's Sluice, challenge varr. The danger is real; bring help") end
        return
      end
    end
  end
  if CMD[c] then return CMD[c](a) end
  -- side jobs: two steps each, then the report
  local r = c:match("^route (%l+)$")
  if r then
    local s = W.job
    if not s or s.word ~= r then return say("Your contact is here. say " .. r .. ".") end
    if s.step == 0 then W.side = nil; return say("Your next task is here. check buckle.") end
    if s.step == 1 then
      W.side, W.path = { "eeeeeedes", "The Reedworkers' Lunch Roof" }, ""
      return say("To The Reedworkers' Lunch Roof: east, east, east, east, east, east, down, east, ", "south. Then fasten covers.")
    end
    W.side, W.path = { "nw", s.home }, ""
    return say("To The Giver's Place: north, west. Then say", "report " .. r .. ".")
  end
  if W.job then
    local s = W.job
    if c == "check buckle" and s.step == 0 then s.step = 1; return end
    if c == "fasten covers" and s.step == 1 and a == "The Reedworkers' Lunch Roof" then s.step = 2; return end
    if c == "say report " .. s.word and s.step == 2 then W.paid[s.id] = true; W.job, W.side = nil, nil; return say("You have received 150 tokens.") end
  end
  local j, word = sideOf(a)
  if j and c == "say " .. word and not W.paid[j[1]] then W.job = { id = j[1], word = word, step = 0, home = "The Giver's Place" }; return end
  -- the city's paid jobs
  local cj = cityOf(a)
  if cj and c == "say accept " .. cj[1] then
    if W.cityAt and now - W.cityAt < 1200 then return say("You have only recently taken paid city work. Other runners need a turn; the next offer becomes ", "available twenty minutes after you accepted the last.") end
    W.cityAt, W.cityJob = now, cj[1]
    return
  end
  if cj and c == "say help " .. cj[1] then
    if cj[1] == "measure" then
      W.side, W.path = { "neeeeees", "Delivery Scullery" }, ""
      return say("At Delivery Scullery, give chainsample dekk. From here: north, east 6 times, south.", "Read the parcel for its address; say parcel measure here if it is lost.")
    end
    W.side, W.path = { "nwnnnwwsse", "Drill Court" }, ""
    return say("At Drill Court, inspect mealboard. From here: north, west, north 3 times, west 2 times, south 2 ", "times, east.", "Return here and say report " .. cj[1] .. ".")
  end
  if c == "give chainsample dekk" and a == "Delivery Scullery" and W.cityJob == "measure" then W.paid.measure = true; return say("You have received 650 tokens.") end
  if c == "inspect mealboard" then assert(a == "Drill Court", a); W.counted = true; return end
  if cj and c == "say report " .. cj[1] and W.counted and W.cityJob == cj[1] then W.counted = nil; W.paid[cj[1]] = true; return say("You have received 650 tokens.") end
end
local function fresh(t)
  W = { realm = 1, did = {}, book = {}, killed = {}, away = {}, marks = {}, paid = {} }
  for k, v in pairs(t or {}) do W[k] = v end
  G.stop(true)
  G.command("reset")
  events, inbox, sent, LOG = {}, {}, {}, ""
  W.from, W.path, W.at = "somewhere", "", "somewhere"
end
local function idle() return not G.run().active end

local ME = MSDP and "Tester" or "CKMud"      -- the client names every profile CKMud
local function mine() return G.progress[ME] end

-- ---------------------------------------------------------------- the whole story
fresh({ realm = 0 })
G.command("start")
run(400)
ok(idle() and logged("dr1 witness publish") and W.docket == "names", "from another planet: the tunnel, the three leads, then it asks about the testimony")
ok(count("use wrapper") == 2 and logged("through the tunnel"), "no pin yet: Sir Warp refuses, so the tunnel")
ok(at("suppress 1") and count("suppress") == 1 and W.quiet == false, "suppressed through the tunnel, powered up after it")
ok(count("say shelter") == 0 and count("say publish") == 0, "it doesn't choose for you")
G.command("witness", "shelter")
G.command("start")
run(2500)
ok(W.witness == "shelter" and bookDone("waterbook") and bookDone("roadbook") and bookDone("shorebook") and bookDone("rescuebook"), "the four local stories")
ok(W.killed.varr and W.killed.rusk and W.killed.ulm and W.killed.engine and W.killed.forgemaster, "five bosses beaten in turn")
ok(idle() and W.docket == "anise" and logged("dr1 anise help") and not W.chosen, "it stops at the laboratory to ask")
G.command("anise", "help")
G.command("start")
run(1500)
ok(W.killed.custodian and not W.killed.anise and W.docket == "done", "the Custodian, and the investigation is complete")
ok(idle() and W.pin == "done" and logged("pin is registered with Sir Warp"), "Odo's pin")
if MSDP then ok(mine().witness == "shelter" and mine().anise == "help", "this character's choices are kept")
else ok(mine().witness == nil and mine().anise == nil, "one name for all characters: the choices are forgotten once used") end
ok(count("ground chain") == W.warned, "each announced blow is answered once (" .. W.warned .. ")")
for _, b in ipairs({ "varr", "rusk", "ulm", "engine", "forgemaster", "custodian" }) do assert(count("challenge " .. b) == 1, b .. " challenged more than once") end
ok(true, "no boss is fought twice")
G.command("pin"); run(60)
ok(idle() and logged("no more work on the pin"), "a pin done before")

-- picking up half way
fresh({ docket = "regions", book = { waterbook = { done = true }, roadbook = { ["read signal"] = true } } })
mine().anise = "oppose"
G.command("start"); run(3000)
ok(count("read gauge") == 0 and count("read signal") == 0 and count("inspect tracks") == 1, "steps in the fieldbook already are skipped")
ok(W.killed.anise and not W.killed.custodian and W.docket == "done", "the other choice: Anise herself")
fresh({ docket = "draz", killed = { forgemaster = true } })
mine().beat = { forgemaster = true }
G.command("start"); run(120)
ok(count("challenge forgemaster") == 0 and W.docket == "anise", "Draz beaten before: only the report")
fresh({ docket = "draz", away = { forgemaster = 1e9 } })
W.away.forgemaster = now + 150
G.command("start"); run(500)
ok(W.killed.forgemaster and logged("trying again every minute"), "a boss that is away is waited for")

-- ---------------------------------------------------------------- Tamagami
fresh()
G.command("tamagami"); run(400)
ok(idle() and W.killed.tamagami and logged("One-Star Dragon Ball is yours"), "the trial in its order, then Tamagami")
W.away = {}; sent = {}; mine().beat = {}
G.command("tama"); run(200)
ok(idle() and count("say trial") == 0 and count("challenge tamagami") == 1, "the second time straight to the dais")
W.away = {}; sent, LOG = {}, ""; G.command("attack", "deathbeam")
G.command("boss", "tama"); run(200)
ok(idle() and logged("Tamagami Number One is beaten") and count("deathbeam tamagami") == 1, "dr1 boss, with your own attack")
G.command("attack", "kill")
G.command("boss", "nobody"); ok(idle() and logged("Which boss?"), "an unknown boss")

-- ---------------------------------------------------------------- side jobs
fresh()
G.command("side"); run(3000)
local done = 0
for _, j in ipairs(G.SIDE) do if W.paid[j[1]] then done = done + 1 end end
ok(idle() and done == 14, "all fourteen side jobs, by the game's own directions")
LOG = ""; G.command("side"); ok(idle() and logged("All fourteen"), "nothing left")
fresh({ paid = { harness = true } })
G.command("side", "harness"); run(100)
ok(idle() and mine().side.harness and count("check buckle") == 0, "a job done by hand is noted and left")

-- ---------------------------------------------------------------- city jobs
fresh()
G.command("city"); run(120)
ok(idle() and W.paid.suppercount and logged("City job done: suppercount"), "a city job")
sent, LOG = {}, ""; G.command("city"); run(20)
ok(idle() and #sent == 0 and logged("every twenty minutes: the next one in about"), "the next has to wait, and it says how long")
now = now + 1200; G.command("city"); run(120)
ok(W.paid.lastverse, "twenty minutes on, the next one")
mine().paidAt = nil; W.cityAt, LOG = now, ""; G.command("city", "notice"); run(60)
ok(idle() and logged("try again a little later"), "the game's own refusal")

mine().paidAt = nil; W.cityAt = nil; sent = {}; G.command("city", "measure"); run(60)
ok(idle() and W.paid.measure and count("say report measure") == 0, "a delivery ends where it is handed over")
fresh({ realm = 0, pin = "done" })
G.command("city"); run(150)
ok(idle() and W.paid.suppercount and count("use wrapper") == 1 and count("suppress 1") == 0, "with the pin: from another world straight through Sir Warp")

-- ---------------------------------------------------------------- stopping
fresh({ realm = 0 })
G.command("start")
for _ = 1, 120 do if W.quiet then break end run(1) end
ok(W.quiet == true, "in the tunnel, suppressed")
G.command("stop"); pump()
ok(idle() and W.quiet == false and logged("Stopped"), "stopped in the tunnel: powered back up")
local before = #sent; run(60); ok(#sent == before, "nothing is sent after dr1 stop")
fresh({ docket = "draz" })
G.command("start"); run(20); say("You are dead!  You are sent to the Next Dimension."); run(5)
ok(idle() and logged("You died"), "a death stops it")
for _, c in ipairs({ "help", "status", "answer", "travel", "witness", "nonsense" }) do G.command(c) end
ok(logged("Unknown command"), "help, status and settings")
if MSDP then
  MSDP.Player.name = nil
  function getProfileName() return "My CKMud profile" end
  G.line("Your challenge is accepted. The coming attacks will be announced before they land.")
  ok(warn("Tester", "brace sweep") == "brace sweep", "a profile not named after the character still answers")
end
if not rawget(_G, "mud") then ok(together >= 20, "the moves of a walk go out together (" .. together .. ")") end
print("All DR1 tests passed")
