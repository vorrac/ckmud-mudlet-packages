-- DR2: the Second Demon Realm (dr2): the two quests of Hollowroot. Type `dr2 help`.
--   dr2 bell   the young Kaioshin woman's seed bell: 1,000,000 zenni to the Gendarmerie desk
--              sergeant, a prayer with the elder on Elder Lane, and ring it under its arm. Sir Warp
--              then lets you through his wormhole.
--   dr2 start  the temple keeper's quest, The Empty Cradle: the vault's word, the bough, Nalen; the
--              three leads (the Kraken's bell, the Grove's cutting, the fort's ledger); the
--              boathouse, the old reader, the flooded way, the sleeping grafts and Gaharu.
--   dr2 camp   Camp Blackgut, after The Empty Cradle: the uniform and the tag, then the five captains'
--              favours, to Gubb's discharge. The collar tag (look tag) says which job is on.
--   dr2 stu    Majin Stu in the inner laboratory (a raid boss), then the report to the keeper; after that, Stu again.
--   dr2 tamagami Tamagami Number Two in the vault under Camp Blackgut (a raid boss), for the Two-Star Ball.
--   dr2 gaharu Gaharu again, after The Empty Cradle: a cutting soaked and grafted first, for celestial loot.
--   dr2 fisher the old fisher's side of Brinemaw: the net, the bait and the Kraken once more.
-- The temple token (look token) and the keeper say where the quest is, so `dr2 start` carries on from
-- any step. Lines, commands and walks come from Vorricer's own run (20-26 December 2026 logs).
-- Trips start with `use wrapper;w;enter` (Duu's Golden Wrapper to Sir Warp's Tail, his wormhole west
-- of it): `dr2 travel` sets another way.
-- Is there a saved file? Mudlet has io.open and io.exists; the CKMud clients only io.exists
local function fileExists(path)
  if type(io) ~= "table" or type(path) ~= "string" then return false end
  if type(io.exists) == "function" then
    local ok, there = pcall(io.exists, path)
    if ok and there then return true end
  end
  if type(io.open) == "function" then
    local ok, h = pcall(io.open, path)
    if ok and h then if type(h) == "userdata" or type(h) == "table" then pcall(function() h:close() end) end; return true end
  end
  return false
end

dr2 = dr2 or {}
local G = dr2
-- reinstalled or updated mid-run: the old copy's timers and triggers would still fire into this one.
-- Each copy keeps the ones it makes and the next
-- copy to load kills them, so an update stops a run in progress (start it again).
if type(G._kill) == "function" then pcall(G._kill) end
-- the real functions, looked up when called (written before the locals below hide the names)
local MUD = {
  tempTimer = function(...) return tempTimer(...) end, killTimer = function(...) return killTimer(...) end,
  tempTrigger = function(...) return tempTrigger(...) end, tempRegexTrigger = function(...) return tempRegexTrigger(...) end,
  killTrigger = function(...) return killTrigger(...) end,
}
local tempTimer, killTimer, tempTrigger, tempRegexTrigger, killTrigger
do
  local timers, trigs = {}, {}
  tempTimer = function(secs, fn, rep)
    local id
    if type(fn) == "function" and not rep then
      id = MUD.tempTimer(secs, function(...) if id then timers[id] = nil end; return fn(...) end)
    else id = MUD.tempTimer(secs, fn, rep) end
    if id then timers[id] = true end
    return id
  end
  killTimer = function(id) if id then timers[id] = nil end; return MUD.killTimer(id) end
  tempTrigger = function(...) local id = MUD.tempTrigger(...); if id then trigs[id] = true end; return id end
  tempRegexTrigger = function(...) local id = MUD.tempRegexTrigger(...); if id then trigs[id] = true end; return id end
  killTrigger = function(id) if id then trigs[id] = nil end; return MUD.killTrigger(id) end
  G._kill = function()
    for id in pairs(timers) do pcall(MUD.killTimer, id) end
    for id in pairs(trigs) do pcall(MUD.killTrigger, id) end
    timers, trigs = {}, {}
  end
end
G.VERSION = "1.4.3"

G.attack = G.attack or "kill"                     -- starts each fight: `<attack> <keyword>`
G.travel = G.travel or "use wrapper;w;enter"      -- from anywhere to the Second Demon Realm's map
local FILE = (type(getMudletHomeDir) == "function" and getMudletHomeDir() or ".") .. "/dr2.lua"
G.progress = G.progress or {}                     -- [character] = { grafts = { crown = true, ... } }

-- Colours. Mudlet's cecho knows every colour name; the CKMud clients don't (the iOS app drops every
-- tag, the web and desktop client knows seven and prints the rest), but both draw ANSI colour codes.
-- So there the colour tags become ANSI (Mudlet's own RGB values) and go out through echo; anything
-- else in <...> (<cmd>, <job>: placeholders in the help) stays as it is. Mudlet has color_table, the
-- clients don't.
local COLORS = {
  white = { 255, 255, 255 }, yellow = { 255, 255, 0 }, cyan = { 0, 255, 255 }, grey = { 190, 190, 190 },
  gray = { 190, 190, 190 }, green = { 0, 255, 0 }, red = { 255, 0, 0 }, dim_gray = { 105, 105, 105 },
  dim_grey = { 105, 105, 105 }, light_gray = { 211, 211, 211 }, light_grey = { 211, 211, 211 },
  dark_gray = { 169, 169, 169 }, dark_grey = { 169, 169, 169 }, slate_grey = { 112, 128, 144 },
  slate_gray = { 112, 128, 144 }, orange = { 255, 165, 0 }, dark_orange = { 255, 140, 0 },
  magenta = { 255, 0, 255 }, purple = { 160, 32, 240 }, blue = { 0, 0, 255 }, sky_blue = { 135, 206, 235 },
  light_blue = { 173, 216, 230 }, dark_green = { 0, 100, 0 }, light_green = { 144, 238, 144 },
  gold = { 255, 215, 0 }, pink = { 255, 192, 203 }, brown = { 165, 42, 42 }, black = { 0, 0, 0 },
  ansi_white = { 192, 192, 192 }, ansi_yellow = { 179, 179, 0 }, ansi_cyan = { 0, 179, 179 },
  ansi_green = { 0, 179, 0 }, ansi_red = { 179, 0, 0 }, ansi_light_black = { 128, 128, 128 },
}
local function rgb(name)
  local c = COLORS[name]
  if c then return c end
  local h = name:match("^#(%x%x%x%x%x%x)$")
  if h then return { tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16) } end
end
function G.toAnsi(text)
  local used = false
  local out = text:gsub("<([#%w_]*):?([#%w_]*)>", function(fg, bg)
    if fg == "reset" or fg == "/" then used = true; return "\27[0m" end
    local f, b = fg ~= "" and rgb(fg), bg ~= "" and rgb(bg)
    if (fg ~= "" and not f) or (bg ~= "" and not b) or not (f or b) then return nil end   -- not a colour: as it is
    used = true
    return (f and ("\27[38;2;" .. table.concat(f, ";") .. "m") or "") .. (b and ("\27[48;2;" .. table.concat(b, ";") .. "m") or "")
  end)
  if used then
    -- the colour ends with each message, as in Mudlet (the clients carry it over to the next line)
    local body, nl = out:match("^(.-)(\n*)$")
    out = body .. "\27[0m" .. nl
  end
  return out
end
local function onClient() return type(rawget(_G, "color_table")) ~= "table" and type(echo) == "function" end
local function out(text)
  if onClient() then return echo(G.toAnsi(text)) end
  cecho(text)
end
G.out = out
local function info(color, msg) out("\n<" .. color .. ">[dr2] " .. msg .. "\n") end
G.info = info
local function save()
  if type(table.save) == "function" then
    pcall(table.save, FILE, { attack = G.attack, travel = G.travel, progress = G.progress })
  end
end
do
  local t = {}
  if type(table.load) == "function" and fileExists(FILE) then pcall(table.load, FILE, t) end
  if t.attack then G.attack = t.attack end
  if t.travel then G.travel = t.travel end
  if type(t.progress) == "table" then G.progress = t.progress end
end

local unpack = unpack or table.unpack
local function has(l, s) return l:find(s, 1, true) ~= nil end
-- The raw `msdp` table (Mudlet's, or the CKMud clients' built-in one, which can't run the MSDP package)
local function rawMsdp(k)
  local m = rawget(_G, "msdp")
  if type(m) ~= "table" then return nil end
  local ok, v = pcall(function() return m[k] end)
  if ok and v ~= nil and v ~= "" then return v end
end
-- The profile's last word ("CKMUD Vorricer"): the server no longer sends CHARACTER_NAME
local function profileName()
  if type(getProfileName) ~= "function" then return nil end
  local ok, p = pcall(getProfileName)
  return ok and type(p) == "string" and p:match("(%S+)%s*$") or nil
end
local function me()
  local M = rawget(_G, "MSDP")
  local n = type(M) == "table" and M.Player and M.Player.name
  if n and n ~= "" then return n end
  return rawMsdp("CHARACTER_NAME") or profileName()
end
local function mine()
  local who = me() or "?"
  G.progress[who] = G.progress[who] or {}
  local p = G.progress[who]
  p.grafts = p.grafts or {}
  return p
end

-- ---------------------------------------------------------------- waiting for lines
-- run.watch[key] = { pats = { { pattern, fn } }, timer }: every line goes past each one. A pattern
-- starting with ^ is a Lua pattern, anything else is plain text. fn returns "keep" to go on watching.
local run = { watch = {} }
G.run = function() return run end
G.held = G.held or {}
local function line(l, pats)
  for i, p in ipairs(pats) do
    local test, fn = p[1], p[2]
    local caps
    if type(test) == "function" then
      if test(l) then caps = {} end
    elseif test:sub(1, 1) == "^" then
      local m = { l:match(test) }
      if m[1] ~= nil then caps = m end
    elseif has(l, test) then
      caps = {}
    end
    if caps then return i, fn, caps end
  end
end
local function unwatch(key)
  local w = run.watch[key]
  if w and w.timer then killTimer(w.timer) end
  run.watch[key] = nil
end
local function clearAll()
  for k in pairs(run.watch) do unwatch(k) end
  for _, t in pairs(run.timers or {}) do killTimer(t) end
  run.timers = {}
  run.onRoom, run.heard = nil, nil
  if run.list then run.list.stop(); run.list = nil end
  if run.walk then run.walk.stop(); run.walk = nil end
end
local function after(key, secs, fn)
  run.timers = run.timers or {}
  if run.timers[key] then killTimer(run.timers[key]) end
  run.timers[key] = tempTimer(secs, function() run.timers[key] = nil; if run.active then fn() end end)
end
local function watch(key, pats, secs, onTimeout)
  unwatch(key)
  local w = { pats = pats }
  run.watch[key] = w
  if secs then
    w.timer = tempTimer(secs, function()
      if run.watch[key] ~= w then return end
      run.watch[key] = nil
      if run.active and onTimeout then onTimeout() end
    end)
  end
end

-- send `cmd`, then ok(line) on one of `pats` (plain text), bad() after `secs`
local function ask(cmd, pats, secs, ok, bad)
  if type(pats) == "string" then pats = { pats } end
  local w = {}
  for i, p in ipairs(pats) do w[i] = { p, function(l) after("ask", 0.5, function() ok(l) end) end } end
  watch("ask", w, secs, bad)
  send(cmd)
end
-- every line for `secs` seconds, then cb(lines)
local function listen(secs, cb)
  run.heard = run.heard or {}
  after("listen", secs, function()
    local lines = run.heard or {}
    run.heard = nil
    cb(lines)
  end)
end
local function heard(lines, text)
  for _, l in ipairs(lines) do if has(l, text) then return l end end
end

function G.stop(quiet)
  local was = run.active
  clearAll()
  run = { watch = {} }
  if was and not quiet then info("yellow", "Stopped") end
end
local function fail(msg)
  local job = run.job or "start"
  G.stop(true)
  info("red", msg .. " - stopped (dr2 " .. job .. " carries on)")
end
G.fail = fail
local function say(msg) info("cyan", msg) end

-- ---------------------------------------------------------------- walking
-- One step: send it, wait for the next room (the line above "Status:")
local function stepTo(cmd, done, retry, secs)
  run.onRoom = function()
    run.onRoom = nil
    unwatch("step")
    after("arrived", 0.2, function() done(G.where) end)
  end
  local function no(why) return function() run.onRoom = nil; retry(why) end end
  watch("step", {
    { "Alas, you cannot go that way...", no("shut") },
    { "The door seems to be closed.", no("shut") },
    { "No way!  You're fighting for your life!", no("fight") },
    { "You are a little busy right now!", no("fight") },      -- the wrapper, in a fight
    { "During a fight? Try 'flee' instead.", no("fight") },   -- the clan recall, in a fight
    { "A mysterious force prevents the device from working", no("refused") },
    { "You have not been authorized by Sir Warp to enter here.", no("warp") },
  }, secs or 15, no("timeout"))
  send(cmd)
end

-- "5s 3w d" -> { "s", "s", ... }
local function dirs(route)
  local t = {}
  for n, d in route:gmatch("(%d*)([nsewud])") do for _ = 1, tonumber(n) or 1 do t[#t + 1] = d end end
  return t
end
G.dirs = dirs
-- The walks, each from the room it is named after; the last room's name is checked on arrival.
local R = {
  -- Hollowroot
  desk      = { "House at the Top of the Terraces", "5s3w4s3ed5s6e5se", "Gendarmerie Front Desk" },
  prayer    = { "Court of the Tree", "4s6w4n5w9n", "Namekian Prayer House" },
  archive   = { "Court of the Tree", "3ws", "Glind Archive" },
  door      = { "Court of the Tree", "3e", "Before the Vault Door" },
  rings     = { "Court of the Tree", "w2nw", "Hall of Rings" },
  ringsBack = { "Hall of Rings", "2e2s", "Court of the Tree" },
  acolytes  = { "Court of the Tree", "2n2e", "Acolyte Hall" },
  boathouse = { "Hollowroot Quay", "7en", "Boathouse" },
  reader    = { "Hollowroot Gate", "7en2e3nw", "Hermit's Dome" },
  escort    = { "Hermit's Dome", "en6e5s", "Court of the Tree" },
  frame     = { "Fruit Vault", "d5sd2s", "Deep Root Way" },
  hearth    = { "Fruit Vault", "d2s3e", "East Root Gallery" },
  bellHearth = { "Deep Root Way", "2nu3n3e", "East Root Gallery" },
  dish      = { "East Root Gallery", "2w", "Root Hall" },
  basin     = { "Root Hall", "2en", "Root Chamber" },
  basinPool = { "Root Chamber", "s3ws3ws", "Sap Pool" },
  pool      = { "Fruit Vault", "d3s3ws", "Sap Pool" },
  grafts    = { "Sap Pool", "n3e2sd3s", "The Nursery" },
  nursery   = { "Fruit Vault", "d5sd3s", "The Nursery" },
  -- the Feral Grove
  shelters  = { "Hermits' Camp", "e", "Bark Shelters" },
  edge      = { "Bark Shelters", "wn", "Grove's Edge" },
  crown     = { "Hermits' Camp", "4n2e3n2wu2n2w2n2eu3n", "Crown Graft" },
  bough     = { "Crown Graft", "3sd2w2s7en", "Bough Graft" },
  buttress  = { "Bough Graft", "s5w2sdw2s3w2n3w", "Buttress Graft" },
  taproot   = { "Buttress Graft", "3e2s3es3ed3s3e2s2w", "Taproot Graft" },
  well      = { "Taproot Graft", "2e", "Sap Well" },
  warden    = { "Sap Well", "s", "Warden's Hollow" },
  elder     = { "Warden's Hollow", "3n3w3nu2w4s", "Hermits' Camp" },
  -- Collarhold
  dorrow    = { "Collarhold Landing", "7nw2nenuw", "First Tower Post" },
  sziv      = { "First Tower Post", "4ne", "Second Tower Post" },
  skeg      = { "Second Tower Post", "4es", "Third Tower Post" },
  hobnar    = { "Third Tower Post", "3sw", "Fourth Tower Post" },
  kessick   = { "Fourth Tower Post", "wd2n", "Commander's Office" },
  -- Brinemaw
  hut       = { "Saltkettle Jetty", "3n2en", "Mooring Hut" },
  shed      = { "Mooring Hut", "s3es", "Net Shed" },
  jetty     = { "Net Shed", "n5w3s", "Saltkettle Jetty" },
  smoker    = { "Saltkettle Jetty", "3n2wn", "Smoke Hut" },
  diver     = { "Smoke Hut", "s6en", "Bunk Hut" },
  sea       = { "Bunk Hut", "s12w2s3e", "Sea Steps" },
  reef      = { "Sea Steps", "d2se4s2esd", "Cave Mouth" },
  whelk     = { "Cave Mouth", "3s3w", "Whelk Chamber" },
  kelp      = { "Whelk Chamber", "6e", "Kelp Chamber" },
  pearl     = { "Kelp Chamber", "3w3s3w", "Pearl Chamber" },
  brine     = { "Pearl Chamber", "6e", "Brine Chamber" },
  lair      = { "Brine Chamber", "3w2s", "Kraken's Lair" },
  -- Camp Blackgut (and Collarhold's shipping office before it)
  shipping  = { "Collarhold Landing", "7n2e2n2e", "Shipping Office" },
  collar    = { "Shipping Office", "w", "Collar Store" },
  records   = { "Quartermaster's Store", "2s6e2sw", "Camp Records Hut" },
  kennels   = { "Still House", "7s4w2nw", "Camp Kennels" },
  latrine   = { "Camp Kennels", "e2s12e4n", "Blackgut Latrine Row" },
  kitchen   = { "Blackgut Latrine Row", "4s8w4nw", "Camp Kitchen" },
  clear     = { "Blackgut Latrine Row", "3s", "Sanitation Entry" },
  cells     = { "Prison Office", "e6s", "Interrogation Room" },
  fork      = { "Blackgut Guardhouse", "2n5w2s", "Laboratory Fork" },
  eastLane  = { "Laboratory Fork", "2e4s2ws", "Arinsu's Outer Laboratory" },
  oldWell    = { "Blackgut Gate", "20e", "Old Well Yard" },
  outerLab  = { "Quartermaster's Store", "2se2s2e4s2ws", "Arinsu's Outer Laboratory" },
}
G.ROUTES = R

-- walk(name, done, opts): every move at once (tools/shared/CKMudWalk.lua). A fight on the way is waited out, a
-- shut way tried again. opts.shut = tries at a shut way, opts.wait = seconds between them, opts.timeouts = tries
-- without an answer, opts.foe = who may jump you on the way (fought back), opts.follow = the hermit walks along:
-- he comes a moment later, so then it is one room at a time
local function walk(name, done, opts)
  opts = opts or {}
  local route, goal = dirs(R[name][2]), R[name][3]
  local fights, shut, silent, i = 0, 0, 0, 0
  local function again(why)
    if why == "fight" then
      fights = fights + 1
      if fights > 200 then return fail("Stuck in a fight on the way to " .. goal) end
      if opts.foe then send(G.attack .. " " .. opts.foe) end
      return 3
    elseif why == "shut" then
      shut = shut + 1
      if shut >= (opts.shut or 3) then return fail("The way on to " .. goal .. " stays shut (at " .. tostring(G.where) .. ")") end
      return opts.wait or 3
    end
    silent = silent + 1
    if silent > (opts.timeouts or 2) then return fail("Never saw the next room after " .. tostring(G.where)) end
    return opts.wait or 1
  end
  local function go(moves, arrived)
    if run.walk then run.walk.stop() end
    run.walk = CKMudWalk({ moves = moves, tempTimer = tempTimer, killTimer = killTimer, send = function(c) send(c) end,
      onRoom = function(_, _, good) if good then shut, silent = 0, 0 end end, again = again, done = arrived })
  end
  local function there()
    run.walk = nil
    if G.where ~= goal then return fail("Expected " .. goal .. " but this is " .. tostring(G.where)) end
    done()
  end
  if not opts.follow then return go(route, there) end
  local function step()
    i = i + 1
    if i > #route then return there() end
    run.followed = false
    watch("follow", { { opts.follow .. " has arrived.", function() run.followed = true end } })
    go({ route[i] }, function()
      local waits = 0
      local function wait()
        waits = waits + 1
        if run.followed or waits > 16 then unwatch("follow"); return step() end
        after("walk", 0.5, wait)
      end
      wait()
    end)
  end
  step()
end
G.walk = walk

-- From anywhere to one of the four areas: the travel commands to the realm's map, then fly there.
-- The area's number comes from `survey` itself.
local LANDING = { Collarhold = "Collarhold Landing", ["Feral Grove"] = "Rootfall Landing",
  Hollowroot = "Hollowroot Gate", Brinemaw = "Wrack Landing", ["Camp Blackgut"] = "Blackgut Gate" }
local function travel(area, done)
  say("To " .. area)
  local cmds, i, fights, slow, recalls = {}, 0, 0, 0, 0
  for c in G.travel:gmatch("[^;]+") do cmds[#cmds + 1] = c:match("^%s*(.-)%s*$") end
  local function enter()
    stepTo("enter", function(room)
      if room ~= LANDING[area] then return fail("Expected " .. LANDING[area] .. " but this is " .. tostring(room)) end
      done()
    end, function() fail("Couldn't enter " .. area) end)
  end
  local function fly()
    run.heard = nil
    listen(2, function(lines)
      local n
      for _, l in ipairs(lines) do n = n or l:match("^%s*(%d+)%.%s+" .. area) end
      if not n then return fail(area .. " isn't on the survey list: dr2 travel must end on the Second Demon Realm's map") end
      ask("survey " .. n .. " fly", "You land on the ground in front of " .. area, 90, enter,
        function() fail("Never landed at " .. area) end)
    end)
    send("survey")
  end
  local nxt
  -- the wrapper is refused in some areas (the Naga Marsh, Jaco's): it works from the clan hall
  local function recall()
    recalls = recalls + 1
    if recalls > 100 then return fail("Stuck in a fight") end
    stepTo("crecall", function() i = 0; nxt() end, function(why)
      if why == "fight" then return after("walk", 3, recall) end
      fail("`" .. cmds[1] .. "` doesn't work here, and crecall took you nowhere: leave this area, then try again")
    end)
  end
  nxt = function()
    i = i + 1
    if i > #cmds then return fly() end
    stepTo(cmds[i], nxt, function(why)
      if why == "fight" then
        fights = fights + 1
        if fights > 100 then return fail("Stuck in a fight") end
        i = i - 1
        return after("walk", 3, nxt)
      end
      if why == "refused" and i == 1 and recalls == 0 then
        say("`" .. cmds[1] .. "` doesn't work in this area: clan recall first")
        return recall()
      end
      -- no answer in time: a fight's commands can hold the first one back, so give it a few more goes
      if why == "timeout" and i == 1 and slow < 4 then
        slow, i = slow + 1, 0
        return after("walk", 3, nxt)
      end
      if why == "warp" then
        return fail("Sir Warp won't let you through yet: do dr2 bell first (in Hollowroot, by the Second Demon Realm Tunnel)")
      end
      fail("`" .. cmds[i] .. "` took you nowhere: set your own way to the Second Demon Realm's map with dr2 travel")
    end)
  end
  nxt()
end

-- `pursue` goes to the nearest name that matches: these are the ones meant (and where they always are)
local WANT = { keeper = { "the temple keeper", "Court of the Tree" }, kraken = { "the Kraken of the Brinemaw" } }
-- pursue someone: done(lines heard on the way and on arrival); missing() when they can't be sensed
-- (or a shut door is in the way)
local function pursue(who, label, done, missing)
  local tries, elsewhere = 0, missing ~= nil
  missing = missing or function() fail("Can't sense " .. label) end
  local want, wrong = WANT[who], false
  local function try()
    tries = tries + 1
    if tries > 5 then return fail("Couldn't reach " .. label) end
    run.heard = {}
    wrong = false
    local function gone() run.heard = nil; after("pursue", 0.5, missing) end
    local function there(l)
      if want then
        if has(l, "tracked down") then wrong = not has(l, want[1])
        elseif want[2] and G.where and G.where ~= want[2] then wrong = true end
      end
      if wrong then return gone() end   -- someone else of that name: the one meant isn't around here
      listen(2, function(lines) done(lines) end)
    end
    local function again(secs)
      return function() if wrong then return gone() end; after("pursue", secs, try) end
    end
    local rooms = G.rooms or 0
    watch("pursue", {
      { "You begin tracking ", function(l)
        if want and l:find("'s ki", 1, true) then wrong = not has(l, want[1]) end
        return "keep"
      end },
      { "You have successfully tracked down", there },
      { "You're already in the same room!!", there },
      { "Your path is blocked", gone },
      { "You sense no ki.", gone },
      { "^You can't seem to sense .* ki from here", gone },
      { "You are attacked and lose the trail!", again(8) },
      { "You lose the trail.", again(3) },
      -- from some worlds (Federation HQ) it starts tracking, and loses the trail before the first step: no way there
      { "'s ki trail.", function()
        if elsewhere and (G.rooms or 0) == rooms then return gone() end
        again(3)()
      end },
      { "You can not concentrate while fighting.", again(5) },
    }, 180, try)
    send("pursue " .. who)
  end
  try()
end
-- pursue inside an area, travelling there first when they can't be sensed from here.
-- For Hollowroot `where` tells first whether you are in it: from outside, `pursue keeper` runs off after
-- any other keeper (the Naga Script Keeper, a raid boss deep in the Naga Marsh). `where` hasn't been seen in
-- the other areas, so there it is still pursue first.
local function reach(who, label, area, done)
  local function go() travel(area, function() pursue(who, label, done) end) end
  if area ~= "Hollowroot" then return pursue(who, label, done, go) end
  ask("where", "^Hollowroot:", 4, function() pursue(who, label, done, go) end, go)
end
local function toKeeper(done) reach("keeper", "the temple keeper", "Hollowroot", done) end

-- ---------------------------------------------------------------- fighting
-- `<attack> <keyword>` until one of `names` is dead; absent() when nobody is there
local function fight(key, names, done, absent)
  local pats = {}
  local engaged, over = false, false
  for _, n in ipairs(names) do
    pats[#pats + 1] = { n .. " is dead!", function() over = true; after("fought", 1.5, done) end }
  end
  local function gone()
    if not engaged then unwatch("fight"); after("fought", 0.5, absent or done); return end
    -- the fight is on, so it was some other command that found nobody (a graft that fell first):
    -- only believe it when no fight prompt comes any more
    engaged = false
    after("gone", 10, function()
      if over or engaged then return end
      unwatch("fight")
      ;(absent or done)()
    end)
    return "keep"
  end
  pats[#pats + 1] = { "^%[Target: ", function() engaged = true; return "keep" end }
  pats[#pats + 1] = { "They aren't here.", gone }
  pats[#pats + 1] = { "They don't seem to be here.", gone }
  pats[#pats + 1] = { "^[%u][%a' %-]* who%?$", gone }
  pats[#pats + 1] = { "Cannot find the target of your technique!", gone }
  watch("fight", pats, 1200, function() fail("The fight with " .. names[1] .. " didn't end in 20 minutes") end)
  send(G.attack .. " " .. key)
end
-- the same, but wait for them to come back when they aren't there
local function fightWait(key, names, done)
  local tries = 0
  local function try()
    tries = tries + 1
    if tries > 40 then return fail(names[1] .. " never came back") end
    fight(key, names, done, function()
      if tries == 1 then say(names[1] .. " isn't here: waiting (looking every minute)") end
      after("back", 60, try)
    end)
  end
  try()
end

-- `get all`, then done(what you got, in words). The combo that killed a boss can hold the command back
-- for several seconds (seen 1 January 2027), so wait for the answer, not for a set time.
local function loot(done)
  local got = {}
  local function finish() unwatch("loot"); done(#got > 0 and table.concat(got, ", ") or "nothing picked up, look on the ground") end
  local function answer(l)
    got[#got + 1] = l:match("^You get (.+)%.$")
    after("loot", 2, finish)
    return "keep"
  end
  watch("loot", { { "^You get .+%.$", answer }, { "you can't take that!", answer } }, 15, finish)
  send("get all")
end

-- What you carry of the quest
local CARRY = { "temple token", "the tide bell", "the sap soaked cutting", "the commander's ledger",
  "pruning blade", "mending twine", "mended drift net", "collar tag", "Gendarmerie uniform" }
local function inventory(done)
  -- every page of it (tools/shared/CKMudPager.lua)
  run.list = CKMudPager({ cmd = "inventory", tempTimer = tempTimer, killTimer = killTimer, done = function(lines)
    run.list = nil
    G.held = {}
    for _, l in ipairs(lines) do
      for _, s in ipairs(CARRY) do if has(l, s) then G.held[s] = true end end
    end
    done()
  end })
end

-- ---------------------------------------------------------------- the seed bell
local bell
local function finishBell()
  ask("ring", "It gives one clear note", 8, function()
    mine().bell = true
    save()
    G.stop(true)
    info("green", "The seed bell rings. Sir Warp's wormhole (west of his tail) now lets you through: dr2 start does the temple keeper's quest")
  end, function() fail("The bell gave no note") end)
end
local function prayer()
  say("To the prayer house on Elder Lane")
  pursue("keeper", "the temple keeper", function()
    walk("prayer", function()
      ask("pray", { "These on the cord have nobody left", "Take it home and ring it" }, 10, bell,
        function() fail("The elder didn't pray over the bell") end)
    end)
  end)
end
local function desk()
  say("To the Gendarmerie desk: 1,000,000 zenni for the bell")
  walk("desk", function()
    ask("give 1000000 zenni desk", { "drops it into your hands", "There's your bloody bell" }, 10, bell,
      function() fail("The desk sergeant didn't hand over the bell (1,000,000 zenni)") end)
  end)
end
bell = function()
  run.stage = "bell"
  if mine().bell then       -- never pay the million twice
    G.stop(true)
    return info("yellow", "This character has rung the seed bell already (dr2 reset forgets that)")
  end
  run.bells = (run.bells or 0) + 1
  if run.bells > 5 then return fail("The young Kaioshin woman keeps sending me round") end
  say("To the young Kaioshin woman at the top of the terraces")
  local function hear(lines, asked)
    if heard(lines, "I heard it on the stair") then return finishBell() end
    if heard(lines, "It's dead. They left it") then return prayer() end
    if heard(lines, "The post is the old lesson house") then return desk() end
    if asked then
      G.stop(true)
      return info("yellow", "The young Kaioshin woman has nothing for you (already done?). dr2 start does the temple keeper's quest")
    end
    listen(3, function(more) hear(more, true) end)
    send("say bell")
  end
  pursue("kaioshin", "the young Kaioshin woman", hear, function()
    fail("Can't sense the young Kaioshin woman: go to Hollowroot first (through the Second Demon Realm Tunnel)")
  end)
end

-- ---------------------------------------------------------------- The Empty Cradle
local check   -- look at the token, ask the keeper, do the next step
local word, boats, acolytes, leads, boathouse, reader, vault, fire, pool, nursery, report, finished

-- through the vault door (say nakoru: seed, root, leaf as the temple hand grows)
local function intoVault(done)
  toKeeper(function()
    walk("door", function()
      stepTo("say nakoru", function(room)
        if room ~= "Fruit Vault" then return fail("The vault door led to " .. tostring(room)) end
        done()
      end, function()
        if run.archived then return fail("The vault door didn't open for nakoru") end
        -- maybe the word has to be learned first
        run.archived = true
        say("The door stays shut: reading the archive wall first")
        toKeeper(function()
          walk("archive", function()
            send("look wall")
            after("read", 2, function() intoVault(done) end)
          end)
        end)
      end, 8)
    end)
  end)
end

word = function()
  say("The vault under the temple: the word and the emptied cradles")
  intoVault(function()
    send("look cradles")
    mine().cradles = true
    save()
    after("read", 2, check)
  end)
end
boats = function()
  if not mine().cradles then return word() end
  say("The dated bough in the Hall of Rings")
  toKeeper(function()
    walk("rings", function()
      send("look bough")
      after("read", 2, function()
        walk("ringsBack", function()
          ask("say boats", "Those marks go back seven years", 10, acolytes, function() fail("The keeper didn't take the year") end)
        end)
      end)
    end)
  end)
end
acolytes = function()
  say("The three acolytes: Nalen never sat on that dusty stool")
  toKeeper(function()
    walk("acolytes", function()
      send("say where")
      after("ask", 3, function()
        ask("accuse nalen", "Follow those three letters", 12, leads, function() fail("Nalen didn't own up") end)
      end)
    end)
  end)
end

-- Brinemaw: the Kraken carries the temple's bronze bell
local function kraken(done)
  say("Brinemaw: the Kraken (600 billion) has the temple's bell")
  travel("Brinemaw", function()
    local tries = 0
    local function hunt()
      tries = tries + 1
      if tries > 40 then return fail("The Kraken never came back to its lair") end
      pursue("kraken", "the Kraken", function()
        fight("kraken", { "the Kraken of the Brinemaw" }, function() send("get all"); after("next", 2, done) end,
          function() after("back", 30, hunt) end)
      end, function()
        if tries == 1 then say("The Kraken is out: waiting (looking every minute; dr2 fisher calls it with a bait)") end
        after("back", 60, hunt)
      end)
    end
    hunt()
  end)
end

-- The Feral Grove: incense, the blade, four grafts, the Warden
local GRAFTS = { "crown", "bough", "buttress", "taproot" }
local function cutGraft(name, done)
  local p = mine()
  if p.grafts[name] then return done() end
  local growth = "the " .. name .. " growth"
  watch("grown", { { growth .. " is dead!", function()
    unwatch("ask")
    unwatch("fight")
    p.grafts[name] = true
    save()
    after("next", 2, done)
  end } })
  -- the growth comes for you as the blade goes in
  send("cut graft")
  after("cut", 1.5, function()
    if p.grafts[name] then return end
    watch("fight", {
      { "They aren't here.", function()
        -- nothing grows here any more: cut before (by hand, or on an earlier run)
        unwatch("grown")
        after("next", 1, done)
      end },
    }, 1200, function() fail("The fight with " .. growth .. " didn't end in 20 minutes") end)
    send(G.attack .. " growth")
  end)
end
local function grove(done)
  say("The Feral Grove: four grafts and the Warden (900 billion)")
  local function cutAll()
    local i = 0
    local function nxt()
      i = i + 1
      if i <= #GRAFTS then
        return walk(GRAFTS[i], function() cutGraft(GRAFTS[i], nxt) end)
      end
      walk("well", function()
        send("read measure")
        after("read", 2, function()
          walk("warden", function()
            fightWait("warden", { "the Warden of the Grove" }, function()
              send("get all")
              after("next", 2, function()
                walk("elder", function() after("next", 2, done) end)
              end)
            end)
          end)
        end)
      end)
    end
    nxt()
  end
  travel("Feral Grove", function()
    stepTo("n", function()
      if G.held["pruning blade"] then return after("next", 1, cutAll) end
      after("next", 2, function()
        walk("shelters", function()
          after("next", 2, function()
            walk("edge", function()
              ask("burn incense", { "Go back to the", "The smoke is thin and blue" }, 10, function()
                after("next", 3, function()
                  stepTo("s", function() after("next", 3, function() inventory(function()
                    if not G.held["pruning blade"] then return fail("The elder didn't give the pruning blade") end
                    cutAll()
                  end) end) end, function() fail("Couldn't get back to the hermits' fire") end)
                end)
              end, function() fail("No incense to burn (the youngest hermit, Bark Shelters)") end)
            end)
          end)
        end)
      end)
    end, function() fail("Couldn't reach the Hermits' Camp") end)
  end)
end

-- Collarhold: four lieutenants on the wall (each one's word opens the next tower), then the commander
local OFFICERS = { { "dorrow", "Lieutenant Dorrow" }, { "sziv", "Lieutenant Sziv" }, { "skeg", "Lieutenant Skeg" },
  { "hobnar", "Lieutenant Hobnar" }, { "kessick", "Commander Kessick" } }
local function fort(done)
  say("Collarhold: four lieutenants, then Commander Kessick (300 billion) and his ledger")
  travel("Collarhold", function()
    local i = 0
    local function nxt()
      i = i + 1
      local o = OFFICERS[i]
      if not o then return done() end
      walk(o[1], function()
        local function won() send("get all"); after("next", 1.5, nxt) end
        if i == #OFFICERS then return fightWait(o[1], { o[2] }, won) end
        fight(o[1], { o[2] }, won, nxt)       -- not there: his door may still be open
      end, { shut = 40, wait = 30 })
    end
    nxt()
  end)
end

-- the three leads, each until its piece is in the pack
local LEADS = { { "the tide bell", kraken, "Brinemaw" }, { "the sap soaked cutting", grove, "the Feral Grove" },
  { "the commander's ledger", fort, "Collarhold" } }
leads = function()
  run.stage = "leads"
  inventory(function()
    for _, l in ipairs(LEADS) do
      if not G.held[l[1]] then
        run.tried = run.tried or {}
        run.tried[l[1]] = (run.tried[l[1]] or 0) + 1
        if run.tried[l[1]] > 2 then
          return fail(l[3] .. " is done but " .. l[1] .. " isn't in your pack (say evidence to the one who sent you there)")
        end
        return l[2](leads)
      end
    end
    mine().grafts = {}
    save()
    say("Bell, cutting and ledger: back to the keeper")
    check()
  end)
end

-- The boathouse: Gaharu's buyer comes when the harbour watch changes, every third hour
boathouse = function()
  say("The ledger's meeting: the Boathouse, at the change of the harbour watch")
  send("read ledger")
  after("read", 2, function()
    reach("gaunt", "the chained demon", "Hollowroot", function()
      walk("boathouse", function()
        say("Waiting for the watch to change (every third game hour)")
        watch("contact", { { "The contact steps round the patrol launch", function()
          after("next", 1, function()
            fight("contact", { "Gendarmerie contact" }, function()
              fight("grafted", { "grafted Kaioshin" }, function() after("next", 2, reader) end)
            end)
          end)
        end } }, 2400, function() fail("Nobody came to the Boathouse") end)
      end)
    end)
  end)
end

-- The old reader reads the ledger under the tree: walk him there by the north gate
reader = function()
  say("The old reader's dome on the west road")
  travel("Hollowroot", function()
    walk("reader", function()
      after("next", 3, function()
        say("Bringing the old reader to the tree")
        walk("escort", function()
          ask("say help", { "The lower way floods with the sea", "He used the nursery we trusted him to tend" }, 30,
            function() after("next", 3, vault) end, check)
        end, { follow = "old Namekian hermit" })
      end)
    end)
  end)
end

-- The flooded way: the ringers' frieze says three, one, two
vault = function()
  say("The flooded way: striking the bell")
  intoVault(function()
    walk("frame", function()
      local order, i = { 3, 1, 2 }, 0
      local function strike()
        i = i + 1
        if i > #order then return after("next", 1, function() fire(true) end) end
        ask("strike " .. order[i], { "The water falls one step down the arch", "The sea bows away from the arch" }, 8,
          strike, function() fail("The bell didn't answer strike " .. order[i]) end)
      end
      strike()
    end)
  end)
end

local function layCutting()
  walk("grafts", function()
    ask("lay cutting", "The grafts take the cutting into themselves", 8, function() nursery(true) end,
      function() fail("The grafts didn't take the cutting") end)
  end)
end
local function sink()
  ask("sink seed", "The seed sinks", 8, layCutting, function() fail("The seed didn't sink") end)
end
fire = function(below)
  run.stage = "fire"
  say("The old hearth: fire for the basin")
  local function hearth(route)
    walk(route, function()
      ask("light taper", "light a rush taper", 8, function()
        walk("dish", function()
          ask("light dish", "The fire catches in the dish", 8, function()
            walk("basin", function()
              ask("read rim", "The lit rim reads", 8, function()
                walk("basinPool", sink)
              end, function() fail("The rim stayed dark") end)
            end)
          end, function() fail("The dish didn't light") end)
        end)
      end, function() fail("No taper at the hearth") end)
    end)
  end
  if below == true then return hearth("bellHearth") end
  intoVault(function() hearth("hearth") end)
end
pool = function()
  say("The sap pool: three minutes to pass the grafts")
  intoVault(function() walk("pool", sink) end)
end

-- Gaharu, at the root graves of his nursery
nursery = function(there)
  local function gaharu()
    stepTo("s", function()
      say("Gaharu (3 trillion)")
      -- a new graft would feed him: cut it down first
      watch("graft", { { "The new graft reaches its roots toward Gaharu", function() send(G.attack .. " grafted"); return "keep" end } })
      watch("graftDead", { { "grafted Kaioshin is dead!", function() send(G.attack .. " gaharu"); return "keep" end } })
      fightWait("gaharu", { "Gaharu the Rootfather" }, function()
        unwatch("graft")
        unwatch("graftDead")
        send("get all")
        after("next", 2, report)
      end)
    end, function() fail("The grafts are shut again") end)
  end
  if there == true then return gaharu() end
  say("The hidden nursery")
  intoVault(function() walk("nursery", gaharu) end)
end

finished = function()
  G.stop(true)
  local p = mine()
  p.done, p.grafts, p.cradles = true, {}, nil
  save()
  info("green", "The Empty Cradle is done: the temple keeper has your report. dr2 camp does Camp Blackgut, dr2 gaharu fights Gaharu again")
end
report = function()
  say("Gaharu's papers to the keeper")
  toKeeper(function(lines)
    if heard(lines, "This is the fruit I laid there") then return finished() end
    ask("say report", { "This is the fruit I laid there", "I have kept the pages" }, 8, finished,
      function() fail("The keeper didn't take the papers") end)
  end)
end

-- Gaharu again, once the quest is done. A cutting soaked at the Sap Pool and grafted to the nursery wall
-- within three minutes, before anyone fights him: the kill may then give celestial gear instead of
-- the usual tokens and zenni. One cutting is good for one Gaharu, so he has to be up first.
local function again()
  run.stage = "gaharu"
  local tries = 0
  local function battle()
    stepTo("s", function()
      say("The cutting is grafted: Gaharu (3 trillion)")
      watch("graft", { { "The new graft reaches its roots toward Gaharu", function() send(G.attack .. " grafted"); return "keep" end } })
      watch("graftDead", { { "grafted Kaioshin is dead!", function() send(G.attack .. " gaharu"); return "keep" end } })
      fight("gaharu", { "Gaharu the Rootfather" }, function()
        run.won = true      -- only the loot is left: a rival now doesn't start it all over
        loot(function(got)
          G.stop(true)
          info("green", "Gaharu is dead. Loot: " .. got)
          info("white", "dr2 gaharu prepares the next one")
        end)
      end, function() fail("Gaharu is gone: someone else got to him, and the next one needs a new cutting") end)
    end, function() fail("The way south to Gaharu is shut") end)
  end
  local function graft()
    walk("grafts", function()
      send("graft cutting")
      after("graft", 2, function()
        -- the token tells whether it took: never spend the fight on an unprepared Gaharu
        listen(2, function(lines)
          if not heard(lines, "Your preparation is accepted") then
            return fail("The cutting didn't take (the token shows no preparation), so I left Gaharu alone")
          end
          battle()
        end)
        send("look token")
      end)
    end)
  end
  local function soak()
    listen(2, function(lines)
      if not heard(lines, "You soak the young roots") then return fail("The cutting didn't soak") end
      graft()
    end)
    send("soak cutting")
  end
  local function up()
    if G.where ~= "Sap Pool" then return fail("You left the Sap Pool: no longer waiting for Gaharu") end
    tries = tries + 1
    if tries > 90 then return fail("Gaharu didn't come back in an hour and a half") end
    listen(2, function(lines)
      for _, l in ipairs(lines) do if l:find("^%[.*%]%s*Gaharu.* %- ") then return soak() end end
      if tries == 1 then say("Gaharu isn't up: waiting at the Sap Pool (looking every minute)") end
      after("back", 60, up)
    end)
    send("where")
  end
  toKeeper(function()
    ask("say grafts", "a fresh graft can hold what remains", 8, function()
      say("The Sap Pool: soaking a cutting")
      intoVault(function() walk("pool", up) end)
    end, function() fail("The keeper said nothing of grafts: finish The Empty Cradle first (dr2 start)") end)
  end)
end

-- Where the quest is: the token's leads from the flooded way on, the keeper's words before that
local TOKEN = {
  { "Temple inquiry: complete", "finished" }, { "Laboratory confrontation: complete", "finished" }, { "Bring home the truth", "report" }, { "The hidden nursery", "nursery" },
  { "You have read the rim", "pool" }, { "The sleeping grafts", "fire" },
}
local KEEPER = {
  { "Your account is beside the cradle record", "finished" }, { "This is the fruit I laid there", "finished" }, { "I have kept the pages", "finished" },
  { "He used the nursery we trusted him to tend", "vault" }, { "Take the fort ledger to the old reader", "reader" },
  { "The officer counted our fruit", "boathouse" }, { "Read the officer's ledger first", "boathouse" },
  { "The ledger names the meeting", "boathouse" }, { "The three acolytes are in their hall", "acolytes" },
  { "Those marks go back seven years", "acolytes" }, { "The older cradles were emptied too", "boats" },
  { "The archive teaches the sounds", "word" }, { "Someone has taken the newest fruit", "word" },
}
G.TOKEN, G.KEEPER = TOKEN, KEEPER
local STAGES = { word = function() return word() end, boats = function() return boats() end,
  acolytes = function() return acolytes() end, leads = function() return leads() end,
  boathouse = function() return boathouse() end, reader = function() return reader() end,
  vault = function() return vault() end, fire = function() return fire() end, pool = function() return pool() end,
  nursery = function() return nursery() end, report = function() return report() end,
  finished = function() return finished() end }
local function go(stage)
  run.stage = stage
  run.seen = run.seen or {}
  run.seen[stage] = (run.seen[stage] or 0) + 1
  if run.seen[stage] > 3 then return fail("Still at the same step after three tries (" .. stage .. ")") end
  STAGES[stage]()
end
local function match(list, lines)
  for _, s in ipairs(list) do if heard(lines, s[1]) then return s[2] end end
end
local function askKeeper(token)
  -- a page I don't know that ends something: never start over from the three leads
  for _, l in ipairs(token) do
    if l:find("^%u.*: complete") then return fail("The token says `" .. l .. "`, which I don't know (send Vorrac the page)") end
  end
  toKeeper(function(lines)
    local s = match(KEEPER, lines)
    if s then return go(s) end
    listen(3, function(more)
      s = match(KEEPER, more)
      if s then return go(s) end
      -- the three leads: he waits for all three pieces
      inventory(function()
        if G.held["the tide bell"] and G.held["the sap soaked cutting"] and G.held["the commander's ledger"] then
          return fail("The keeper said nothing I know (send Vorrac what he says to `say help`)")
        end
        go("leads")
      end)
    end)
    send("say help")
  end)
end
check = function()
  run.heard = nil
  listen(2, function(lines)
    local s = match(TOKEN, lines)
    if s then return go(s) end
    askKeeper(lines)
  end)
  send("look token")
end

-- ---------------------------------------------------------------- Camp Blackgut
-- Every job is on the back of the collar tag, but it only changes once the next captain has spoken: so
-- the last job finished is kept too (progress.camp), and says whom to see next.
local CAMP = "Camp Blackgut"
local TAG = {
  { "Majin Stu defeated", "stuDead" }, { "scratched-out number is your discharge", "discharged" },
  { "NEW POSTINGS REPORT", "order" }, { "Dregg's job: scoop", "stew" }, { "Brunt's job: take her charge", "latrine" },
  { "Dregg's job: sit in", "cards" }, { "Vesk's job: in Brunt's armoury", "plank" }, { "Hask's story:", "evidence" },
  { "Vesk's job: in the interrogation room", "boots" }, { "Brunt's job: read the rota", "corridor" },
  { "Hask's job: in Dregg's still", "still" }, { "Gubb's job: the posts know", "notes" },
}
G.TAG = TAG
local CAPTAINS = { gubb = "Captain Gubb", dregg = "Captain Dregg", brunt = "Captain Brunt", hask = "Captain Hask",
  vesk = "Captain Vesk" }
-- who has the next job once this one is done
local NEXT = { order = "dregg", stew = "brunt", latrine = "dregg", cards = "vesk", plank = "hask", evidence = "vesk",
  boots = "brunt", corridor = "hask", still = "gubb" }
local campCheck, campJobs
local function see(who, done) reach(who, CAPTAINS[who], CAMP, done) end
local function visit(who)
  say("To " .. CAPTAINS[who])
  see(who, campCheck)
end
local function campDone(job)
  mine().camp = job
  save()
  visit(NEXT[job])
end

-- `cmd` makes a captain turn on you (`sign` is its line). When it doesn't, an insult in the captain's
-- own room does: the tag offers that after a lost fight.
local function provoke(cmd, sign, who, done)
  local name, dead = CAPTAINS[who], false
  local function arm()
    watch("fight", { { name .. " is dead!", function()
      dead = true
      unwatch("ask")
      send("get all")
      after("fought", 2, done)
    end } }, 1200, function() fail("The fight with " .. name .. " didn't end in 20 minutes") end)
  end
  local function strike() if not dead then send(G.attack .. " " .. who) end end
  arm()
  ask(cmd, sign, 8, strike, function()
    if dead then return end
    unwatch("fight")
    say("Nothing came of that: insulting " .. name .. " instead")
    see(who, function()
      arm()
      send("insult " .. who)
      after("insult", 3, strike)
    end)
  end)
end

-- Collarhold's shipping office: a name in the book for the uniform, a tag off the press
local function disguise(done)
  done = done or function() campJobs.order() end
  say("Collarhold: a Gendarmerie uniform and a collar tag for the camp's gate")
  travel("Collarhold", function()
    walk("shipping", function()
      local function stamp()
        walk("collar", function()
          if G.held["collar tag"] then return done() end
          ask("stamp tag", "You lay a tin blank on the die", 8, function() done() end,
            function() fail("The press gave no collar tag") end)
        end)
      end
      if G.held["Gendarmerie uniform"] then return stamp() end
      ask("sign book", "in the newest shipping book and put your name", 8, stamp,
        function() fail("No uniform from the shipping book") end)
    end, { foe = "guard" })
  end)
end

campJobs = {
  -- Gubb: a forged transfer order
  order = function()
    say("Captain Gubb wants a transfer order: forging one in the records hut")
    see("gubb", function()
      walk("records", function()
        local function give()
          see("gubb", function()
            local function on() campDone("order") end
            ask("give order gubb", "Lovely. A transfer", 8, on, on)     -- given already: Dregg is next
          end)
        end
        ask("forge order", "You lay a blank transfer form", 8, give, give)
      end)
    end)
  end,
  -- Dregg: three vile things for Gubb's stew
  stew = function()
    say("Captain Dregg: slops, muck and latrine sludge for Gubb's tasting pot")
    -- one already in your pack gives another line: go on all the same
    local function scoop(what, sign, done) ask("scoop " .. what, sign, 5, done, done) end
    see("dregg", function()
      scoop("slops", "You scrape a handful", function()
        walk("kennels", function() scoop("muck", "You get a load of hound muck", function()
          walk("latrine", function() scoop("pit", "You lean over the pit", function()
            walk("kitchen", function()
              provoke("stir pot", "You tip the muck", "gubb", function() campDone("stew") end)
            end)
          end) end)
        end) end)
      end)
    end)
  end,
  -- Brunt: her charge under Hask's latrines
  latrine = function()
    say("Captain Brunt's charge goes under Hask's latrines")
    local fresh = false
    local function hask()
      see("hask", function()
        provoke("insult hask", "Captain Hask exclaims, 'Right!", "hask", function() campDone("latrine") end)
      end)
    end
    local function prime()
      reach("orderly", "the latrine orderly", CAMP, function()
        ask("prime charge", "You wedge the charge on the props", 8, function()
          watch("bang", { { "Behind you the latrine row goes up", function() after("next", 2, hask) end } }, 150, hask)
          walk("clear", function() say("Out of the row: a minute to the bang") end)
        end, function()
          if fresh then return hask() end        -- no charge to be had: it has gone off already
          fresh = true
          see("brunt", prime)
        end)
      end)
    end
    prime()
  end,
  -- Dregg: two pots at the card table, a palmed card each time the dealer looks away
  cards = function()
    say("The card table: two pots, a palmed card when the dealer twists round (a few minutes)")
    reach("dealer", "the card dealer", CAMP, function()
      watch("cards", {
        { "The card dealer twists round on his stool", function() send("palm card"); return "keep" end },
        { "The second pot slides your way", function() after("next", 2, function() campDone("cards") end) end },
      }, 1200, function() fail("Never won two pots at the card table") end)
    end)
  end,
  -- Vesk: what Brunt hides under the plank
  plank = function()
    say("Captain Vesk: the loose plank in Brunt's armoury")
    see("brunt", function()
      provoke("pry plank", "You get your fingers into the split", "brunt", function() campDone("plank") end)
    end)
  end,
  -- Hask: the matches and the glove of the hand that struck them, into Vesk's footlocker
  evidence = function(lines)
    say("Captain Hask's evidence goes into Vesk's footlocker")
    local hand = heard(lines or {}, "struck right handed") and "right" or "left"
    local again = false
    local function slip()
      see("vesk", function()
        local function bad()
          if again then return fail("The footlocker didn't take Hask's evidence") end
          again = true
          see("hask", slip)                      -- he hands back what was lost
        end
        local function glove()
          ask("slip " .. hand .. " kid", "both in Vesk's footlocker", 8, function()
            mine().camp = "evidence"
            save()
            after("next", 3, campCheck)
          end, bad)
        end
        ask("slip matches", "Hask wanted two", 8, glove, glove)
      end)
    end
    slip()
  end,
  -- Vesk: the prisoner who counts bowls
  boots = function()
    say("Captain Vesk's prisoner: boots, bowl, tally")
    see("vesk", function()
      walk("cells", function()
        ask("say boots", "My boots?", 8, function()
          ask("say bowl", "One bowl a day", 8, function()
            provoke("say tally", "The tally says", "vesk", function() campDone("boots") end)
          end, function() fail("The prisoner had nothing on the bowl") end)
        end, function() fail("The prisoner had nothing on his boots") end)
      end)
    end)
  end,
  -- Brunt: past the doctor's posts. Posts two and four (the east lane) are empty at odd hours, so wait
  -- at the fork for the hour to turn odd: that leaves the whole hour for the walk.
  corridor = function()
    say("The laboratory corridor: past the posts nobody stands")
    reach("clerk", "the rota clerk", CAMP, function()
      send("read board")
      after("read", 2, function()
        walk("fork", function()
          say("Waiting for an odd hour: then the east lane is empty")
          local last, tries = nil, 0
          run.hour = nil
          local function tick()
            local h = run.hour
            if last and h and h ~= last and h % 2 == 1 then
              return walk("eastLane", function()
                ask("mark door", "You scratch Brunt's armoury badge", 8, function() campDone("corridor") end,
                  function() fail("The lab door took no mark") end)
              end)
            end
            last = h or last
            tries = tries + 1
            if tries > 200 then return fail("The hour never turned odd at the Laboratory Fork") end
            send("look")                         -- the prompt under it has the time
            after("hour", 3, tick)
          end
          tick()
        end)
      end)
    end)
  end,
  -- Hask: Dregg's still, run dry
  still = function()
    say("Captain Hask wants Dregg's still dry")
    see("dregg", function()
      provoke("pull bung", "Dregg has his nose in a cup", "dregg", function() campDone("still") end)
    end)
  end,
  -- Gubb: the doctor's notes, for the discharge
  notes = function()
    say("Captain Gubb's last job: the doctor's notes")
    see("gubb", function()
      walk("outerLab", function()
        local function give()
          see("gubb", function()
            ask("give bundle gubb", "That's the last job on my books", 8, function() campJobs.discharged() end,
              function() fail("Captain Gubb didn't take the notes") end)
          end)
        end
        ask("rifle desk", "You take the notes", 8, give, give)
      end)
    end)
  end,
  discharged = function()
    G.stop(true)
    mine().camp = nil
    save()
    info("green", "Camp Blackgut is done: Gubb has paid you off. What is left is Majin Stu, a raid boss who fights in three shapes: dr2 stu")
  end,
  stuDead = function()
    G.stop(true)
    info("yellow", "Camp Blackgut is done and Majin Stu is dead. dr2 stu takes the report to the temple keeper, or fights him again once it is in")
  end,
}

local function readTag(done)
  run.heard = nil
  listen(2, function(lines) done(match(TAG, lines), lines) end)
  send("look tag")
end
campCheck = function()
  readTag(function(job, lines)
    if not job and heard(lines, "You do not see that here.") then return disguise() end
    local last = mine().camp
    if (not job or job == last) and NEXT[last or ""] then
      run.asked = (run.asked or 0) + 1
      if run.asked > 3 then return fail(CAPTAINS[NEXT[last]] .. " has no new job for you") end
      return visit(NEXT[last])
    end
    run.asked = 0
    job = job or "order"
    run.stage = "camp: " .. job
    run.seen = run.seen or {}
    run.seen[job] = (run.seen[job] or 0) + 1
    if run.seen[job] > 3 then return fail("Still at the same job after three tries (" .. job .. ")") end
    campJobs[job](lines)
  end)
end
local function camp()
  if not (G.held["collar tag"] and G.held["Gendarmerie uniform"]) then return disguise() end
  campCheck()
end

-- Majin Stu: one fight in three shapes; only the last one dies ("Gorged Majin Stu is dead!")
local function stuReport()
  say("The report to the temple keeper")
  toKeeper(function()
    ask("say report", "Then that growth has stopped", 10, function()
      G.stop(true)
      info("green", "Majin Stu is dead and the temple keeper knows. Gendarmerie patrols may now hunt you on the realm's map: suppress hides you from new ones")
    end, function()
      G.stop(true)
      info("yellow", "The temple keeper has nothing more to say about the laboratory")
    end)
  end)
end
local function stu()
  run.stage = "stu"
  readTag(function(job, lines)
    -- "The keeper has your account. Your victory remains recorded if you challenge Stu again."
    local again = job == "stuDead" and heard(lines, "The keeper has your account")
    if job == "stuDead" and not again then return stuReport() end
    if job ~= "discharged" and not again then return fail("The laboratory is shut to you until the captains are done (dr2 camp)") end
    say("Majin Stu, in the inner laboratory: a raid boss, in three shapes")
    see("gubb", function()
      walk("outerLab", function()
        stepTo("s", function()
          after("next", 2, function()
            if G.where ~= "Arinsu's Laboratory" then return fail("The laboratory door threw you back out") end
            fightWait("stu", { "Gorged Majin Stu" }, function()
              loot(function(got)
                info("green", "Majin Stu is dead. Loot: " .. got)
                if not again then return stuReport() end
                G.stop(true)
                info("white", "dr2 stu fights him again (he comes back with the other bosses)")
              end)
            end)
          end)
        end, function() fail("The laboratory door is shut") end)
      end)
    end)
  end)
end

-- ---------------------------------------------------------------- Tamagami Number Two
-- At the far east end of the camp `knock capstone` on the old well opens the vault. He fights in three
-- shapes; only the last one dies. Twice in the fight he holds out both fists and one holds a light: a
-- line under the offer gives it away, and `choose left|right` answers once. Without an answer he hits harder.
local FISTS = {
  { "^His (%a+) fist is warm enough", true },
  { "^A thread of gold light leaks between the knuckles of his (%a+) fist", true },
  { "^His (%a+) fist is cold and dark", false },     -- so the light is in the other one
}
local function tamagami()
  run.stage = "tamagami"
  local function battle()
    local offer = false
    local pats = { { "choose left or choose right", function()
      offer = true
      after("offer", 30, function() offer = false end)
      return "keep"
    end } }
    for _, f in ipairs(FISTS) do
      pats[#pats + 1] = { f[1], function(_, side)
        if offer and (side == "left" or side == "right") then
          offer = false
          if not f[2] then side = side == "left" and "right" or "left" end
          say("The light is in his " .. side .. " fist")
          send("choose " .. side)
        end
        return "keep"
      end }
    end
    watch("fists", pats)
    fightWait("tamagami", { "Gilded Tamagami Number Two" }, function()
      loot(function(got)
        G.stop(true)
        info("green", "Tamagami Number Two is dead. Loot: " .. got)
        info("white", "dr2 tamagami fights him again (he comes back with the other bosses)")
      end)
    end)
  end
  local function go()
    say("Tamagami Number Two, in the vault under Camp Blackgut: a raid boss, in three shapes")
    travel(CAMP, function()
      walk("oldWell", function()
        local function down()
          stepTo("d", function()
            stepTo("s", function(room)
              if room ~= "Glind Vault" then return fail("Expected Glind Vault but this is " .. tostring(room)) end
              battle()
            end, function() fail("The way into the vault is shut") end)
          end, function() fail("The capstone on the old well didn't open") end)
        end
        -- no answer: open already, so try the stair all the same
        ask("knock capstone", "stone grinds aside", 6, down, down)
      end)
    end)
  end
  local function fetch()
    -- the camp attacks anyone without both
    if not (G.held["collar tag"] and G.held["Gendarmerie uniform"]) then return disguise(go) end
    go()
  end
  if G.where ~= "Glind Vault" then return fetch() end
  -- in the vault already? The last room seen can be an old one, so look
  stepTo("look", function(room) if room == "Glind Vault" then battle() else fetch() end end, fetch, 6)
end

-- ---------------------------------------------------------------- the old fisher (Brinemaw)
-- Not needed for the temple: the net, a bait dressed in four chambers while the sea is out, the Kraken
local CHAMBERS = { { "whelk", "one chamber of the four" }, { "kelp", "two chambers of the four" },
  { "pearl", "That is three." }, { "brine", "had all four chambers" } }
local function fisher()
  run.stage = "fisher"
  local function hunt()
    ask("cast bait", "You swing the string out over the hollow", 8, function()
      after("next", 5, function()
        fightWait("kraken", { "the Kraken of the Brinemaw" }, function()
          send("get all")
          after("next", 2, function()
            travel("Brinemaw", function()
              stepTo("n", function() after("next", 3, function()
                G.stop(true)
                info("green", "The old fisher knows: Saltkettle fishes the deep again")
              end) end, function() fail("Couldn't reach the jetty") end)
            end)
          end)
        end)
      end)
    end, function() fail("No bait to cast") end)
  end
  local slow = { shut = 40, wait = 30, timeouts = 20 }     -- the sea may be in: wait for it
  local function chamber(i)
    local c = CHAMBERS[i]
    if not c then return walk("lair", hunt, slow) end
    walk(c[1], function()
      local tries = 0
      local function dress()
        tries = tries + 1
        if tries > 30 then return fail("The bait never got dressed in " .. tostring(G.where)) end
        ask("dress bait", c[2], 5, function() chamber(i + 1) end, function()
          if tries == 1 then say("Not yet: waiting for the sea to go out") end
          after("next", 45, dress)
        end)
      end
      dress()
    end, slow)
  end
  local function bait()
    walk("smoker", function() after("next", 2, function()
      walk("diver", function()
        send("say dive")
        after("next", 2, function()
          walk("sea", function() walk("reef", function() chamber(1) end) end)
        end)
      end)
    end) end)
  end
  local function net()
    walk("hut", function() after("next", 2, function()
      walk("shed", function()
        ask("mend", { "You fold the net over your arm", "The net is mended" }, 8, function()
          walk("jetty", function() after("next", 3, bait) end)
        end, function() fail("No twine to mend the net") end)
      end)
    end) end)
  end
  travel("Brinemaw", function()
    run.heard = {}
    stepTo("n", function()
      listen(3, function(lines)
        if heard(lines, "Both boats go out") or heard(lines, "Saltkettle fishes the deep water again") then
          G.stop(true)
          return info("yellow", "The old fisher has nothing more for you")
        end
        if heard(lines, "The torn") or heard(lines, "The net it tore out of my boat") then return net() end
        if heard(lines, "Now the beast") or heard(lines, "the smoker") then return bait() end
        net()
      end)
    end, function() fail("Couldn't reach the old fisher") end)
  end)
end

-- ---------------------------------------------------------------- starting
local JOBS = { start = function() check() end, bell = function() bell() end, fisher = fisher, leads = function() leads() end,
  camp = camp, stu = stu, tamagami = tamagami, gaharu = again }
local function begin(job)
  G.stop(true)
  run.active, run.job = true, job
  inventory(function() JOBS[job]() end)
end
G.begin = begin

-- A rival (or your nemesis) on the way to Gaharu. The game pulls you out to a planet for it, even from inside
-- Hollowroot, so there is nothing to pick up where it was: beat it, then the way there and a new cutting.
-- The first word of the name is enough (the game cuts the nemesis' line in the middle of it)
local RIVAL = { "^The sky splits open as (%S+)", "^(%S+) .*flies out of nowhere and attacks you!",
  "^The air falls deathly still%. A crushing killing intent washes over you as (%S+)" }
local function rival(l)
  if run.job ~= "gaharu" or run.rival or run.won then return end
  local who
  for _, p in ipairs(RIVAL) do who = who or l:match(p) end
  if not who then return end
  clearAll()
  run.rival, run.stage = who, "a rival (" .. who .. ")"
  say("Rival: " .. who .. ". Fighting back, then on to Gaharu")
  local function hit()      -- again only while no fight prompt shows up
    send(G.attack .. " " .. who:lower())
    after("rivalhit", 15, hit)
  end
  watch("rivalon", { { "^%[Target: ", function() after("rivalhit", 15, hit); return "keep" end } })
  watch("rival", { { function(t) return t:sub(1, #who + 1) == who .. " " and has(t, " is dead!") end, function()
    clearAll()
    say("Rival down: on to Gaharu")
    after("rivaldead", 3, function() begin("gaharu") end)
  end } }, 1200, function() fail("The fight with " .. who .. " didn't end in 20 minutes") end)
  hit()
end

-- every line from the game
function G.line(l)
  if l:find("^Status:%s") and G.prev then
    G.where = G.prev:gsub("^%s+", ""):gsub("%s+$", "")
    G.rooms = (G.rooms or 0) + 1
    if run.active and run.onRoom then run.onRoom() end
  end
  G.prev = l
  if not run.active then return end
  local hour = l:match("^%[Time: (%d+):")
  if hour then run.hour = tonumber(hour) end
  if run.list then run.list.line(l) end
  if run.heard then run.heard[#run.heard + 1] = l end
  if l == "You are dead!  You are sent to the Next Dimension." then return fail("You died") end
  if run.walk then run.walk.line(l); if not run.active then return end end
  rival(l)
  local keys = {}
  for key in pairs(run.watch) do keys[#keys + 1] = key end
  table.sort(keys)
  for _, key in ipairs(keys) do
    local w = run.watch[key]
    local _, fn, caps
    if w then _, fn, caps = line(l, w.pats) end
    if fn then
      local r = fn(l, unpack(caps))
      if r ~= "keep" and run.watch[key] == w then unwatch(key) end
      if not run.active then return end
    end
  end
end

-- ---------------------------------------------------------------- commands
function G.status()
  local p = mine()
  local held = {}
  for _, s in ipairs(CARRY) do if G.held[s] then held[#held + 1] = s end end
  info("white", "The Empty Cradle: " .. (p.done and "done" or "not done") .. ". Carried (last checked): "
    .. (#held > 0 and table.concat(held, ", ") or "nothing of the quest"))
  info("white", "Attack: " .. G.attack .. ". Travel: " .. G.travel)
  if p.camp then info("white", "Camp Blackgut: last job done: " .. p.camp) end
  if run.active then info("white", "Running: " .. tostring(run.stage or run.job)) end
end

G.HELP = {
  { "dr2 start",         "The temple keeper's quest (The Empty Cradle), from wherever you are in it" },
  { "dr2 bell",          "The young Kaioshin woman's seed bell (costs 1,000,000 zenni). Do it first: it" },
  { "",                  "  opens Sir Warp's wormhole. Start it in Hollowroot" },
  { "dr2 leads",         "Only the three leads: the bell, the cutting and the ledger" },
  { "dr2 camp",          "Camp Blackgut, after The Empty Cradle: uniform, tag and the captains' favours" },
  { "dr2 stu",           "After dr2 camp: Majin Stu (raid boss), then the report to the keeper. Once that is in: Stu again" },
  { "dr2 tamagami",      "Tamagami Number Two (raid boss), in the vault under Camp Blackgut: the Two-Star Ball" },
  { "dr2 gaharu",        "Gaharu again, once the quest is done: a grafted cutting first, for celestial loot" },
  { "dr2 fisher",        "The old fisher's side quest: net, bait and Kraken (not needed for the temple)" },
  { "dr2 stop",          "Stop" },
  { "dr2 status",        "Quest pieces you carry and the settings" },
  { "dr2 attack <cmd>",  "The command that starts each fight (default kill)" },
  { "dr2 travel <cmds>", "From anywhere to the Second Demon Realm's map, `;` between commands" },
  { "",                  "  (default use wrapper;w;enter: Duu's Golden Wrapper and Sir Warp's wormhole)" },
  { "dr2 reset",         "Forget this character's progress (bell rung, grafts cut)" },
  { "dr2 update",        "Update this package" },
}
function G.help()
  info("cyan", "DR2 " .. G.VERSION .. ", the Second Demon Realm quests:")
  for _, h in ipairs(G.HELP) do out(string.format("<white>  %-19s<grey>%s\n", h[1], h[2])) end
  out("<grey>  The fights: the Kraken (600 billion), the Warden (900 billion), five officers (150 to 300\n"
    .. "  billion) and Gaharu (3 trillion). In the camp each captain fights you once, and Majin Stu\n"
    .. "  is a raid boss (about 30 trillion in three shapes), and so is Tamagami Number Two (about 28).\n")
end

function G.command(c, arg)
  if c == nil or c == "help" then return G.help() end
  if c == "run" or c == "cradle" then c = "start" end
  if c == "tama" then c = "tamagami" end
  if JOBS[c] then return begin(c) end
  if c == "stop" then return G.stop() end
  if c == "status" then return G.status() end
  if c == "attack" or c == "travel" then
    if arg then G[c] = arg; save() end
    return info("white", (c == "attack" and "Attack: " or "Travel: ") .. G[c])
  end
  if c == "reset" then G.progress[me() or "?"] = {}; save(); return info("white", "Forgot this character's progress") end
  info("red", "Unknown command. Type `dr2 help`.")
end

-- Gumshoe's repeat waits while a run is going (tools/shared/CKMudBusy.lua)
if type(rawget(_G, "CKMudBusy")) == "table" then CKMudBusy.register("DR2", function() return run.active end) end
