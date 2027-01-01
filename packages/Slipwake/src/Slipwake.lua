-- Slipwake Rock (slip), the space zone released on 31 December 2026. Type `slip help`.
--   slip go <place>  walk to a person or room, from anywhere (flies to the rock first)
--   slip deck        the gate warden's four jobs: membership of the training deck
--   slip customs     Inspector Corle's side, up to Malgrave Oss
--   slip ring        Cassen Ruel's side, up to Malgrave Oss
--   slip oss         Malgrave Oss: the first time, and again with a sealed manifest
--   slip ysra        the stasis crate: finds the three numbers, opens it, fights Ysra Ondrel
-- The map is in Map.lua. Each step checks the room it lands in, so a detour is only walked back.
-- Neither side (Ruel's ring, Corle's customs) is ever joined here: no `pledge`, no `say wire`. And it
-- never pays for a job: where money would do, it fights.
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

slip = slip or {}
local G = slip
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
G.VERSION = "0.3.1"

G.attack = G.attack or "kill"                     -- `<attack> echo` at the Abandoned Rig
G.travel = G.travel or "crecall;leave"            -- your way from anywhere out into space
G.members = G.members or {}                       -- [character] = true: on the deck's roll (until remort)
G.progress = G.progress or {}                     -- [character] = { step, n: Corle's job and how far; ring, rn: Ruel's; manifest = true }
local FILE = (type(getMudletHomeDir) == "function" and getMudletHomeDir() or ".") .. "/slipwake.lua"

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
local function info(color, msg) out("\n<" .. color .. ">[slip] " .. msg .. "\n") end
G.info = info
local function save()
  if type(table.save) == "function" then
    pcall(table.save, FILE, { attack = G.attack, travel = G.travel, members = G.members, progress = G.progress })
  end
end
do
  local t = {}
  if type(table.load) == "function" and fileExists(FILE) then pcall(table.load, FILE, t) end
  if t.attack then G.attack = t.attack end
  if t.travel then G.travel = t.travel end
  if type(t.members) == "table" then G.members = t.members end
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
-- the name the game itself gave, when it did
local function gameName()
  local M = rawget(_G, "MSDP")
  local n = type(M) == "table" and M.Player and M.Player.name
  if n and n ~= "" then return n end
  return rawMsdp("CHARACTER_NAME")
end
local function me() return gameName() or profileName() end
G.me = me
local function member() return G.members[me() or "?"] == true end
local function setMember(on)
  local who = me() or "?"
  if (G.members[who] == true) == on then return end
  G.members[who] = on or nil
  save()
end

local function mine()
  local who = me() or "?"
  G.progress[who] = G.progress[who] or {}
  return G.progress[who]
end

-- ---------------------------------------------------------------- waiting for lines
-- run.watch[key] = { pats = { { pattern, fn } }, timer }: every line goes past each one. A pattern
-- starting with ^ is a Lua pattern, anything else is plain text. fn returns "keep" to go on watching.
local run = { watch = {} }
G.run = function() return run end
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


function G.stop(quiet)
  local was = run.active
  clearAll()
  run = { watch = {} }
  if was and not quiet then info("yellow", "Stopped") end
end
local function fail(msg)
  G.stop(true)
  info("red", msg .. " - stopped")
end
local function say(msg) info("cyan", msg) end
-- fn() once no fight prompt has come for five seconds (G.line sets run.fighting)
local function calm(fn, tries)
  if not run.fighting then return fn() end
  tries = (tries or 0) + 1
  if tries > 300 then return fail("Stuck in a fight") end
  after("calm", 2, function() calm(fn, tries) end)
end
-- the lines of the next `secs` seconds after sending `cmd`
local function hear(cmd, secs, done)
  run.heard = {}
  send(cmd)
  after("hear", secs, function()
    local lines = run.heard or {}
    run.heard = nil
    done(lines)
  end)
end
local function heard(lines, text)
  for _, l in ipairs(lines) do if has(l, text) then return true end end
  return false
end

-- ---------------------------------------------------------------- the map
local MAP = G.MAP
local PAD, GATE = "Slipwake Landing Pad", "Deck Gate"
-- who or what -> the room
G.PLACES = {
  { "pad", PAD }, { "ruel", "Tether Back Room" }, { "quist", "Dealer's Den" }, { "fennick", "The Slack Tether, Long Bar" },
  { "corle", "Customs Safehouse" }, { "siskin", "Crawl Bend" }, { "odile", "Seized Goods Locker" },
  { "teague", "The Mixing Room" }, { "penhallow", "Forger's Workroom" }, { "wenlow", "Spinward Arc, Viewport" },
  { "ostrander", "Berth Junction" }, { "hesper", "Berth One" }, { "coyle", "Berth Two" },
  { "saffer", "Staging Lanes" }, { "bastable", "Cradle Gantry" }, { "hangar", "Deck Express Lift" },
  { "hobb", "Lift Lobby, Manifest Rack" }, { "lifts", "Lift Lobby, Call Panels" },
  { "market", "Undermarket, Market Cross" }, { "quill", "Changers' Arch" }, { "vosk", "Counting House Door" },
  { "gate", "Inner Gate" }, { "marchbank", "Cargo Way, Weigh Station" }, { "cage", "Bulk Hold, Cage Side" },
  { "dryhold", "Dry Hold, Lift Bay" }, { "coldhold", "Cold Hold, Lift Bay" }, { "pruett", "Assay Shack" },
  { "nettle", "Camp Lookout" }, { "rig", "Worked-Out Face, Abandoned Rig" }, { "dace", GATE },
  { "hollis", "Deck Office" }, { "kit", "Med Bay" }, { "calls", "Call Room Four" }, { "gravitron", "Gravitron Gauge Room" },
  { "booths", "Private Booths" }, { "tally", "Dry Hold, Tally Desk" }, { "rook", "Tunnel Boss's Den" },
  { "pool", "Ice Seep, Dead End Pool" }, { "oss", "Reactor Heart" }, { "tavish", "Lieutenant's Office" },
  { "terminal", "Terminal Room" }, { "crate", "Seizure Cage, Back Corner" }, { "marn", "Command Deck, Comms Desk" },
  { "bess", "Records Office" }, { "hett", "Coolant Gallery" }, { "linn", "Reactor Control" },
  { "pip", "Holding Cell, Pilot" }, { "wick", "Meltwater Sump" }, { "throne", "Audience Hall, Throne" },
}
-- the ways that aren't plain exits, or aren't open to everyone
local LIFT = { ["Express Lift Landing"] = "Deck Express Lift", ["Deck Express Lift"] = "Express Lift Landing" }
local DECK = "Decontamination Lock"       -- past the barrier arm: members only

-- the shortest way: a list of { command, room }, or nil
function G.path(from, to)
  if not MAP[from] or not MAP[to] then return nil end
  local open = member()
  local back, queue, i = { [from] = false }, { from }, 1
  while queue[i] and back[to] == nil do
    local r = queue[i]
    i = i + 1
    local function go(cmd, t)
      if back[t] ~= nil or not MAP[t] then return end
      if t == DECK and r == GATE and not open then return end
      back[t] = { r, cmd }
      queue[#queue + 1] = t
    end
    for d, t in pairs(MAP[r]) do go(d, t) end
    if open and LIFT[r] then go("press button", LIFT[r]) end
  end
  if back[to] == nil then return nil end
  local way, r = {}, to
  while back[r] do
    table.insert(way, 1, { back[r][2], r })
    r = back[r][1]
  end
  return way
end

-- what the player typed -> room, or nil and the rooms it could be
function G.find(what)
  what = what:lower():gsub("^%s+", ""):gsub("%s+$", "")
  for _, p in ipairs(G.PLACES) do if p[1] == what then return p[2] end end
  local hits = {}
  for r in pairs(MAP) do
    if r:lower() == what then return r end
    if has(r:lower(), what) then hits[#hits + 1] = r end
  end
  table.sort(hits)
  if #hits == 1 then return hits[1] end
  return nil, hits
end

-- ---------------------------------------------------------------- walking
-- done() in room `to`. Looks where you are, sends the whole way (tools/shared/CKMudWalk.lua), and plans again
-- from wherever you are when something breaks it
local flyIn
local function walk(to, done)
  local shut, silent, fights, plans = 0, 0, 0, 0
  local plan
  local function look()
    run.onRoom = function() run.onRoom = nil; unwatch("step"); silent = 0; plan() end
    watch("step", {}, 5, function()
      silent = silent + 1
      if silent > 3 then return fail("No answer from the game on the way to " .. to) end
      look()
    end)
    send("look")
  end
  plan = function()
    if G.where == to then return after("walk", 0.1, done) end
    plans = plans + 1
    if plans > 120 then return fail("Lost on the way to " .. to) end
    if not MAP[G.where] then return flyIn(function() walk(to, done) end) end
    local way, moves, rooms = G.path(G.where, to), {}, {}
    if not way then
      return fail("No open way to " .. to .. (not member() and ": the training deck is for members (slip deck)" or ""))
    end
    for i, s in ipairs(way) do moves[i], rooms[i] = s[1], s[2] end
    if run.walk then run.walk.stop() end
    run.walk = CKMudWalk({ moves = moves, rooms = rooms, secs = 5, tempTimer = tempTimer, killTimer = killTimer,
      send = function(c) send(c) end,
      refusals = { { "MEMBERS AND STAFF ONLY", "members" }, { "no codes for the gate", "gate" } },   -- G.line took you off the roll
      onRoom = function(_, _, good) if good then shut, silent = 0, 0 end end,
      done = function() run.walk = nil; done() end,
      again = function(why, info)
        if why == "gate" then
          return fail("Oss's gate is shut to you: it opens at the end of either side's story (slip customs, slip ring)")
        elseif why == "shut" then
          shut = shut + 1
          if shut > 3 then return fail("The way on from " .. tostring(G.where) .. " stays shut") end
        elseif why == "fight" then
          fights = fights + 1
          if fights > 100 then return fail("Stuck in a fight on the way to " .. to) end
        elseif why == "silent" then
          silent = silent + 1
          if silent > 3 then return fail("No answer from the game on the way to " .. to) end
          if moves[info.good + 1] == "press button" then setMember(false) end    -- the lift didn't take us: not a member any more
        end
        after("walk", ({ shut = 2, fight = 3, members = 1 })[why] or 0.2, look)
      end })
  end
  look()
end
G.walk = walk

-- a place on the survey list: its number, fly there. pats: the line(s) that say you are there
local function plain(t) return (t:gsub("%p", "%%%0")) end
local function surveyTo(name, sign, done)
  watch("fly", { { "^%s*(%d+)%.%s+" .. plain(name), function(_, n)
    after("fly", 0.5, function()
      watch("fly", { { sign .. name .. ".", function() after("fly", 0.5, done) end } }, 180, function() fail("Never arrived at " .. name) end)
      send("survey " .. n .. " fly")
    end)
  end } }, 8, function()
    fail(name .. " isn't on the survey list: `" .. G.travel .. "` should end in space (slip travel <commands>)")
  end)
  send("survey")
end
-- from anywhere: your own way out into space, then to a planet or station
local function flyOut(name, done)
  say("Flying to " .. name)
  local cmds = {}
  for c in G.travel:gmatch("[^;]+") do cmds[#cmds + 1] = c:match("^%s*(.-)%s*$") end
  local n = 0
  local function nxt()
    calm(function()
      n = n + 1
      if n > #cmds then return surveyTo(name, "You have arrived at ", done) end
      send(cmds[n])
      after("fly", 2, nxt)
    end)
  end
  nxt()
end
flyIn = function(done)
  run.flights = (run.flights or 0) + 1
  if run.flights > 2 then return fail("Flew to Slipwake Rock twice and still not there") end
  flyOut("Slipwake Rock", function()
    run.onRoom = function() run.onRoom = nil; unwatch("fly"); after("fly", 0.3, done) end
    watch("fly", {}, 10, function() fail("Couldn't land on Slipwake Rock") end)
    send("enter")
  end)
end
-- moves away from the rock ("n;n;e"), all at once; a fight on the way is waited out
local function moves(list, done)
  local cmds, tries = {}, 0
  for c in list:gmatch("[^;]+") do cmds[#cmds + 1] = c end
  calm(function()
    if run.walk then run.walk.stop() end
    run.walk = CKMudWalk({ moves = cmds, secs = 8, tempTimer = tempTimer, killTimer = killTimer, send = function(c) send(c) end,
      onRoom = function(_, _, good) if good then tries = 0 end end,
      done = function() run.walk = nil; done() end,
      again = function(why, info)
        tries = tries + 1
        if why == "shut" then return fail("The way `" .. tostring(cmds[info.good + 1]) .. "` is shut at " .. tostring(G.where)) end
        if why == "fight" then
          if tries > 60 then return fail("Stuck at " .. tostring(G.where)) end
          return 3
        end
        if tries > 2 then return fail("No answer from the game at " .. tostring(G.where)) end
        return 1
      end })
  end)
end
-- `pursue` someone who stands still: the walk across a planet to them
local function track(who, done)
  local tries = 0
  local function try()
    tries = tries + 1
    if tries > 5 then return fail("Couldn't get to " .. who) end
    local function again() after("track", 3, try) end
    calm(function()
      watch("track", {
        { "You have successfully tracked down", function() after("track", 1, done) end },
        { "'s ki trail.", again }, { "No way!  You're fighting for your life!", again },
      }, 90, try)
      send("pursue " .. who)
    end)
  end
  try()
end
-- t = { space = planet or station, place = city on it, way = moves, room = where that should end }
-- or { space, pursue = who stands there, room }
local function trip(t, done)
  flyOut(t.space, function()
    if t.pursue then
      return moves("land", function()
        track(t.pursue, function()
          if G.where ~= t.room then return fail("Expected " .. t.room .. ", but this is " .. tostring(G.where)) end
          done()
        end)
      end)
    end
    local function inside()
      moves(t.way, function()
        if t.room and G.where ~= t.room then return fail("Expected " .. t.room .. ", but this is " .. tostring(G.where)) end
        done()
      end)
    end
    if not t.place then return inside() end
    moves("land", function() surveyTo(t.place, "You land on the ground in front of ", function() moves("enter", inside) end) end)
  end)
end

-- ---------------------------------------------------------------- fighting
-- `<attack> <keyword>` until `name` is dead; absent() when they aren't there
local function fight(key, name, done, absent)
  local engaged, over = false, false
  local function gone()
    if not engaged then unwatch("fight"); after("fought", 0.5, absent); return end
    engaged = false                      -- mid-fight: believe it only when no fight prompt follows
    after("gone", 10, function()
      if over or engaged then return end
      unwatch("fight")
      absent()
    end)
    return "keep"
  end
  watch("fight", {
    { name .. " is dead!", function() over = true; after("fought", 1.5, done) end },
    { "^%[Target: ", function() engaged = true; return "keep" end },
    { "They aren't here.", gone }, { "They don't seem to be here.", gone }, { "^[%u][%a' %-]* who%?$", gone },
    { "Cannot find the target of your technique!", gone },
  }, 1200, function() fail("The fight with " .. name .. " didn't end in 20 minutes") end)
  send(G.attack .. " " .. key)
end
-- `get all`, then done(what you got). The killing combo can hold the command back for several seconds.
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

-- ---------------------------------------------------------------- the training deck's roll
-- send `cmd` and go on after `secs`, whatever it says: Dace's list tells whether it counted
local function act(cmd, secs, done) send(cmd); after("act", secs, done) end

local function echoes(done)
  local away = 0
  local try
  try = function()
    watch("echo", {
      { "You pocket it for Dace", function() after("echo", 2, done) end },
      { "^Echo (%d) of 3", function(_, n) away = 0; say("Echo " .. n .. " of 3: the next one takes about a minute"); after("echo", 10, try) end },
      { "They don't seem to be here.", function()
        away = away + 1
        if away > 36 then return fail("No echo came in six minutes") end
        after("echo", 10, try)
      end },
    }, 180, try)
    send(G.attack .. " echo")
  end
  try()
end
-- what Dace's answer says -> name, and the steps: { room, command } or { room, function }
local JOBS = {
  { "ice", "chip ice", { { "Ice Cavern, Ice Fall", "chip ice" }, { "Meltwater Run, Rapids", "rinse ice" } } },
  { "gasket", "borrow gasket", { { "West Tunnel, Tool Cache", "borrow gasket" }, { "West Tunnel, Pump Sump", "fit gasket" } } },
  { "glass", "haul pane", { { "Deck Express Lift", "haul pane" } } },
  { "echoes", "three echoes", { { "Worked-Out Face, Abandoned Rig", echoes } } },
}
local function deck()
  local last, same = nil, 0
  local round
  round = function()
    run.heard = nil
    walk(GATE, function()
      run.heard = {}
      send("ask warden membership")
      after("ask", 2, function()
        local heard, job = run.heard or {}, nil
        run.heard = nil
        if member() then G.stop(true); return info("green", "You are on the deck's roll: the express lift and the call rooms are open") end
        for _, l in ipairs(heard) do for _, j in ipairs(JOBS) do if has(l, j[2]) then job = j end end end
        if not job then return fail("Dace named no job this package knows") end
        same = job == last and same + 1 or 1
        last = job
        if same > 2 then return fail("The " .. job[1] .. " job didn't count twice") end
        say("Deck membership: " .. job[1])
        local n = 0
        local function nxt()
          n = n + 1
          local s = job[3][n]
          if not s then return round() end
          walk(s[1], function()
            if type(s[2]) == "function" then return s[2](nxt) end
            act(s[2], 1.5, nxt)
          end)
        end
        nxt()
      end)
    end)
  end
  round()
end

-- ---------------------------------------------------------------- customs: Inspector Corle's side
-- call someone out (20 minutes between calls), walk to them, fight
local function callOut(c, done)
  local tries = 0
  local function try()
    tries = tries + 1
    if tries > 25 then return fail(c.name .. " never came") end
    walk(c.from, function()
      watch("call", { { c.sign, function() after("call", 1, function()
        walk(c.to, function()
          fight(c.key, c.name, function() loot(function() done() end) end, function() after("back", 60, try) end)
        end)
      end) end } }, 6, function()
        if tries == 1 then say(c.name .. " doesn't come: 20 minutes between calls, trying every minute") end
        after("back", 60, try)
      end)
      send(c.cmd)
    end)
  end
  try()
end
local function vosk(done)
  callOut({ from = "Counting House Door", cmd = "ring", sign = "Vosk beckons", to = "Counting House", key = "vosk",
    name = "Ledra Vosk the tally master" }, done)
end
local function rook(done)
  callOut({ from = "Camp Lookout", cmd = "blow whistle", sign = "An answering whistle", to = "Tunnel Boss's Den", key = "rook",
    name = "Tamsin Rook the tunnel boss" }, done)
end
local WAREHOUSE = { space = "Planet Earth", place = "West Capital", way = "w;s;s;w;s;s;s;e", room = "Warehouse Row" }
-- Corle's jobs: the line of hers that gives each (say evidence and say where both repeat it) and what to do.
-- keep = true: once done it counts, a later `slip customs` goes on after it. The jobs against the clock
-- start over instead.
local CASE = {
  { key = "weights", sign = "Use copy at either location", what = "both weights off the manifest rack",
    { "Lift Lobby, Manifest Rack", "copy" } },
  { key = "sample", sign = "Use dig at the Slag Bins", what = "a sample from the slag bins", { "Bulk Hold, Slag Bins", "dig" } },
  { key = "docket", sign = "match all three deliveries", what = "three deliveries off the rock",
    { { space = "Withered Planet", way = "land;n", room = "Freight Apron" }, "match", keep = true },
    { WAREHOUSE, "match", keep = true },
    { { space = "Prison Planet", way = "land;n;n;n;n;e;e;s", room = "Seized Cargo Bay" }, "match", keep = true } },
  { key = "offer", sign = "To join customs, say wire" },
  { key = "wire", sign = "Use record at each stop", what = "four conversations for the wire",
    { "Private Booths", "record", keep = true }, { "Counting House Door", "record", keep = true },
    { "Cargo Way, Weigh Station", "record", keep = true }, { "Bulk Hold, Cage Side", "record", keep = true } },
  { key = "vosk", sign = "ring the bell to call Vosk", what = "Ledra Vosk's day book (1.5 trillion)", { vosk } },
  { key = "shift", sign = "starts the six-minute clock", what = "two loads to hold up, in six minutes",
    { "Ore Hauler Bay", "tag ship" }, { "Door Winch House", "jam winch" }, { "Bulk Hold, Gate Chute", "trip chute" } },
  { key = "crane", sign = "Once you wedge or spike", what = "the crane and the ore lift, in three minutes",
    { "Dry Hold, Stacker Rails", "wedge crane" }, { "Ore Lift Head", "spike lever" } },
  { key = "pods", sign = "Once you shut the Chiller Units", what = "the people in the pods, then their statements",
    { "Cold Hold, Chiller Units", "shut chillers" }, { "Cold Hold Gate", "cut alarm" },
    { "Cold Hold, Cryo Racks", "override" }, { "Cold Hold, Cryo Racks", "override" }, { "Cold Hold, Cryo Racks", "override", 4, keep = true },
    { "Berth Two", "signal tug", 4, keep = true },
    { { space = "Galactic Patrol Station", way = "enter;n;n;d;n;n;w", room = "Interview Room" }, "interview", 6 },
    { nil, "interview message", 10, keep = true },
    { WAREHOUSE, "replay message", 8, keep = true },
    { { space = "Prison Planet", way = "land;n;n;n;n;n;n;n;n;u;n", room = "Duty Clerk's Counter" }, "file", 5, keep = true } },
  { key = "rook", sign = "blow the whistle to call Rook", what = "Tamsin Rook's route book (2.5 trillion)", { rook } },
  { key = "seals", sign = "Use seal at each drop", what = "three drops to seal off the rock",
    { { space = "Planet Earth", place = "West Capital", way = "w;w;w;d;w;w;w;w;w;w" }, "seal", 4, keep = true },
    { { space = "Planet Namek", place = "Guru's Compound", way = "n;e;e;n;n;e;e;e;e;e" }, "seal", 4, keep = true },
    { { space = "Planet Vegeta", place = "Derelict City of Plantopolis", way = "s;s;s;s;s;w;w;w;s;s;s;s;s;s;s;s;s" }, "seal", 4, keep = true } },
  { key = "oss", sign = "Entry can call Oss once per boss cycle" },
}
G.CASE = CASE
local function job(lines) for _, c in ipairs(CASE) do if heard(lines, c.sign) then return c end end end

-- does the steps of one job, then round(). sk, nk: where G.progress keeps the job and how far it got
local function worker(who, title, sk, nk, round)
  local last, same = nil, 0
  return function(c)
    local p = mine()
    if p[sk] ~= c.key then p[sk], p[nk] = c.key, 0; save() end
    if last == c.key then                         -- the same job again: it didn't count
      same = same + 1
      if same > 1 then return fail(who .. "'s job didn't count twice (" .. c.what .. ")") end
      p[nk] = 0
      save()
    else last, same = c.key, 0 end
    if not c[(p[nk] or 0) + 1] then p[nk] = 0 end
    say(title .. ": " .. c.what)
    local n = p[nk] or 0
    local function nxt()
      n = n + 1
      local t = c[n]
      if not t then return round() end
      local function finished()
        if t.keep then p[nk] = n; save() end
        nxt()
      end
      if type(t[1]) == "function" then return t[1](finished) end
      local function there() calm(function() act(t[2], t[3] or 2, finished) end) end
      if type(t[1]) == "table" then return trip(t[1], there) end
      if t[1] == nil then return there() end
      run.flights = 0
      walk(t[1], there)
    end
    nxt()
  end
end

local function customs()
  local round
  local doJob = worker("Corle", "Corle's case", "step", "n", function() round() end)
  local function work(c)
    local p = mine()
    if c.key == "offer" or c.key == "oss" then p.step, p.n = c.key, 0; save() end
    if c.key == "offer" then
      G.stop(true)
      info("yellow", "Corle asks you to wear a wire: that joins customs and ends your work for Ruel's ring. It is your choice, so it isn't sent for you")
      return info("white", "To join: say wire, then slip customs again")
    end
    if c.key == "oss" then
      G.stop(true)
      info("green", "Corle's case is made. What is left is Malgrave Oss (24 trillion), a raid boss: slip oss")
      return
    end
    doJob(c)
  end
  round = function()
    run.flights = 0
    walk("Customs Safehouse", function()
      local asks, n, all = { "say evidence", "say where", "say case" }, 0, {}
      local function ask()
        n = n + 1
        if not asks[n] then
          if heard(all, "The Patrol has the passenger list now") or heard(all, "Penhallow can change your papers") then
            G.stop(true)
            return info("green", "Corle's case is closed. slip oss and slip ysra are still there to fight")
          end
          return fail("Corle said nothing this package knows (if you ride with Ruel's ring, she has no work for you)")
        end
        hear(asks[n], 3, function(lines)
          local c = job(lines)
          if c then return work(c) end
          for _, l in ipairs(lines) do all[#all + 1] = l end
          ask()
        end)
      end
      ask()
    end)
  end
  round()
end

-- ---------------------------------------------------------------- the ring: Cassen Ruel's side
-- His jobs, and words that only turn up when he gives that one. Arriving hands the last job in and gives the
-- next, `ask ruel work` repeats it. A later job's speech may mention an earlier one, so the last that fits counts.
local BROKER = "Tether Back Room"
local RING = {
  { key = "ore", signs = { "Smugglers' Corner", "sealed ore crate" }, what = "an ore crate to Earth",
    { { space = "Planet Earth", place = "West Capital", way = "w;w;w;d;w;w;w;w;w;w", room = "Smugglers' Corner" }, "deliver ore", keep = true } },
  { key = "manifest", signs = { "berth manifest", "stamped manifest", "stamp the manifest" }, what = "a manifest to stamp, for a favour",
    { "Berth Junction", "ask ostrander favour", 3, keep = true },
    { { space = "Planet Namek", place = "Senpao Village", way = "w;w;w;w;w;w", room = "Senpao Fish Market" }, "deliver packet", 3, keep = true },
    { "Berth Junction", "ask ostrander nets", 3, keep = true } },
  { key = "parcels", signs = { "parcel" }, what = "three parcels",
    { { space = "Planet Vegeta", pursue = "pod master", room = "Zenkonia Spaceport" }, "deliver parcel", 3, keep = true },
    { { space = "Planet Namek", place = "Guru's Compound", way = "n;e;e;n;n;e;e;e;e;e" }, "deliver parcel", 3, keep = true },
    { { space = "Planet Iceria", place = "City of Zero Nexus", way = "n;n;n;w", room = "Zero Nexus - Spaceport" }, "deliver parcel", 3, keep = true } },
  { key = "book", signs = { "Marchbank's tally book" }, what = "Marchbank's tally book, caught at the scale",
    { "Upper Drift, Cart Wreck", "shovel" }, { "Cargo Way, Weigh Station", "weigh", 3 }, { nil, "ask marchbank book" },
    { nil, "look book" }, { nil, "ask marchbank initials", 3 } },
  { key = "pledge", signs = { "Use pledge to join the ring", "give me your pledge" } },
  { key = "papers", signs = { "Konaria Prime", "forged clearances", "forged papers", "coin case" }, what = "forged papers to Konats, the payment back",
    { { space = "Planet Konats", place = "Konaria Prime", way = "s;s", room = "Konaria Prime Spaceport" }, "deliver papers", 3, keep = true },
    { "Counting House Door", "deliver case", keep = true } },
  { key = "dues", signs = { "satchel", "collect dues" }, what = "the dues from five fronts",
    { "Loft Corner Still", "collect dues", keep = true }, { "Trailing Bend, Pawn Window", "collect dues", keep = true },
    { "Cold Hold, Ice Drums", "collect dues", keep = true }, { "Undermarket, Liquor Barrows", "collect dues", keep = true },
    { "Noodle Counter", "collect dues", keep = true }, { "Counting House Door", "deliver satchel", keep = true } },
  { key = "rifles", signs = { "MACHINE PARTS", "rifle crate", "Rebel Camp" }, what = "a crate of rifles to Vegeta",
    { "Dry Hold, Rifle Crates", "shoulder crate", keep = true },
    { { space = "Planet Vegeta", place = "Rebel Camp", way = "n;n;w;w;s;w", room = "Rebel Camp: Propagandist's Tent" }, "deliver crate", 3, keep = true } },
  { key = "wick", signs = { "meltwater sump", "I just want the purse back" }, what = "the purse Wick ran off with",
    { "Meltwater Sump", "ask wick purse", keep = true }, { "Berth One", "ask hesper passage", keep = true },
    { "Meltwater Sump", "ask wick why", keep = true } },           -- walking in with Hesper's chit gets the purse
  { key = "decoy", signs = { "decoy" }, what = "a decoy crate to Earth",
    { { space = "Planet Earth", place = "Central Capital", way = "n;e;e;e;e;e;e;e;e;e;n;n;n;n;n;n;n;n;w;w;w;w;w;w;w;s;s", room = "Earth Spaceport" },
      "deliver crate", 3, keep = true } },
  { key = "oss", signs = { "Entry can call Oss once per boss cycle", "Heart ready for a fight" } },
}
G.RING = RING
local function ringJob(lines)
  for i = #RING, 1, -1 do
    for _, s in ipairs(RING[i].signs) do if heard(lines, s) then return RING[i] end end
  end
end
local function ring()
  local round
  local doJob = worker("Ruel", "Ruel's work", "ring", "rn", function() round() end)
  round = function()
    run.flights = 0
    run.heard = {}
    walk(BROKER, function()
      send("ask ruel work")
      after("ask", 3, function()
        local lines = {}
        for _, l in ipairs(run.heard or {}) do
          if l:match("^%s*Tether Back Room%s*$") then lines = {}          -- what was said on the way here isn't his
          elseif l:sub(1, 1) ~= "[" then lines[#lines + 1] = l end        -- nor is the chat
        end
        run.heard = nil
        if heard(lines, "see Penhallow") then
          G.stop(true)
          info("yellow", "Ruel has no work for you on your papers. New ones cost 5 billion zenni and end your standing with both sides, so that is yours to decide")
          return info("white", "To buy them: slip go penhallow, forge papers, then slip ring")
        end
        local c, p = ringJob(lines), mine()
        if not c and heard(lines, "Cassen Ruel the broker says") then     -- his short reminder: the job he gave last
          for _, j in ipairs(RING) do if j.key == p.ring then c = j end end
        end
        if not c then return fail("Ruel said nothing this package knows") end
        if c.key == "pledge" then
          G.stop(true)
          info("yellow", "Ruel wants your pledge: that joins the ring and ends your work for Corle's customs. It is your choice, so it isn't sent for you")
          return info("white", "To join: pledge, then slip ring again")
        end
        if c.key == "oss" then
          p.ring, p.rn, p.step, p.n = nil, nil, "oss", 0
          save()
          G.stop(true)
          return info("green", "Ruel's work is done. What is left is Malgrave Oss (24 trillion), a raid boss: slip oss")
        end
        doJob(c)
      end)
    end)
  end
  round()
end

-- ---------------------------------------------------------------- Malgrave Oss
-- The first time, walking into the Heart calls him. After that it takes a sealed manifest from Sorne
-- Tavish, used in the Terminal Room. Either way he comes once per boss cycle for the whole rock.
local LATE = "Oss didn't come: he can only be called once per boss cycle (uptime shows the next one)"
local function oss()
  local p = mine()
  local function heart(first)
    walk("Reactor Heart", function()
      fight("oss", "Malgrave Oss", function()
        loot(function(got)
          G.stop(true)
          if first then p.step, p.n, p.ring, p.rn = nil, nil, nil, nil; save() end
          info("green", "Malgrave Oss is dead. Loot: " .. got)
          info("white", "slip oss fights him again, once per boss cycle")
        end)
      end, function() fail(LATE) end)
    end)
  end
  if p.step == "oss" then return heart(true) end
  local function terminal()
    say("The sealed manifest to the Terminal Room")
    walk("Terminal Room", function()
      watch("call", { { "Oss is in the Reactor Heart", function()
        p.manifest = nil
        save()
        after("call", 0.5, heart)
      end } }, 8, function()
        p.manifest = nil                       -- perhaps it is long gone: the next run fetches one
        save()
        fail(LATE)
      end)
      send("use manifest")
    end)
  end
  if p.manifest then return terminal() end
  local tries = 0
  say("Sorne Tavish (3 trillion) has the sealed manifest that calls Oss")
  walk("Lieutenant's Office", function()
    local function try()
      tries = tries + 1
      if tries > 25 then return fail("Tavish never came back") end
      fight("tavish", "Sorne Tavish the lieutenant", function()
        loot(function()
          if not p.manifest then return fail("Tavish left no sealed manifest") end
          terminal()
        end)
      end, function()
        if tries == 1 then say("Tavish isn't here: back with the other bosses, looking every minute") end
        after("back", 60, try)
      end)
    end
    try()
  end)
end

-- ---------------------------------------------------------------- Ysra Ondrel
-- The crate takes three numbers, in this order. `dial notes` (only beside the crate) has those found so far.
local CRATE = "Seizure Cage, Back Corner"
local CLUES = {
  { "^The serial number on the receipt ends in (%d+)", "Dry Hold, Tally Desk", { "look desk", "tally" }, "the receipt at the Tally Desk" },
  { "^At the pool you counted (%d+) beats", "Ice Seep, Dead End Pool", { "look pool", "listen" }, "the beats at the Dead End Pool" },
  { "^The seizure report lists cage slot (%d+)", "Customs Safehouse", { "look desk", "riffle files" }, "the report in Corle's files" },
}
local function ysra()
  local searched = false
  local function open(code)
    hear("dial " .. code, 4, function(lines)
      if heard(lines, "steps out of the crate") then say("The crate is open: Ysra Ondrel (36 trillion)")
      elseif not heard(lines, "Its sleeper is still loose") then
        return fail("The crate didn't open for " .. code .. " (one opening per boss cycle: uptime shows the next one)")
      end
      fight("ysra", "Ysra Ondrel", function()
        loot(function(got)
          G.stop(true)
          info("green", "Ysra Ondrel is dead. Loot: " .. got)
          info("white", "slip ysra opens the crate again, once per boss cycle")
        end)
      end, function() fail("The crate is empty and Ysra isn't here: someone let her out already this boss cycle") end)
    end)
  end
  local crate
  local function search(missing)
    if searched then
      local t = {}
      for _, c in ipairs(missing) do t[#t + 1] = c[4] end
      return fail("Still without a number: " .. table.concat(t, ", "))
    end
    searched = true
    local i = 0
    local function nxt()
      i = i + 1
      local c = missing[i]
      if not c then return crate() end
      say("Looking for " .. c[4])
      walk(c[2], function()
        act(c[3][1], 3, function() act(c[3][2], 4, nxt) end)
      end)
    end
    nxt()
  end
  crate = function()
    walk(CRATE, function()
      hear("dial notes", 3, function(lines)
        local code, missing = {}, {}
        for i, c in ipairs(CLUES) do
          for _, l in ipairs(lines) do code[i] = code[i] or l:match(c[1]) end
          if not code[i] then missing[#missing + 1] = c end
        end
        if #missing > 0 then return search(missing) end
        open(table.concat(code, " "))
      end)
    end)
  end
  crate()
end

-- every line from the game
function G.line(l)
  if l:find("^Status:%s") and G.prev then
    G.where = G.prev:gsub("^%s+", ""):gsub("%s+$", "")
    if G.where == DECK then setMember(true) end              -- past the barrier arm
    if run.active and run.onRoom then run.onRoom() end
  end
  G.prev = l
  if has(l, "red lamp blinks: MEMBERS AND STAFF ONLY") then setMember(false)
  elseif has(l, "You can ride the express lift") or has(l, "Go on through. The arm is up.") then setMember(true) end
  if l == "You get a sealed manifest." then mine().manifest = true; save() end
  if l == "Cassen Ruel hands you a packet of forged papers." then    -- you pledged: customs is over
    local p = mine()
    if p.ring ~= "papers" then p.ring, p.rn, p.step, p.n = "papers", 0, nil, nil; save() end
  end
  if not run.active then return end
  if l:find("^%[Target: ") then
    run.fighting = true
    after("quiet", 5, function() run.fighting = nil end)
  elseif has(l, " is dead!  R.I.P.") then run.fighting = nil end
  if run.heard then run.heard[#run.heard + 1] = l end
  if l == "You are dead!  You are sent to the Next Dimension." then return fail("You died") end
  if run.walk then run.walk.line(l); if not run.active then return end end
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
G.HELP = {
  { "slip go <place>",     "Walk there from anywhere: a name from slip places, or part of a room's name" },
  { "slip places",         "The people and places it knows" },
  { "slip deck",           "The gate warden's four jobs, for the training deck (until your next remort)" },
  { "slip customs",        "Inspector Corle's side, job by job: Vosk (1.5 trillion) and Rook (2.5), up to Oss" },
  { "slip ring",           "Cassen Ruel's side, job by job: deliveries on and off the rock, up to Oss" },
  { "slip oss",            "Malgrave Oss (24 trillion): after either side, and again each boss cycle (Tavish first, 3)" },
  { "slip ysra",           "The secret boss (36 trillion): finds the crate's three numbers, opens it, fights" },
  { "slip stop",           "Stop" },
  { "slip status",         "Where you are, membership and settings" },
  { "slip attack <cmd>",   "For every fight (default kill)" },
  { "slip travel <cmds>",  "Your way from anywhere out into space, `;` between commands (default crecall;leave)" },
  { "slip update",         "Update this package" },
}
function G.help()
  info("cyan", "Slipwake " .. G.VERSION .. ", Slipwake Rock:")
  for _, h in ipairs(G.HELP) do out(string.format("<white>  %-20s<grey>%s\n", h[1], h[2])) end
  out("<grey>  It never joins a side: pledge and say wire are yours to send. The game's own guide: help slipwake\n")
end
function G.places()
  info("cyan", "slip go <place>:")
  for _, p in ipairs(G.PLACES) do out(string.format("<white>  %-12s<grey>%s\n", p[1], p[2])) end
end
local function begin(job, fn)
  G.stop(true)
  run.active, run.job = true, job
  fn()
end
function G.command(c, arg)
  if c == nil or c == "help" then return G.help() end
  c = c:lower()
  if c == "stop" then return G.stop() end
  if c == "places" then return G.places() end
  if c == "deck" then return begin("deck", deck) end
  if c == "customs" then return begin("customs", customs) end
  if c == "ring" then return begin("ring", ring) end
  if c == "oss" then return begin("oss", oss) end
  if c == "ysra" then return begin("ysra", ysra) end
  if c == "go" then
    if not arg then return G.places() end
    local room, hits = G.find(arg)
    if not room then
      if #hits == 0 then return info("red", "No place called " .. arg .. " (slip places)") end
      local more = #hits > 8 and ", and " .. (#hits - 8) .. " more" or ""
      return info("yellow", "Which one? " .. table.concat(hits, "; ", 1, math.min(#hits, 8)) .. more)
    end
    return begin("go", function() walk(room, function() G.stop(true); info("green", "Here: " .. room) end) end)
  end
  if c == "attack" or c == "travel" then
    if arg then G[c] = arg; save() end
    return info("white", (c == "attack" and "Attack: " or "Travel: ") .. G[c])
  end
  if c == "status" then
    info("white", "Last room seen: " .. tostring(G.where or "none yet") .. ". Training deck: " .. (member() and "member" or "not a member, as far as it knows"))
    local p = mine()
    for _, j in ipairs(CASE) do if p.step == j.key then info("white", "Corle's case: " .. (j.what or (j.key == "oss" and "only Oss is left (slip oss)" or "her offer, say wire"))) end end
    for _, j in ipairs(RING) do if p.ring == j.key then info("white", "Ruel's work: " .. j.what) end end
    info("white", "Attack: " .. G.attack .. ". Travel: " .. G.travel .. (run.active and ". Running: " .. run.job or ""))
    return
  end
  info("red", "Unknown command. Type `slip help`.")
end

-- Gumshoe's repeat waits while a run is going (tools/shared/CKMudBusy.lua)
if type(rawget(_G, "CKMudBusy")) == "table" then CKMudBusy.register("Slipwake", function() return run.active end) end
