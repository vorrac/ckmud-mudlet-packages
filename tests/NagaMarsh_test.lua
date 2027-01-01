-- NagaMarsh: the Naga Marsh seals and Ultimate Omega Porunga. Run from the repo root: lua tests/NagaMarsh_test.lua
-- A model of the marsh: its rooms (the package's own map), what stands in them, and the lines the
-- guardians, the bosses and Elder Moru say in Vorricer's July logs.
local now, id, timers, inbox, sent = 0, 0, {}, {}, {}
local respond
local W
local handlers = {}
function send(c) c = c:gsub("^de ", "kill "); sent[#sent + 1] = c; if respond then respond(c) end end
function cecho(s) LOG = (LOG or "") .. s end
function tempTimer(d, f) id = id + 1; timers[id] = { at = now + d, f = f }; return id end
function killTimer(i) if i then timers[i] = nil end end
function registerAnonymousEventHandler(ev, fn) handlers[ev] = fn; return 1 end
MSDP = { Room = {}, Player = { name = "Tester" } }
os.time = function() return 1000000 + math.floor(now) end
local function say(l) inbox[#inbox + 1] = l end
-- what the game sends comes after the command, in order: lines, and the MSDP events (functions) between them
local function pump()
  while #inbox > 0 do
    local l = table.remove(inbox, 1)
    if type(l) == "function" then l() else naga.line(l) end
  end
end
local ROOMSHOWN = true
local function setRoom(v)
  if ROOMSHOWN then
    say(naga.ROOMS[v] and naga.ROOMS[v][1] or "Somewhere"); say("Status:  Normal")
  end
  MSDP.Room.vnum = v
  inbox[#inbox + 1] = function() handlers["MSDP.changed"](nil, "Room", "vnum", v) end
end
local function run(secs)
  pump()
  for _ = 1, secs * 2 do
    now = now + 0.5
    if W and W.respawn and now % 300 == 0 then W.respawn() end
    local due = {}
    for i, t in pairs(timers) do if t.at <= now then due[#due + 1] = i end end
    table.sort(due)
    for _, i in ipairs(due) do local t = timers[i]; if t then timers[i] = nil; t.f(); pump() end end
  end
end
local function ok(c, what) assert(c, what); print("OK  " .. what) end
dofile("tools/shared/CKMudPager.lua")
dofile("tools/shared/CKMudWalk.lua")
dofile("packages/NagaMarsh/src/NagaMarsh.lua")
-- how many moves went out without a line from the game in between
local inARow, together = 0, 0
do
  local send0, line0 = send, naga.line
  function send(c)
    inARow = (#c == 1 or c == "north" or c == "south" or c == "east" or c == "west" or c == "up" or c == "down") and inARow + 1 or 0
    together = math.max(together, inARow)
    return send0(c)
  end
  function naga.line(l) inARow = 0; return line0(l) end
end
local N = naga
ok(N.attack == "kill", "default attack is kill"); N.attack = "de"   -- the model answers `de <target>`

-- the map
local function walk(from, to)
  local p = N.path(from, to)
  local out = {}
  for _, s in ipairs(p or {}) do out[#out + 1] = s[1] end
  return table.concat(out, " ")
end
ok(walk(19700, 19710) == "s w s w s w s w s w", "Elder Moru to Caretaker Pell, as walked on 3 July")
ok(walk(19709, 19725) == "s e s e s e s s w s w s w s w", "Pell's corner to Watcher Kalo, as walked on 3 July")
ok(walk(19725, 19796) == "d s e e s s e s s e e n n e", "the maze to the Heart of the Mire, as walked on 3 July")
ok(walk(19725, 19734) == "e s e s e s e s e s", "Kalo to Archivist Torin, as walked on 3 July")
ok(walk(19734, 19743) == "n e n e n e n e n e", "Torin to Seer Naava, as walked on 3 July")
ok(walk(19743, 19758) == "w n w n w n w n n e n e n e n e", "Naava to Hunter Rek, as walked on 3 July")
ok(not walk(19774, 19780):find("19781") and walk(19774, 19780) == "e s", "never through an antechamber")
ok(N.path(19700, 19860) ~= nil and #N.path(19700, 19860) > 5, "the altar is reachable")
local p = N.path(19700, 19745)
for _, s in ipairs(p) do assert(s[2] < 19850 or s[2] > 19859, "walked the Path of Lingering Echoes off the altar run") end
ok(true, "the Path of Lingering Echoes only on the way to the altar")

-- ---------------------------------------------------------------- the model
local ESC = { "Mirebound Stalker", "Slitfang Ravager", "Fenblood Reaver" }
local function reset(opts)
  opts = opts or {}
  W = {
    guards = opts.guards or {},                    -- guardians whose seal is done
    kills = 0, carry = {}, following = false, sitting = false, sitAt = nil, moved = {},
    mobs = {},                                     -- [room] = { [name] = n }
    tablet = 19821, opts = opts, porunga = nil, mire = 0, sentWhileSitting = 0,
  }
  local function respawn()
    for _, r in ipairs(N.REEDS) do W.mobs[r] = { ["Corrupted Naga Marshling"] = 4 } end
  end
  respawn()
  W.respawn = respawn
  for i = 2, #N.MAZE do W.mobs[N.MAZE[i][2]] = { [ESC[i % 3 + 1]] = (i % 2) + 1 } end
  W.mobs[19812] = { ["Naga Script Keeper"] = 1 }
  W.mobs[19839] = { ["Naga Coilstriker"] = 1 }
  for _, b in pairs(N.BOSSES) do W.mobs[b.room] = { [b.name] = 1 } end
  W.mobs[19860] = { ["Ascended Guardian Drakkorym"] = 1 }
  setRoom(opts.start or 5000)
  pump()
end
local KEYS = { marshling = "Corrupted Naga Marshling", stalker = "Mirebound Stalker", ravager = "Slitfang Ravager",
  reaver = "Fenblood Reaver", keeper = "Naga Script Keeper", coilstriker = "Naga Coilstriker", zaal = "Zaal'Thek",
  mirelord = "Mirelord Ssessh", kraxxis = "High Ritualist Kraxxis", vesh = "Vesh'kara the Coil Prophet",
  broodmother = "Broodmother Xal'enthra", drakkorym = "Ascended Guardian Drakkorym", porunga = "Ultimate Omega Porunga", omega = "Ultimate Omega Porunga" }
local DROPS = { ["Zaal'Thek"] = "Seal of Living Root", ["Mirelord Ssessh"] = "Seal of Silent Vigil",
  ["High Ritualist Kraxxis"] = "Seal of Sacred Spirit", ["Vesh'kara the Coil Prophet"] = "Seal of Foretold Paths",
  ["Broodmother Xal'enthra"] = "Seal of Ancestral Oath" }
local FH = " touches your forehead and you suddenly feel a lot heavier. You can sense the seal below now."
local GUARD_AT = { [19710] = "pell", [19725] = "kalo", [19734] = "torin", [19743] = "naava", [19758] = "rek" }
local GATE = {}
for k, b in pairs(N.BOSSES) do GATE[b.ante] = { b = b, guard = N.GUARDS[({ zaal = "pell", mirelord = "kalo",
  kraxxis = "torin", vesh = "naava", brood = "rek" })[k]] } end

local function arrive(v)
  local from = MSDP.Room.vnum
  setRoom(v)
  if W.following and v ~= from then say("Watcher Kalo has arrived.") end
  if v == 19700 then
    if W.locked then   -- Vorricer, 31 December: Porunga already killed on this remort
      say("Elder Moru exhales deeply.")
      tempTimer(3, function() say("Elder Moru says, 'Namek breathes easier because of you.'") end)
      tempTimer(15, function() say("Elder Moru says, 'Unlock your potential with Elder Guru and in the arena run by Bashura, then come") end)
    elseif not next(W.guards) and not W.agreed then
      say("Elder Moru asks, 'The land cries out...can you not feel it, Tester?'")
      say("Elder Moru says, 'Will you stop them? say 'I will' if you want to help.'")
    elseif W.allDone then say("Elder Moru asks, 'Namek's savior, welcome! If you have the five relics for the Ascension, I can help you in the summoning of Ultimate Omega Porunga. You could kill it for sport! Would you like that?'")
    else say("Elder Moru asks, 'Have you gathered the five relics for the Ascension, Tester?'") end
  end
  local g = GUARD_AT[v]
  if g then
    if W.guards[g] then return say(N.GUARDS[g].name .. " says, 'I have put my faith in you, Tester.'") end
    if g == "pell" then
      if W.kills >= 100 then
        say("Caretaker Pell examines the water samples."); W.guards.pell = true; say("Caretaker Pell" .. FH)
      else
        say("Caretaker Pell flinches as you approach.")
        say("Caretaker Pell says, 'Go and kill 100 Naga Marshlings, then come back to me.'")
      end
    elseif g == "kalo" then
      say("Watcher Kalo studies you carefully.")
      say("Watcher Kalo says, 'Show me you can survive his domain. Escort me to the Heart of the Mire below.'")
      say("Watcher Kalo starts following you."); W.following = true
    elseif g == "torin" then
      if W.carry["Ritual Tablet"] then
        W.carry["Ritual Tablet"] = nil
        say("Archivist Torin takes the tablet off your hands."); W.guards.torin = true; say("Archivist Torin" .. FH)
      else
        say("Archivist Torin adjusts his lenses and studies the sigil.")
        say("Archivist Torin says, 'Go and recover the Ritual Tablet.'")
      end
    elseif g == "naava" then
      say("Seer Naava cups the crystal between her palms."); say("Seer Naava says, 'Sit with me.'")
    elseif g == "rek" then
      if W.carry["Fallen Namekian Crest"] then
        W.carry["Fallen Namekian Crest"] = nil
        say("Hunter Rek has a sigh of relief as you hand over the crest to him."); W.guards.rek = true; say("Hunter Rek" .. FH)
      else
        say("Hunter Rek stares at the Antechamber for a long time.")
        say("Hunter Rek says, 'Retrieve their Fallen Namekian Crest and you shall have my trust.'")
      end
    end
  end
  if v == 19796 and W.following then
    W.following = false; W.guards.kalo = true
    say("Watcher Kalo says, 'That was a close call! Those savages are multiplying every day.'")
    say("Watcher Kalo touches your forehead and you suddenly feel a lot heavier. You can sense the seal to the east now.")
    say("Watcher Kalo disappears into nothingness.")
  end
  local gate = GATE[v]
  if gate and W.guards[({ [19781] = "pell", [19798] = "kalo", [19813] = "torin", [19825] = "naava", [19840] = "rek" })[v]] then
    say("The seal weakens, allowing you to find an opening into the passageway.")
    tempTimer(0.2, function() arrive(gate.b.room) end)
  end
end

local MOVES = { north = "n", south = "s", east = "e", west = "w", up = "u", down = "d" }
respond = function(c)
  local here = MSDP.Room.vnum
  if W.sitting and c ~= "stand" then W.sentWhileSitting = W.sentWhileSitting + 1 end
  local d = MOVES[c]
  if d and W.ambush and here == 19839 and d == "s" and W.ambush > 0 then   -- Naga Enforcers jump in
    W.ambush = W.ambush - 1
    return say("No way!  You're fighting for your life!")
  end
  if d then
    if W.sitting then return say("You can't do that while sitting.") end
    if here == 19782 or here == 19799 or here == 19824 or here == 19826 or here == 19849 then
      if d == "u" then return arrive(({ [19782] = 19710, [19799] = 19725, [19824] = 19734, [19826] = 19743, [19849] = 19758 })[here]) end
    end
    if here >= 19783 and here <= 19795 then
      local ok2 = false
      for i, m in ipairs(N.MAZE) do if m[2] == here and N.MAZE[i + 1] and N.MAZE[i + 1][1] == d then ok2 = true end end
      if not ok2 and d ~= "n" and d ~= "s" and d ~= "e" and d ~= "w" then return say("Alas, you cannot go that way...") end
      if not ok2 and (N.ROOMS[here][2][d] == nil) then W.mire = W.mire + 1; return arrive(19797) end
    end
    if W.mobs[here] then
      for name, n in pairs(W.mobs[here]) do
        if n > 0 and (name:find("Stalker") or name:find("Ravager") or name:find("Reaver")) and W.following then
          return say("No way!  You're fighting for your life!")
        end
      end
    end
    local to = N.ROOMS[here] and N.ROOMS[here][2][d]
    if to == 19860 and not W.carry["Dragon Ascension Relic"] then
      return say("An invisible barrier seems to be preventing you from entering the Altar.")
    end
    if not to then return say("Alas, you cannot go that way...") end
    if to == 19860 then say("The barrier lowers curiously as something craves what you may be carrying.") end
    return arrive(to)
  end
  if c == "look" and W.lag and not W.lagged and here == W.lag then   -- the answer comes late
    W.lagged = true
    return tempTimer(3, function() respond("look") end)
  end
  if c == "look" then
    say(N.ROOMS[here] and N.ROOMS[here][1] or "Somewhere")
    say("Obvious exits:")
    for name, n in pairs(W.mobs[here] or {}) do
      if n > 0 then say((n > 1 and ("[" .. n .. "] ") or "") .. (name:find("Zaal") and "[RAID] " or "") .. name .. " stands here.") end
    end
    if W.floor and W.floor[here] then say(W.floor[here] .. " was carelessly left here.") end
    if here == W.tablet then say("Ritual Tablet was carelessly left here.") end
    if W.following then say("Watcher Kalo scans the surroundings, alert for threats yet to come.") end
    if here == 19839 and W.crestOnFloor then say("Fallen Namekian Crest was carelessly left here.") end
    return
  end
  if c == "inventory" then
    say("You are carrying:")
    for item in pairs(W.carry) do say(item) end
    say("To see additional inventory use:")
    return
  end
  local key = c:match("^kill (%S+)$")
  if key then
    local name = KEYS[key]
    local m = W.mobs[here]
    if key == "porunga" and W.porunga == here and not W.flewOnce then
      W.flewOnce = true; W.porunga = 51300
      say("Ultimate Omega Porunga spreads his wings and flies above the clouds.")
      say("Giga Spike who?")
      return tempTimer(120, function() say("[RAID: Ultimate Omega Porunga] Come, mortals. Feel my wrath!") end)
    end
    if key == "porunga" and W.porunga == here then m = { [name] = 1 }; W.mobs[here] = m end
    if not (m and (m[name] or 0) > 0) then
      if key == "drakkorym" and m and (m["Corrupted Guardian Drakkorym"] or 0) > 0 then name = "Corrupted Guardian Drakkorym"
      else return say(W.opts.who and "Death Beam who?" or "They aren't here.") end
    end
    tempTimer(3, function()
      if key == "drakkorym" and W.quickDrak then
        m[name] = 0
        say("[Quest: Ascended Guardian Drakkorym] It is done...the path is open...Ultimate Omega Porunga will rise, and Namek will break!")
        return say("Ascended Guardian Drakkorym is dead!  R.I.P.")
      end
      if key == "drakkorym" and name == "Ascended Guardian Drakkorym" then
        m[name] = 0; m["Corrupted Guardian Drakkorym"] = 1
        say("Ascended Guardian Drakkorym convulses as emerald light tears through him, Porunga's will reforging flesh, scale, and soul into something vastly more terrible.")
        tempTimer(3, function()
          m["Corrupted Guardian Drakkorym"] = 0
          say("[Quest: Corrupted Guardian Drakkorym] It is done...the path is open...Ultimate Omega Porunga will rise, and Namek will break!")
          say("Corrupted Guardian Drakkorym is dead!  R.I.P.")
        end)
        return
      end
      m[name] = m[name] - 1
      say(name .. " is dead!  R.I.P.")
      if name == "Corrupted Naga Marshling" then
        W.kills = W.kills + 1
        if W.kills % 10 == 0 and W.kills <= 100 then say("You have killed " .. W.kills .. "/100 Corrupted Naga Marshlings.") end
      end
      if name == "Naga Coilstriker" then say("Naga Coilstriker drops Fallen Namekian Crest."); W.crestOnFloor = true end
      if DROPS[name] then say(name .. " drops " .. DROPS[name] .. "."); W.sealOnFloor = DROPS[name] end
      if name == "Ultimate Omega Porunga" then W.porungaDead = true; say("Ultimate Omega Porunga drops Namekian Four Star Dragonball.") end
    end)
    return
  end
  if c == "say I will" then W.agreed = true; say("You say, 'I will'"); return say("Elder Moru nods solemnly.") end
  if c == "sit" then
    W.sitting = true; say("You sit down.")
    return tempTimer(60, function()
      say("Seer Naava says, 'Your spirit did not waver.'"); W.guards.naava = true; say("Seer Naava" .. FH)
    end)
  end
  if c == "stand" then W.sitting = false; return say("You stand up.") end
  if c == "get tablet" and here == W.tablet then W.carry["Ritual Tablet"] = true; W.tablet = nil; return say("You get Ritual Tablet.") end
  if c == "get all.crest" and W.crestOnFloor then W.crestOnFloor = false; W.carry["Fallen Namekian Crest"] = true; return say("You get Fallen Namekian Crest.") end
  if c == "get seal" and W.floor and W.floor[here] then
    W.carry[W.floor[here]] = true; say("You get " .. W.floor[here] .. "."); W.floor[here] = nil; return
  end
  if c == "get seal" and W.sealOnFloor then W.carry[W.sealOnFloor] = true; say("You get " .. W.sealOnFloor .. "."); W.sealOnFloor = nil; return end
  if c == "say yes" and here == 19700 then
    say("You say, 'yes'")
    if W.refuses then return end
    for _, s in ipairs(N.SEALS) do if not W.carry[s] then return say("Elder Moru says, 'You do not seem to have the five relics.'") end end
    for _, s in ipairs(N.SEALS) do W.carry[s] = nil end
    say("Elder Moru arranges the relics in a circle."); say("Elder Moru says, 'It is done.'")
    W.carry["Dragon Ascension Relic"] = true
    return say("Elder Moru gives you Dragon Ascension Relic.")
  end
  if c == "put relic porunga" and here == 19860 then
    W.carry["Dragon Ascension Relic"] = nil
    say("You put Dragon Ascension Relic in Corpse of Omega Porunga.")
    say("Ultimate Omega Porunga rises slowly into the sky!")
    W.porunga = 51120
    return
  end
  if c == "pursue porunga" then
    say("You begin tracking Ultimate Omega Porunga's ki...")
    if not W.porunga then return say("You sense no ki.") end
    setRoom(W.porunga)
    return say("You have successfully tracked down Ultimate Omega Porunga!")
  end
  if c == "recall" then W.following = false; setRoom(5000); return say("You recall.") end
  if c == "enter vortex" then setRoom(50100); return say("You step through the portal.") end
  if c == "survey" then
    say("Nearby Locations:"); say("11. Ukolo's Gulch, go South"); return say("12. Naga Marsh, go South")
  end
  if c == "survey 12 fly" then
    return tempTimer(8, function() setRoom(51449); say("Naga Marsh"); say("You can 'enter' the area here.") end)
  end
  if c == "enter" and here == 51449 then say("You land on the ground in front of Naga Marsh."); return arrive(19700) end
end

-- ---------------------------------------------------------------- the first time: everything
reset()
N.command("start")
run(4 * 3600)
ok(LOG:find("Ultimate Omega Porunga is dead") ~= nil, "the whole questline, start to finish")
for _, k in ipairs(N.ORDER) do assert(N.progress.Tester[k], k .. " not done") end
ok(true, "all five guardians' seals are done")
ok(W.porungaDead and N.progress.Tester.kills == 1, "Ultimate Omega Porunga killed once")
ok(W.flewOnce and LOG:find("flew off to send the Nagas into a village") ~= nil, "Porunga flies off to a village: waits and pursues again")
ok(W.mire == 0, "never stepped into the Devouring Mire")
ok(W.sentWhileSitting == 0, "nothing sent while sitting with Seer Naava")
local function count(c) local n = 0; for _, s in ipairs(sent) do if s == c then n = n + 1 end end; return n end
ok(count("say I will") == 1 and count("say yes") == 1 and count("put relic porunga") == 1, "say I will, say yes, put relic once each")
ok(W.kills >= 100, "100 marshlings for Caretaker Pell (" .. W.kills .. ")")
local order, last = {}, nil
for _, s in ipairs(sent) do
  local k = s:match("^kill (%S+)$")
  if k and k ~= last and KEYS[k] and not k:find("marshling") and not ({ stalker = 1, ravager = 1, reaver = 1 })[k] then
    order[#order + 1] = k; last = k
  end
end
ok(table.concat(order, ",") == "zaal,mirelord,keeper,kraxxis,vesh,coilstriker,broodmother,drakkorym,porunga",
  "each boss right after its guardian: " .. table.concat(order, ","))

-- ---------------------------------------------------------------- again: the guardians remember
sent, LOG = {}, ""
reset({ guards = { pell = true, kalo = true, torin = true, naava = true, rek = true } })
W.allDone = true
N.command("start")
run(3 * 3600)
ok(LOG:find("Ultimate Omega Porunga is dead") ~= nil and N.progress.Tester.kills == 2, "the second time, start to finish")
ok(count("say I will") == 0 and count("sit") == 0 and count("get tablet") == 0, "no guardian tasks the second time")
local marsh = 0
for _, s in ipairs(sent) do if s == "kill marshling" then marsh = marsh + 1 end end
ok(marsh == 0, "no marshlings the second time")

-- ---------------------------------------------------------------- stuck past the maze without Kalo
sent, LOG = {}, ""
reset({ guards = { pell = true }, start = 19798 })
local kills0 = N.progress.Tester.kills
N.progress.Tester = { pell = true, kills = kills0 }
W.carry["Seal of Living Root"] = true
W.mobs[19782] = {}
N.command("start")
run(3 * 3600)
ok(LOG:find("No way from Antechamber of Coiled Hunger") and LOG:find("recalling and coming back in") ~= nil,
  "stuck past the maze: recalls and comes back in")
ok(N.progress.Tester.kalo and LOG:find("Ultimate Omega Porunga is dead") ~= nil, "then escorts Kalo and finishes")
ok(W.mire == 0, "no Devouring Mire on the escort")

-- ---------------------------------------------------------------- naga start in the maze with Kalo following
sent, LOG = {}, ""
reset({ guards = { pell = true }, start = 19788, who = true })
N.progress.Tester = { pell = true, kills = N.progress.Tester.kills }
W.carry["Seal of Living Root"] = true
W.following = true
-- a stalker dies to a counter just before the attack: the game says "Death Beam who?"
local stalkerRoom = N.MAZE[7][2]
W.mobs[stalkerRoom] = { ["Mirebound Stalker"] = 1 }
local origRespond = respond
respond = function(c)
  if c == "kill stalker" and MSDP.Room.vnum == stalkerRoom and W.mobs[stalkerRoom]["Mirebound Stalker"] == 1 then
    W.mobs[stalkerRoom]["Mirebound Stalker"] = 0
    say("Mirebound Stalker is dead!  R.I.P.")
  end
  return origRespond(c)
end
N.command("start")
run(3 * 3600)
respond = origRespond
ok(LOG:find("Watcher Kalo is with you: on with the escort") ~= nil and count("recall") == 0,
  "in the maze with Kalo: the escort goes on, no recall")
ok(N.progress.Tester.kalo and LOG:find("Ultimate Omega Porunga is dead") ~= nil, "a target already dead (\"Death Beam who?\") doesn't hang the run")

-- ---------------------------------------------------------------- Drakkorym dies before he turns
sent, LOG = {}, ""
reset({ guards = { pell = true, kalo = true, torin = true, naava = true, rek = true }, start = 19700 })
W.allDone = true
W.quickDrak = true
N.command("start")
run(3 * 3600)
ok(LOG:find("Ultimate Omega Porunga is dead") ~= nil and not LOG:find("didn't end in 15 minutes"),
  "Drakkorym killed as the Ascended one: on to Porunga")

-- ---------------------------------------------------------------- a relic in hand: straight to the altar
sent, LOG = {}, ""
reset({ guards = { pell = true, kalo = true, torin = true, naava = true, rek = true }, start = 19700 })
W.carry["Dragon Ascension Relic"] = true
N.command("start")
run(3 * 3600)
ok(LOG:find("Ultimate Omega Porunga is dead") ~= nil and count("kill zaal") == 0 and count("kill keeper") == 0,
  "a relic in hand: no seal bosses, straight to the altar")

-- ---------------------------------------------------------------- farming the relic only
sent, LOG = {}, ""
reset({ guards = { pell = true, kalo = true, torin = true, naava = true, rek = true } })
W.allDone = true
local killsBefore = N.progress.Tester.kills
N.command("farm")
run(3 * 3600)
ok(W.carry["Dragon Ascension Relic"] and LOG:find("Porunga not summoned") ~= nil and N.progress.Tester.relics == 1,
  "naga farm: stops with the relic")
ok(count("put relic porunga") == 0 and count("kill drakkorym") == 0 and count("pursue porunga") == 0,
  "naga farm: no altar, no Porunga")
ok(N.progress.Tester.kills == killsBefore, "naga farm: no Porunga kill counted")

-- ---------------------------------------------------------------- a boss already dead
sent, LOG = {}, ""
reset({ guards = { pell = true, kalo = true, torin = true, naava = true, rek = true } })
W.allDone = true
W.mobs[19826] = {}
N.command("start")
run(3 * 3600)
ok(LOG:find("Vesh'kara the Coil Prophet isn't up") ~= nil and LOG:find("Still missing Seal of Foretold Paths") ~= nil,
  "a boss that isn't up: the others are done, then it says which seal is missing")
ok(count("say yes") == 0, "no relic without the five seals")

-- ---------------------------------------------------------------- dying stops it
sent, LOG = {}, ""
reset({ guards = { pell = true, kalo = true, torin = true, naava = true, rek = true }, start = 19700 })
N.command("start")
run(5)
say("You are dead!  You are sent to the Next Dimension.")
run(2)
ok(LOG:find("You died") ~= nil and not N.run().active, "dying stops the run")

-- ---------------------------------------------------------------- Elder Moru after a Porunga kill: the relic all the same
local ALL = { pell = true, kalo = true, torin = true, naava = true, rek = true }
sent, LOG = {}, ""
reset({ guards = ALL }); W.locked = true
N.command("farm"); run(3 * 3600)
ok(count("kill zaal") == 1 and count("say yes") == 1 and W.carry["Dragon Ascension Relic"],
  "Moru's \"Namek breathes easier\": the seals are collected and the relic asked for anyway")
sent, LOG = {}, ""
reset({ guards = ALL, start = 19710 }); W.locked = true; W.refuses = true
for _, s in ipairs(N.SEALS) do W.carry[s] = true end
N.command("relic"); run(120)
ok(count("say yes") == 1 and LOG:find("didn't forge the relic") and not N.run().active, "  no relic after that: stops")

-- ---------------------------------------------------------------- a late answer to look
sent, LOG = {}, ""
reset({ guards = ALL }); W.allDone = true; W.lag = 19799
N.command("farm"); run(3 * 3600)
ok(W.lagged and not LOG:find("isn't up") and W.carry["Dragon Ascension Relic"], "a late look: the boss is still seen")

-- ---------------------------------------------------------------- the seal picked up some other way
sent, LOG = {}, ""
reset({ guards = ALL }); W.allDone = true; W.mobs[19824] = {}
N.command("farm")
for _ = 1, 4000 do run(1); if count("kill kraxxis") > 0 or MSDP.Room.vnum == 19812 then break end end
W.carry["Seal of Sacred Spirit"] = true; say("You get Seal of Sacred Spirit.")
run(3 * 3600)
ok(not LOG:find("Kraxxis isn't up") and W.carry["Dragon Ascension Relic"], "a seal already in hand: its boss is left alone")

-- ---------------------------------------------------------------- the boss is dead, its seal still lies there
sent, LOG = {}, ""
reset({ guards = ALL }); W.allDone = true; W.floor = {}
for _, b in pairs(N.BOSSES) do W.mobs[b.room] = {}; W.floor[b.room] = b.seal end
N.command("farm"); run(3 * 3600)
ok(W.carry["Dragon Ascension Relic"] and not LOG:find("isn't up") and count("get seal") == 5,
  "a dead boss with its seal on the floor: the seal is picked up")

-- ---------------------------------------------------------------- attacked again right at the gate
sent, LOG = {}, ""
reset({ guards = ALL }); W.allDone = true; W.ambush = 3
N.command("farm"); run(3 * 3600)
ok(W.ambush == 0 and not LOG:find("stayed shut") and W.carry["Dragon Ascension Relic"], "a fight at the gate: waits and goes in after it")

-- the pager on: the inventory in two pages, the seals on the second
do
  local plain, seen = respond, nil
  respond, seen = dofile("tests/paged_model.lua")(plain, inbox, { inventory = true })
  N.stop(true); sent = {}
  reset({ guards = { pell = true, kalo = true, torin = true, naava = true, rek = true } })
  for _, s in ipairs(N.SEALS) do W.carry[s] = true end
  N.held = {}
  N.command("start"); run(3)
  local all = true
  for _, s in ipairs(N.SEALS) do all = all and N.held[s] end
  ok(all and seen.paged == 1 and seen.refused == 0 and sent[1] == "inventory" and sent[2] == "2" and N.run().active,
    "pager on: the seals on page 2 are seen, nothing refused, the run goes on")
  N.stop(true); respond = plain
end

-- ---------------------------------------------------------------- settings
N.command("attack", "unravel")
ok(N.attack == "unravel", "naga attack sets the opener")
N.command("attack", "de")
N.command("area", "whirl")
ok(N.area == "whirl", "naga area sets the area attack")
N.command("area", "off")
ok(N.area == nil, "naga area off")
-- whatever a fight refuses out of a batch, what still goes through never ends in the Mire, the maze or an antechamber
do
  local R, bad, most = N.ROOMS, { [19797] = true, [19781] = true, [19798] = true, [19813] = true, [19825] = true, [19840] = true }, 0
  for _, m in ipairs(N.MAZE) do bad[m[2]] = true end
  local wrong = 0
  for from in pairs(R) do for to in pairs(R) do
    local p = not bad[from] and N.path(from, to)
    if p and #p > 1 then
      local n = N.together(from, p); most = math.max(most, n)
      assert(n < #p, "the last move goes alone")
      if n > 1 then for i = 0, n do for j = i, n do      -- moves i+1..j refused
        local at = from
        for k = 1, n do if k <= i or k > j then at = R[at] and R[at][2][p[k][1]] or at end
          if bad[at] then wrong = wrong + 1 end end
      end end end
    end
  end end
  ok(wrong == 0 and most > 5, "a broken batch never strays into the Mire or the maze (up to " .. most .. " together)")
end
if not rawget(_G, "mud") then ok(together >= 6, "the moves of a walk go out together (" .. together .. ")") end
print("ALL PASSED")
