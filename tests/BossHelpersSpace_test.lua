-- BossHelpers space bosses: `boss spawn` / `boss farm` against a small model of the game, with
-- the lines from the logs (request boss list, summons, pursue, look, deaths, what follows).
-- Run from the repo root: lua tests/BossHelpersSpace_test.lua
local now, timers, nextId = 1000, {}, 0
local sent = {}
local respond
function getEpoch() return now end
function cecho(s) LOG = (LOG or "") .. s end
function decho(s) LOG = (LOG or "") .. s end
function send(c) sent[#sent + 1] = c; if respond then respond(c) end end
function alert() end
function deleteLine() end
function tempTimer(d, f) nextId = nextId + 1; timers[nextId] = { at = now + d, f = f }; return nextId end
function killTimer(i) timers[i] = nil end
function tempRegexTrigger() nextId = nextId + 1; return nextId end
function killTrigger() end
function registerNamedEventHandler() end
function registerNamedTimer() end
function deleteNamedTimer() end
function getConnectionInfo() return "ckmud", 4000, true end
local files = {}
function getMudletHomeDir() return "/home" end
function io.exists(f) return files[f] ~= nil end
function table.save(f, t) local c = {}; for k, v in pairs(t) do c[k] = v end; files[f] = c end
function table.load(f, into) for k, v in pairs(files[f]) do into[k] = v end end
Adjustable = { Container = { new = function() return { Inside = {}, show = function() end, hide = function() end } end } }
Geyser = { Label = { new = function() return { setStyleSheet = function() end, echo = function() end } end } }

dofile("packages/BossHelpers/src/BossHelpers.lua")
local B = BossHelpers

local queue = {}
local function say(l) queue[#queue + 1] = l end
local function pump()
  while #queue > 0 do
    local l = table.remove(queue, 1)
    line = l
    B.line(l)
  end
end
local function run(secs)
  local target = now + secs
  pump()
  while true do
    local best, bestId
    for i, t in pairs(timers) do if t.at <= target and (not best or t.at < best.at) then best, bestId = t, i end end
    if not best then break end
    timers[bestId] = nil; now = best.at; best.f(); pump()
  end
  now = target
end
local function ok(cond, what) assert(cond, what); print("OK  " .. what) end
local function count(c) local n = 0; for _, s in ipairs(sent) do if s == c then n = n + 1 end end; return n end

-- real room maps (the boss finder's fixture): "south" has a 👹 right below, "on" stands on it
local MAPS, cur = {}, nil
for l in io.lines("tests/fixtures/bossfind.log") do
  local name = l:match("^## (.+)$")
  if name then cur = name; MAPS[cur] = {} elseif cur then table.insert(MAPS[cur], l) end
end

-- ---------------------------------------------------------------- the game
local LIST = {
  { "Hercule the Champion", 750 }, { "Dabura", 1500 }, { "Broly", 1500 }, { "Tapion", 1500 },
  { "Bio-Marquis", 2000 }, { "Raifujin", 3000 }, { "Super Saiyan Fasha", 3000 }, { "Dark Prince Magus", 5000 },
  { "Myu'jin", 5000 }, { "Golden Cell", 5000 }, { "SSJ Gogeta", 5000 }, { "UI Temporalis", 5000 },
  { "UE Exarion", 5000 }, { "Yamoshi", 7500 }, { "Gojira", 7500 }, { "Beerus", 10000 },
  { "The Gamma Brothers", 15000 }, { "Vegito", 30000 }, { "Dream Devourer", 10000 },
}
-- mobs: { name, key(s), room line, onDeath = function() ... end }
local W
local function reset(opts)
  opts = opts or {}
  W = { tokens = opts.tokens or 5612723, status = opts.status or {}, here = {}, away = {}, spawned = nil,
        summons = 0, kills = {}, chain = opts.chain or {}, inSpace = opts.planet == nil }
  sent, LOG, queue = {}, "", {}
end
local function mob(name, keys, desc, extra)
  local m = { name = name, keys = keys, desc = desc }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end
local function matches(m, key)
  local k, nth = key, 1
  local n, rest = key:match("^(%d+)%.(.+)$")
  if n then nth, k = tonumber(n), rest end
  for _, kk in ipairs(m.keys) do if kk:sub(1, #k) == k then return nth end end
end
local function find(list, key)
  local seen = 0
  for i, m in ipairs(list) do
    local nth = matches(m, key)
    if nth then seen = seen + 1; if seen == nth then return i, m end end
  end
end
local function dies(i)
  local m = table.remove(W.here, i)
  W.kills[#W.kills + 1] = m.name
  if m.last then say(m.last) end
  say(m.name .. " is dead!  R.I.P.")
  for _, item in ipairs(W.drops and W.drops[m.name] or {}) do
    say(m.name .. " drops " .. item .. ".")
    W.floor = W.floor or {}; W.floor[#W.floor + 1] = item
  end
  if m.onDeath then m.onDeath() end
end

-- what each summon puts in the universe (the chains from the logs)
local SUMMON = {
  ["Golden Cell"] = function()
    say("[RAID: Golden Cell] At last...all that I have ever imagined is now mine.")
    W.away = { mob("Golden Cell", { "golden", "cell" }, "[RAID] Golden Cell is standing here.", {
      onDeath = function()
        if not W.chain.seventeen then return end
        -- (2026-12-15) the two 17s; hitting Hell Fighter 17 merges them into Super 17: no death line
        W.here[#W.here + 1] = mob("Hell Fighter 17", { "17", "hell", "fighter" },
          "[RAID] Hell Fighter 17 stands here, smiling the same smile as 17, a faint red glow behind his eyes.", {
          onHit = function()
            say("Hell Fighter 17 asks, 'Two of us. Did you count on that?'")
            W.here = {}
            say("Something rattles loose onto the ground as the merge takes him.")
            if W.chain.seventeen ~= "quiet" then
              say("Dr. Gero exclaims, 'If I go, I am taking this whole room with me!'")
              say("Dr. Gero is dead!  R.I.P.")
            end
            W.here[1] = mob("Super 17", { "17", "super" }, "[RAID] Super 17 is here, fighting YOU!")
          end })
        W.here[#W.here + 1] = mob("Android 17", { "17", "android" }, "[RAID] Android 17 stands here with his hands in his pockets.")
      end }) }
  end,
  ["Tapion"] = function()
    W.away = { mob("Tapion", { "tapion" }, "[BOSS] Tapion is playing his ocarina in the garden here.", {
      last = "[Quest: Tapion] You have no idea what evil you have unsealed, Tester!",
      onDeath = function()
        if W.chain.zamasu then
          say("[Quest: Fused Zamasu] You thought you could seal me forever!")
          table.insert(W.here, 1, mob("Fused Zamasu", { "fused", "zamasu" }, "[BOSS] Fused Zamasu is flying in the sky here."))
        else
          say("[Quest: Hirudegarn] RaaaarRrGGggGg!")
          W.away[#W.away + 1] = mob("Hirudegarn", { "hirudegarn" }, "[BOSS] Hirudegarn is destroying everything in their path here.")
        end
      end }) }
  end,
  ["Bio-Marquis"] = function()
    say("[RAID: Bio-Oozaru Marquis Glacius] Behold the pinnacle of my genius!")
    W.away = { mob("Bio-Oozaru Marquis Glacius", { "bio", "oozaru", "marquis", "glacius" },
      "[RAID] Bio-Oozaru Marquis Glacius is rampaging uncontrollably with his newfound power.", {
      onDeath = function()
        say("A ship's hatch hisses open overhead, and five shadows drop out of it in perfect formation.")
        for _, g in ipairs({ { "Guldo", "stands at the back of the formation" }, { "Jeice", "flicks his white hair" },
            { "Burter", "is here, or he was a moment ago" }, { "Recoome", "cracks his neck" },
            { "Captain Ginyu", "stands with his chest out" } }) do
          W.here[#W.here + 1] = mob(g[1], { g[1]:lower():match("(%S+)$") }, "[RAID] " .. g[1] .. " " .. g[2] .. ".")
        end
      end }) }
  end,
  ["The Gamma Brothers"] = function()
    say("[RAID: Gamma-1] The Red Ribbon Army shall heroically defend the Galaxy!")
    local function cell()
      W.here[#W.here + 1] = mob("Cell Max's Exposed Cranium", { "cell", "max", "cranium" }, "[RAID] Cell Max's Exposed Cranium pulses here.", {
        onDeath = function()
          W.here[#W.here + 1] = mob("Cell Max", { "cell", "max" }, "[RAID] Cell Max is here, fighting YOU!")
          for _ = 1, 3 do W.here[#W.here + 1] = mob("a Cell Max Junior", { "cell", "max", "junior" }, "[RAID] [3] a Cell Max Junior is here, fighting YOU!") end
        end })
    end
    W.away = {
      mob("Gamma-2", { "gamma" }, "[RAID] Gamma-2 is striking a heroic pose here.", { last = "[RAID: Gamma-2] I'll save the galaxy with noble sacrifice Tester!" }),
      mob("Gamma-1", { "gamma" }, "[RAID] Gamma-1 is flying here, their cape blowing majestically in the wind.", {
        onDeath = function() if W.chain.cellmax then cell() end end }),
    }
  end,
  ["Dabura"] = function()
    W.away = { mob("Demon King Dabura", { "dabura", "demon", "king" }, "[BOSS] Demon King Dabura aura glows with malevolent power here.", {
      onDeath = function()
        say("[Quest: Majin Vegeta] With this power I can finally put those Earthlings in their place!")
        say("[Quest: Majin Vegeta] Come face me if you dare!")
        W.away[#W.away + 1] = mob("Majin Vegeta", { "majin", "vegeta" }, "[BOSS] Majin Vegeta stands here emitting imense energy.")
      end }) }
  end,
  -- pursue can't sense Lavos: he's only on the space map, one room south
  ["Dream Devourer"] = function()
    W.mapBoss = mob("Lavos the Dream Devourer", { "lavos", "dream", "devourer" }, "[RAID] Lavos the Dream Devourer is absorbing ki here.")
  end,
  ["Vegito"] = function()
    local forms = { "Vegito", "SSJ Vegito", "SSJ2 Vegito", "SSJ3 Vegito", "SSJG Vegito", "SSJB Vegito" }
    local function form(i)
      return mob(forms[i], { "vegito" }, "[RAID] " .. forms[i] .. " is standing here.", {
        onDeath = function() if forms[i + 1] then table.insert(W.here, 1, form(i + 1)) end end })
    end
    W.away = { form(1) }
  end,
  ["Dark Prince Magus"] = function()
    W.away = { mob("Magus the Dark Prince", { "magus" }, "[BOSS] Magus the Dark Prince stands here with scythe in hand.", {
      onDeath = function()
        W.inSpace = false   -- the crags are on a planet
        W.away[#W.away + 1] = mob("Shadow Lord Draza", { "draza" }, "[BOSS] Shadow Lord Draza cracks their knuckles here.", {
          onDeath = function()
            W.away[#W.away + 1] = mob("(Super) Shadow Lord Draza", { "draza" }, "[BOSS] (Super) Shadow Lord Draza is standing here.")
          end })
      end }) }
  end,
}

respond = function(c)
  if c == "request boss" then
    say("Available Boss Spawns (sorted by cost):")
    say("o------------------------------------------------------------o")
    say("  #   Boss Name            Tokens   Status")
    say("o------------------------------------------------------------o")
    for i, r in ipairs(LIST) do
      local cost = tostring(r[2]):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
      say(string.format(" [%2d] %-20s %-8s %s", i, r[1], cost, W.status[r[1]] or "Available"))
    end
    say("o------------------------------------------------------------o")
    say("You have " .. W.tokens .. " tokens available.")
    say("Syntax: request boss <number>")
    return say("Request failed. Your tokens are not consumed.")
  end
  local n = c:match("^request boss (%d+)$")
  if n then
    local r = LIST[tonumber(n)]
    if W.status[r[1]] == "Already Spawned" then
      say(r[1] .. " is already spawned in the game. Wait for it to be defeated first.")
      return say("Request failed. Your tokens are not consumed.")
    end
    W.tokens, W.summons = W.tokens - r[2], W.summons + 1
    W.spawned = r[1]
    say("[EVENT: Tester] Tester has summoned " .. r[1] .. " into the Universe!")
    say(("You successfully summon %s in Space for %s tokens!"):format(r[1], r[2]))
    say("You spend " .. r[2] .. " tokens for the request.")
    return SUMMON[r[1]]()
  end
  local key = c:match("^pursue (.+)$")
  if key then
    for _, h in ipairs(W.here) do if h.onMe then return say("You can not concentrate while fighting.") end end
    if W.rivalOnPursue then
      local r = W.rivalOnPursue; W.rivalOnPursue = nil
      say("You begin tracking " .. key .. "'s ki...")
      say("The sky splits open as " .. r .. " crashes down upon you, wreathed in a blazing aura!")
      W.here[#W.here + 1] = mob(r, { r:match("^(%S+)"):lower() }, r .. " is here, fighting YOU!", { onMe = true, rival = true })
      return
    end
    local i, m = find(W.here, key)
    if m then return say("You're already in the same room!!") end
    i, m = find(W.away, key)
    if not m then return say("You sense no ki.") end
    say("You begin tracking " .. m.name .. "'s ki...")
    -- arrive: everything away is in one room out there (the model keeps it simple)
    for _, a in ipairs(W.away) do W.here[#W.here + 1] = a end
    W.away = {}
    for _, h in ipairs(W.here) do say(h.desc) end
    return say("You have successfully tracked down " .. m.name .. "!")
  end
  if c == "crecall" then W.inSpace = false; say("Galactic Patrol Clan Hall"); return say("Gravity: Normal    Regen: Normal") end
  if c == "leave" then
    W.inSpace = true
    say("You fly up into the air.")
    say("The dark expanse of space"); say("Gravity: Vacuum    Regen: Normal")
    return say("You can 'land' here.")
  end
  if c == "look" and W.mapBoss then
    for _, l in ipairs(MAPS.south) do say(l) end
    return
  end
  if c == "s" and W.mapBoss then
    W.here[#W.here + 1] = W.mapBoss; W.mapBoss = nil
    for _, l in ipairs(MAPS.on) do say(l) end
    return say("[RAID] Lavos the Dream Devourer is absorbing ki here.")
  end
  -- a crowded fight: whoever fights you shows in the prompt at once, the room only 3 s later
  if c == "look" and W.lagLook then
    -- (in the log everything in the room was on us)
    local h = W.here[1]
    if h then say("[Target: " .. h.name .. "] [Rage: 48%]"); say(" " .. h.name .. " -> You: 9 hits [6.071m]") end
    local lines = { W.inSpace and "The dark expanse of space" or "Kadan Castle: Inner Grounds", "Status:  Normal" }
    for _, h in ipairs(W.here) do lines[#lines + 1] = h.desc end
    tempTimer(3, function() for _, l in ipairs(lines) do say(l) end end)
    return
  end
  if c == "look" then
    say(W.inSpace and "The dark expanse of space" or "Kadan Castle: Inner Grounds")
    say("Status:  Normal")
    say(W.inSpace and "Gravity: Vacuum    Regen: Normal" or "Gravity: Normal    Regen: Normal")
    for _, h in ipairs(W.here) do say(h.desc) end
    return
  end
  key = c:match("^kill (.+)$") or c:match("^de (.+)$")
  if key then
    W.attacks = (W.attacks or 0) + 1
    local i, m = find(W.here, key)
    if not i then return say(key:sub(1, 1):upper() .. key:sub(2) .. " who?") end
    if m.onHit then local f = m.onHit; m.onHit = nil; return f() end
    if m.rival then
      -- rivals are tough: the first hit doesn't do it; one that moves off has to be sensed
      m.hits = (m.hits or 0) + 1
      if m.runs and m.hits == 1 then table.remove(W.here, i); W.rivalAway = m; return say(m.name .. " flies off!") end
      if m.hits < 2 then return end
    end
    return dies(i)
  end
  local skey = c:match("^sense (.+)$")
  if skey then
    W.sensed = (W.sensed or 0) + 1
    if W.rivalAway then W.here[#W.here + 1] = W.rivalAway; W.rivalAway = nil; return say("You sense " .. skey .. " nearby and close in.") end
    return
  end
  if c:match("^get ") then
    W.gets = W.gets or {}
    W.gets[#W.gets + 1] = (W.where or "here") .. ":" .. c
    if W.drops then
      for _, item in ipairs(W.floor or {}) do say("You get " .. item .. ".") end
      W.floor = {}
      return
    end
    return say("You get a Celestial Diamond Gemstone.")
  end
end

-- ---------------------------------------------------------------- parsing
ok(B.sbParseRow(" [ 1] Hercule the Champion 750      Available").name == "Hercule the Champion"
   and B.sbParseRow(" [ 1] Hercule the Champion 750      Available").cost == 750, "list row: a 20-letter name touching the cost")
ok(B.sbParseRow(" [10] Golden Cell          5,000    Available").cost == 5000
   and B.sbParseRow(" [ 2] Dabura               1,500    Already Spawned").status == "Already Spawned", "list row: cost and status")
local rows = {}
for i, r in ipairs(LIST) do rows[i] = { n = i, name = r[1] } end
ok(B.sbPick(rows, "golden cell").n == 10 and B.sbPick(rows, "gamma").n == 17 and B.sbPick(rows, "17").n == 17
   and B.sbPick(rows, "tapion").n == 4, "picks by name, start of the name, part of it or number")
ok(B.sbPick(rows, "s") == nil and B.sbPick(rows, "ssj").name == "SSJ Gogeta", "'s' starts several names: asks to be exact; 'ssj' is SSJ Gogeta")
ok(B.sbRoomBoss("[RAID] Guldo stands at the back of the formation.", {}) == "Guldo"
   and B.sbRoomBoss("[RAID] Bio-Oozaru Marquis Glacius is rampaging uncontrollably.", {}) == "Bio-Oozaru Marquis Glacius"
   and B.sbRoomBoss("[BOSS] (Super) Shadow Lord Draza is standing here.", {}) == "(Super) Shadow Lord Draza"
   and B.sbRoomBoss("[RAID] [3] a Cell Max Junior is here, fighting YOU!", { "Cell Max Junior" }) == "Cell Max Junior",
   "room boss names from [RAID] / [BOSS] lines")

-- ---------------------------------------------------------------- runs
-- Golden Cell three times, a gemstone after each
reset()
B.command("attack", "de")
B.command("loot", "gemstone")
B.command("farm", "golden cell 3")
run(200)
ok(W.summons == 3 and #W.kills == 3 and count("get gemstone") == 3 and count("request boss 10") == 3,
   "farm golden cell 3: three summons, three kills, a gemstone each")
ok(not B.sbRunning() and sent[#sent] == "look", "then stops (after a last look round)")
ok(count("pursue golden") == 3 and count("de golden") == 3, "pursue golden, de golden (boss attack de)")

-- boss spawn with a number of runs, by name and by list number
reset()
B.command("spawn", "golden cell 2")
run(200)
ok(W.summons == 2 and #W.kills == 2 and not B.sbRunning() and LOG:find("(2/2)", 1, true), "boss spawn golden cell 2: two runs, then stops")
reset()
B.command("spawn", "10 3")
run(300)
ok(W.summons == 3 and count("request boss 10") == 3, "boss spawn 10 3: boss #10 three times")
reset()
B.command("spawn", "10")
run(200)
ok(W.summons == 1, "boss spawn 10: boss #10 once")

-- on a planet: off to space first (crecall;leave), then the summon
reset({ planet = true })
B.command("spawn", "golden")
run(120)
local ci, ri
for i, c in ipairs(sent) do if c == "leave" then ci = i end; if c == "request boss 10" then ri = i end end
ok(count("crecall") == 1 and ci and ri and ci < ri and #W.kills == 1, "on a planet: crecall, leave, then request boss 10: " .. table.concat(sent, "|"))
-- in space already: no crecall
reset()
B.command("spawn", "golden")
run(120)
ok(count("crecall") == 0 and #W.kills == 1, "already in space: straight to the summon")
-- a farm run that ends on a planet (Magus's crags): back to space before the next summon
reset()
B.command("farm", "magus 2")
run(600)
ok(W.summons == 2 and count("crecall") == 1 and count("leave") == 1, "farm magus 2: back to space after the crags, before the second summon")
-- can't get to space: stops
reset({ planet = true })
B.command("space", "nowhere")
B.command("spawn", "golden")
run(60)
ok(W.summons == 0 and LOG:find("Couldn't get to space (nowhere", 1, true) and not B.sbRunning(), "can't get to space: stops and says how to change it")
B.command("space", "crecall;leave")

-- Golden Cell: Hell Fighter 17 merges with Android 17 into Super 17 (no death line): moves on
reset({ chain = { seventeen = true } })
B.command("spawn", "golden")
run(300)
ok(W.kills[1] == "Golden Cell" and W.kills[2] == "Super 17" and #W.here == 0 and not B.sbRunning(),
   "Golden Cell, then the 17s merge into Super 17 (Dr. Gero dies): Super 17 killed: " .. table.concat(W.kills, ", "))
-- the same merge with nothing dying: the 45 s look notices Hell Fighter 17 is gone
reset({ chain = { seventeen = "quiet" } })
B.command("spawn", "golden")
run(300)
ok(W.kills[2] == "Super 17" and LOG:find("Hell Fighter 17 isn't here any more", 1, true) and not B.sbRunning(),
   "merge with no death line: the look 45 s in notices, Super 17 killed")

-- (Vorricer, 16 December) in a crowded fight the look came back after its 2 s: "done" with Super 17
-- still fighting, and his drops never picked up. The prompt says who is on us: fight them, then loot.
reset({ chain = { seventeen = true } })
W.lagLook = true
B.command("spawn", "golden")
run(300)
ok(W.kills[#W.kills] == "Super 17" and not LOG:find("followers done: 1 kills", 1, true) and LOG:find("Super 17 is still fighting you", 1, true),
   "late look, Super 17 on us: fought to the end: " .. table.concat(W.kills, ", "))
local lastKill, gotAfter = 0, false
for i, c in ipairs(sent) do if c == "de 17" or c == "kill 17" then lastKill = i end end
for i, c in ipairs(sent) do if i > lastKill and c:match("^get ") then gotAfter = true end end
ok(gotAfter and not B.sbRunning(), "and his drops picked up after")

-- the end of a run lists what was picked up, by the boss that dropped it; Legendary and Celestial
-- versions are their own lines; "Super 17 drops his weight onto his back foot" is a move, not loot
reset({ chain = { seventeen = true } })
W.drops = {
  ["Golden Cell"] = { "Perfect Energy Core", "Perfect Energy Core (Legendary)", "a Celestial Diamond Gemstone",
    "Black and Gold Reinforced Talons (Celestial)", "Black and Gold Reinforced Talons" },
  ["Super 17"] = { "Super 17's Combat Gauntlets [Set]", "a red Z orb", "a Celestial Diamond Gemstone" },
}
say("Super 17 drops his weight onto his back foot and lifts one knee.")
B.command("farm", "golden 2")
run(900)
local tail = (LOG:match("Loot from.*$") or ""):gsub("<[%d,:]*>", ""):gsub("<r>", "")
local gc, s17 = tail:find("  Golden Cell:\n", 1, true), tail:find("  Super 17:\n", 1, true)
ok(not B.sbRunning() and tail:find("Loot from 2 runs (16 items):", 1, true) and gc and s17 and gc < s17
   and tail:find("2x Perfect Energy Core\n", 1, true) and tail:find("2x Perfect Energy Core (Legendary)", 1, true)
   and tail:find("2x Black and Gold Reinforced Talons\n", 1, true) and tail:find("2x Black and Gold Reinforced Talons (Celestial)", 1, true)
   and tail:find("2x Super 17's Combat Gauntlets [Set]", 1, true) and tail:find("2x red Z orb", 1, true)
   and not tail:find("Other", 1, true) and not tail:find("weight", 1, true),
   "loot summary by boss, Legendary/Celestial apart:\n" .. tail)
local _, gems = tail:gsub("2x Celestial Diamond Gemstone", "")
ok(gems == 2, "the gemstone under each boss that dropped it")
ok(LOG:find("Done", 1, true) < LOG:find("Loot from", 1, true), "the summary comes after Done")
-- in Mudlet the item keeps the game's colours (copy2decho of the "You get" line), "a" dropped
do
  local runL = { loot = {} }
  color_table = { white = { 255, 255, 255 } }
  copy2decho = function(s) return s == "a Celestial Diamond Gemstone" and "<255,215,0:0,0,0>a Celestial Diamond Gemstone<r>" or "" end
  deselect = function() end
  B.sbLootLine(runL, "Golden Cell is dead!  R.I.P.")
  B.sbLootLine(runL, "Golden Cell drops a Celestial Diamond Gemstone.")
  B.sbLootLine(runL, "You get a Celestial Diamond Gemstone.")
  LOG = ""
  B.sbLootSummary(runL.loot, 1)
  ok(LOG:find("1x <r><255,215,0:0,0,0>Celestial Diamond Gemstone<r>", 1, true), "Mudlet: the item in the game's colour: " .. LOG)
  color_table, copy2decho, deselect = nil, nil, nil
end

-- updated or uninstalled mid-farm: says where it stopped and lists the loot so far
reset({ chain = { seventeen = true } })
W.drops = { ["Golden Cell"] = { "Perfect Energy Core" } }
B.command("farm", "golden 3")
for _ = 1, 300 do if LOG:find("(1/3)", 1, true) then break end run(1) end
B.onUninstall("sysUninstallPackage", "Autolearn")
ok(B.sbRunning(), "another package uninstalled: the run goes on")
LOG = ""
B.onUninstall("sysUninstallPackage", "BossHelpers")
local u = LOG:gsub("<[%d,:]*>", ""):gsub("<r>", ""):gsub("<%a+>", "")
ok(not B.sbRunning() and u:find("the run stopped at 1/3", 1, true) and u:find("Loot from this run (1 item)", 1, true)
   and u:find("1x Perfect Energy Core", 1, true), "updated mid-farm: where it stopped, and the loot so far:\n" .. u)
B.onUninstall("sysUninstallPackage", "BossHelpers")
ok(true, "uninstalled with nothing running: quiet")

-- Gumshoe's repeat waits for a boss run: held when it's about to start a case, released at the end
reset()
local held, released = {}, {}
gum = { hold = function(who, secs) held[#held + 1] = who .. ":" .. tostring(secs) end, release = function(who) released[#released + 1] = who end }
B.onGumshoeStarting()
ok(#held == 0, "no boss run: Gumshoe isn't held")
B.command("farm", "golden 2")
run(5)
B.onGumshoeStarting()
ok(held[1] == "BossHelpers:21600" and #released == 0, "farm going: Gumshoe held (" .. tostring(held[1]) .. ")")
run(600)
ok(not B.sbRunning() and released[1] == "BossHelpers", "farm done: Gumshoe released")
B.command("farm", "golden 2")
run(5)
B.onGumshoeStarting()
B.command("stop")
ok(released[2] == "BossHelpers", "boss stop releases it too")
gum = nil

-- a rival jumps you on the way to the boss: fight it first, then pursue again
reset()
W.rivalOnPursue = "Xyran the Saiba"
B.command("spawn", "golden")
run(200)
ok(W.kills[1] == "Xyran the Saiba" and W.kills[2] == "Golden Cell" and count("pursue golden") == 2 and count(B.sbAttack .. " xyran") >= 2,
   "rival on the way: hit every 15 s until dead, then pursue the boss again: " .. table.concat(W.kills, ", "))
ok(LOG:find("Rival Xyran the Saiba: fighting it first", 1, true) and not B.sbRunning(), "says so, and the run finishes")

-- a rival mid-fight with the boss: rival first, then back to the boss in the room
reset()
local realG = SUMMON["Golden Cell"]
SUMMON["Golden Cell"] = function()
  W.away = { mob("Golden Cell", { "golden", "cell" }, "[RAID] Golden Cell is standing here.", {
    onHit = function()
      say("Zhilo the Konatsu flies out of nowhere and attacks you!")
      W.here[#W.here + 1] = mob("Zhilo the Konatsu", { "zhilo" }, "Zhilo the Konatsu is here, fighting YOU!", { onMe = true, rival = true, runs = true })
    end }) }
end
B.command("spawn", "golden")
run(300)
SUMMON["Golden Cell"] = realG
ok(W.kills[1] == "Zhilo the Konatsu" and W.kills[2] == "Golden Cell" and (W.sensed or 0) >= 1,
   "rival mid-fight: fought first (sensed when it flew off), then the boss: " .. table.concat(W.kills, ", "))

-- a nemesis counts too; someone else's rival doesn't
ok(B.sbRivalName("The air falls deathly still. A crushing killing intent washes over you as Vacuole the Bio-Android descends, eyes locked on you alone!") == "Vacuole the Bio-Android"
   and B.sbRivalName("The sky splits open as Thebe the Namek crashes down upon Someone, wreathed in a blazing aura!") == nil
   and B.sbRivalName("Gloop the Majin summons a column of divine fire that crashes down upon you from above!") == nil,
   "nemesis line counts; a rival on someone else and a boss's fire attack don't")

-- Tapion: Hirudegarn after him, somewhere else
reset()
B.command("spawn", "tapion")
run(120)
ok(W.kills[1] == "Tapion" and W.kills[2] == "Hirudegarn" and count("pursue hirud") == 1, "Tapion, then pursue Hirudegarn and kill him")
local gi, pi
for i, c in ipairs(sent) do if c == "get gemstone" and not gi then gi = i end; if c == "pursue hirud" then pi = i end end
ok(gi and pi and gi < pi and count("get gemstone") == 2, "loot after each kill: Tapion's before flying off after Hirudegarn, then Hirudegarn's")
-- Tapion: Fused Zamasu right there
reset({ chain = { zamasu = true } })
B.command("spawn", "tapion")
run(120)
ok(W.kills[2] == "Fused Zamasu" and count("pursue hirud") == 0, "Tapion, then Fused Zamasu in the room")

-- Bio-Marquis: the Ginyu Force drops in
reset()
B.command("spawn", "bio")
run(200)
ok(#W.kills == 6 and W.kills[6] == "Captain Ginyu", "Bio-Marquis, then all five of the Ginyu Force: " .. table.concat(W.kills, ", "))

-- The Gamma Brothers share a keyword; Cell Max and his Juniors after them
reset({ chain = { cellmax = true } })
B.command("spawn", "gamma")
run(300)
local juniors = 0
for _, k in ipairs(W.kills) do if k == "a Cell Max Junior" then juniors = juniors + 1 end end
ok(W.kills[1] == "Gamma-2" and W.kills[2] == "Gamma-1" and juniors == 3 and #W.here == 0,
   "Gamma-2, Gamma-1, the Cranium, Cell Max and three Juniors: " .. table.concat(W.kills, ", "))

-- Dabura: Majin Vegeta, announced on the quest channel, pursued
reset()
B.command("spawn", "dabura")
run(120)
ok(W.kills[1] == "Demon King Dabura" and W.kills[2] == "Majin Vegeta" and count("pursue majin") == 1, "Dabura, then pursue Majin Vegeta: " .. table.concat(W.kills, ", "))

-- Vegito: six forms in one place
reset()
B.command("spawn", "vegito")
run(300)
ok(#W.kills == 6 and W.kills[6] == "SSJB Vegito", "Vegito and all five forms after it")

-- Dark Prince Magus: Draza waits elsewhere unannounced, then his Super form
reset()
B.command("spawn", "magus")
run(300)
ok(W.kills[2] == "Shadow Lord Draza" and W.kills[3] == "(Super) Shadow Lord Draza" and count("pursue 2.draza") >= 1,
   "Magus, then pursue draza and 2.draza: " .. table.concat(W.kills, ", "))

-- a pursuit cut short by a fight: fight it, then pursue again
reset({ chain = { zamasu = true } })
B.command("spawn", "golden")
W.here = { mob("Fused Zamasu", { "fused", "zamasu" }, "[BOSS] Fused Zamasu is here, fighting YOU!", { onMe = true }) }
run(120)
ok(W.kills[1] == "Fused Zamasu" and W.kills[2] == "Golden Cell", "attacked while pursuing: kills the attacker, then pursues again: " .. table.concat(W.kills, ", "))
B.command("stop")

-- Dream Devourer: pursue can't sense Lavos, so walk the map to the 👹 (boss find), then fight
reset()
B.command("spawn", "dream devourer")
run(120)
ok(count("pursue lavos") == 0 and count("s") == 1 and W.kills[1] == "Lavos the Dream Devourer" and not B.hunt,
   "Dream Devourer: found on the map like boss find, then killed: " .. table.concat(sent, "|"))

-- any boss pursue can't sense: falls back to the map
reset()
local real = SUMMON["Golden Cell"]
SUMMON["Golden Cell"] = function() W.mapBoss = mob("Golden Cell", { "golden", "cell" }, "[RAID] Golden Cell is standing here.") end
B.command("spawn", "golden")
run(120)
SUMMON["Golden Cell"] = real
ok(count("pursue golden") == 1 and count("s") == 1 and W.kills[1] == "Golden Cell", "pursue says no ki: falls back to the map: " .. table.concat(sent, "|"))

-- someone else's raid on the channel during a Golden Cell run: not chased
reset()
B.command("spawn", "golden")
run(1)
say("[Quest: Fused Zamasu] You thought you could seal me forever!")
say("[RAID: Gamma-1] The Red Ribbon Army shall heroically defend the Galaxy!")
run(120)
ok(#W.kills == 1 and count("pursue zamasu") == 0 and count("pursue gamma") == 0, "other players' raids on the channel aren't chased")

-- ---------------------------------------------------------------- the list says no
reset({ status = { ["Tapion"] = "Already Spawned" } })
B.command("spawn", "tapion")
run(5)
ok(W.summons == 0 and LOG:find("already spawned: looking again in 60", 1, true), "already spawned: waits a minute")
W.status["Tapion"] = nil
run(70)
ok(W.summons == 1 and W.kills[1] == "Tapion", "then summons it once it's free")
B.command("stop")
reset({ status = { ["Dabura"] = "R1 Required" } })
B.command("spawn", "dabura")
run(5)
ok(W.summons == 0 and LOG:find("Dabura: R1 Required", 1, true) and not B.sbRunning(), "R1 Required: says so, stops")
reset({ tokens = 1000 })
B.command("spawn", "golden")
run(5)
ok(W.summons == 0 and LOG:find("Not enough tokens for Golden Cell", 1, true), "not enough tokens: stops")
reset({ tokens = 12000 })
B.command("farm", "golden")
run(300)
ok(W.summons == 2 and LOG:find("Not enough tokens", 1, true), "farm until the tokens run out (2 x 5,000 of 12,000)")
reset()
B.command("spawn", "nobody")
run(5)
ok(W.summons == 0 and LOG:find("No space boss called 'nobody'", 1, true), "unknown name: says so")

-- default loot: get all after every kill
reset()
B.sbLoot = { "all" }
B.command("spawn", "bio")
run(200)
ok(count("get all") == 6, "default: get all after each of the six kills")
B.command("loot", "off")
reset()
B.command("spawn", "golden")
run(120)
ok(count("get all") == 0 and #W.kills == 1, "boss loot off: nothing picked up")
B.command("loot", "gemstone")

-- boss stop mid-run
reset()
B.command("farm", "golden")
run(1)
B.command("stop")
local before = #sent
run(60)
ok(not B.sbRunning() and #sent == before, "boss stop: nothing more is sent")

-- settings are saved
ok(files["/home/BossHelpers.lua"].sbAttack == "de" and files["/home/BossHelpers.lua"].sbLoot[1] == "gemstone"
   and files["/home/BossHelpers.lua"].sbSpace == "crecall;leave", "boss attack, boss loot and boss space are saved")

print("BossHelpers space bosses: ALL PASSED")
