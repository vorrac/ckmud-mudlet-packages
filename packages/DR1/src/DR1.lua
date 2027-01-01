-- DR1: the First Demon Realm (dr1): Cinderfall and the four areas round it. Type `dr1 help`.
--   dr1 start     Registrar Nera's investigation: the missing convoy, the water, the road, the launch,
--                 the rescue at the works, Forgemaster Draz, Anise; then Odo's portal pin.
--   dr1 tamagami  the storm-damaged trial, then Tamagami Number One for the One-Star Dragon Ball.
--   dr1 side      the fourteen side jobs of the four areas (150 tokens each, no fights).
--   dr1 city      the next paid job of the city (650 tokens, one every twenty minutes).
--   dr1 boss <b>  a boss again. The answer to a boss's announced blow is sent in any challenge.
-- The docket (look docket), the fieldbooks and `route <job>` say what is next, so every command carries
-- on from wherever you are. Lines and walks come from Vorricer's own run (26 December 2026 logs).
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

dr1 = dr1 or {}
local G = dr1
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
G.VERSION = "1.0.3"

G.attack = G.attack or "kill"                     -- starts each fight: `<attack> <keyword>`
G.travel = G.travel or "warp"                      -- "warp", or your own commands to this realm's map
G.answer = G.answer or "on"                       -- answer the bosses' announced blows
local FILE = (type(getMudletHomeDir) == "function" and getMudletHomeDir() or ".") .. "/dr1.lua"
G.progress = G.progress or {}                     -- [character] = { side, city, beat, witness, anise, pin, paidAt }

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
local function info(color, msg) out("\n<" .. color .. ">[dr1] " .. msg .. "\n") end
G.info = info
local function save()
  if type(table.save) == "function" then
    pcall(table.save, FILE, { attack = G.attack, travel = G.travel, answer = G.answer, progress = G.progress })
  end
end
do
  local t = {}
  if type(table.load) == "function" and fileExists(FILE) then pcall(table.load, FILE, t) end
  if t.attack then G.attack = t.attack end
  if t.travel then G.travel = t.travel end
  if G.travel == "tunnel" then G.travel = "warp" end      -- the 1.0.0 default; warp falls back on the tunnel
  if t.answer then G.answer = t.answer end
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
local function mine()
  local who = me() or "?"
  G.progress[who] = G.progress[who] or {}
  local p = G.progress[who]
  p.side, p.city, p.beat = p.side or {}, p.city or {}, p.beat or {}
  return p
end
-- The CKMud clients call every profile CKMud, so there all characters share one entry. A choice that is
-- for good must never pass from one to the next: there it lasts until it is used, or until a reload.
local function shared() local n = me(); return n == nil or n == "CKMud" or n == "default" end
local function forgetChoices() if shared() then local p = mine(); p.witness, p.anise = nil, nil; save() end end
forgetChoices()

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
  if was and run.quiet then send("suppress") end        -- stopped in the tunnel: power back up
  clearAll()
  run = { watch = {} }
  if was and not quiet then info("yellow", "Stopped") end
end
local function fail(msg)
  local job = run.job or "start"
  G.stop(true)
  info("red", msg .. " - stopped (dr1 " .. job .. " carries on)")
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
    { "You have not been authorized by Sir Warp to enter here.", no("warp") },
  }, secs or 15, no("timeout"))
  send(cmd)
end

-- the lines as one text: the game wraps them at 100 columns
local function text(lines)
  local t = {}
  for _, l in ipairs(lines) do l = l:match("^%s*(.-)%s*$"); if l ~= "" then t[#t + 1] = l end end
  return table.concat(t, " ")
end
-- send `cmd`, then cb(everything heard in `secs` seconds, as one text)
local function hear(cmd, cb, secs)
  run.heard = nil
  listen(secs or 2, function(lines) cb(text(lines)) end)
  send(cmd)
end

-- "5s 3w d" or the game's own "south, west 2, north 3 times" -> { "s", "s", ... }
local function dirs(route)
  local t = {}
  for n, d in route:gmatch("(%d*)([nsewud])") do for _ = 1, tonumber(n) or 1 do t[#t + 1] = d end end
  return t
end
local WORD = { north = "n", south = "s", east = "e", west = "w", up = "u", down = "d" }
local function gameDirs(s)
  local t = {}
  for part in s:gmatch("[^,]+") do
    local w, n = part:match("^%s*(%a+)%s*(%d*)")
    if not WORD[w or ""] then return nil end
    for _ = 1, tonumber(n) or 1 do t[#t + 1] = WORD[w] end
  end
  return t
end
G.dirs, G.gameDirs = dirs, gameDirs

-- walk(list of directions, the last room's name or nil, done): every move at once (tools/shared/CKMudWalk.lua);
-- a fight on the way is waited out
local function walk(route, goal, done)
  if type(route) == "string" then route = dirs(route) end
  local fights, shut, silent = 0, 0, 0
  local where = goal or "the next room"
  if run.walk then run.walk.stop() end
  run.walk = CKMudWalk({ moves = route, tempTimer = tempTimer, killTimer = killTimer, send = function(c) send(c) end,
    onRoom = function(_, _, good) if good then shut, silent = 0, 0 end end,
    done = function()
      run.walk = nil
      if goal and #route > 0 and G.where ~= goal then return fail("Expected " .. goal .. " but this is " .. tostring(G.where)) end
      done()
    end,
    again = function(why)
      if why == "fight" then
        fights = fights + 1
        if fights > 200 then return fail("Stuck in a fight on the way to " .. where) end
        return 3
      elseif why == "shut" then
        shut = shut + 1
        if shut >= 3 then return fail("The way on to " .. where .. " stays shut (at " .. tostring(G.where) .. ")") end
        return 3
      end
      silent = silent + 1
      if silent > 2 then return fail("Never saw the next room after " .. tostring(G.where)) end
      return 1
    end })
end

-- ---------------------------------------------------------------- getting there
-- Sir Warp: Duu's Golden Wrapper to his tail, and the wormhole two rooms north of it, which opens right
-- at Cinderfall once Odo's pin is registered (dr1 pin). Not registered yet? Then the tunnel.
local WARP = { "use wrapper", "n", "n", "w", "enter" }
-- The tunnel: Duu's Golden Wrapper and Sir Warp's wormhole to the Second Demon Realm's map, the First
-- Demon Realm Tunnel, down through Neva's barrier and out at the far end. Suppressed: the tunnel's
-- fiends jump you otherwise. `dr1 travel <cmds>` sets another way, all the way to this realm's map.
local TUNNEL_IN = { "use wrapper", "w", "enter" }
local TUNNEL = "n2en2e3nd4s4w3d3s2esd4w2n4e2n4wd"
G.TUNNEL = TUNNEL
local function loud()
  if run.quiet then run.quiet = nil; send("suppress") end
end
local function steps(cmds, done, noWay)
  local i, fights = 0, 0
  local function nxt()
    i = i + 1
    if i > #cmds then return done() end
    stepTo(cmds[i], nxt, function(why)
      if why == "fight" then
        fights = fights + 1
        if fights > 100 then return fail("Stuck in a fight") end
        i = i - 1
        return after("walk", 3, nxt)
      end
      if noWay then return noWay() end
      if why == "warp" then return fail("Sir Warp doesn't let you through yet: dr2 bell (the DR2 package) opens his wormhole") end
      fail("`" .. cmds[i] .. "` took you nowhere: set your own way to the First Demon Realm with dr1 travel")
    end)
  end
  nxt()
end
local tunnel
local function travel(done)
  run.travels = (run.travels or 0) + 1
  if run.travels > 3 then return fail("Three trips to the First Demon Realm and still not there") end
  say("To the First Demon Realm")
  if G.travel ~= "warp" then
    local cmds = {}
    for c in G.travel:gmatch("[^;]+") do cmds[#cmds + 1] = c:match("^%s*(.-)%s*$") end
    return steps(cmds, done)
  end
  steps(WARP, function() after("next", 1, done) end, function()
    say("Sir Warp doesn't know this realm yet: through the tunnel (dr1 pin opens the short way)")
    tunnel(done)
  end)
end
tunnel = function(done)
  steps(TUNNEL_IN, function()
    run.heard = nil
    listen(2, function(lines)
      local n
      for _, l in ipairs(lines) do n = n or l:match("^%s*(%d+)%.%s+First Demon Realm Tunnel") end
      if not n then return fail("The First Demon Realm Tunnel isn't on the survey list: this isn't the Second Demon Realm's map") end
      ask("survey " .. n .. " fly", "You land on the ground in front of First Demon Realm Tunnel", 90, function()
        run.quiet = true
        send("suppress 1")
        stepTo("enter", function()
          walk(TUNNEL, "Second Demon Realm Tunnel", function()
            stepTo("leave", function() loud(); after("next", 1, done) end,
              function() fail("Couldn't leave the tunnel") end)
          end)
        end, function() fail("Couldn't enter the First Demon Realm Tunnel") end)
      end, function() fail("Never landed at the First Demon Realm Tunnel") end)
    end)
    send("survey")
  end)
end

-- pursue someone: done(text heard on the way and on arrival); missing() when they can't be sensed or
-- when the name found somebody else. `pursue` crosses from one area of the realm to another.
local function pursue(who, label, done, missing)
  local tries = 0
  missing = missing or function() fail("Can't sense " .. label) end
  local function there() run.here = true; listen(2, function(lines) done(text(lines)) end) end
  local function try()
    tries = tries + 1
    if tries > 6 then return fail("Couldn't reach " .. label) end
    run.heard = {}
    local function gone() run.heard = nil; after("pursue", 0.5, missing) end
    local rooms = G.rooms or 0
    local function again(secs) return function() after("pursue", secs, try) end end
    watch("pursue", {
      { "You have successfully tracked down", function(l) if has(l, label) then there() else gone() end end },
      { "You're already in the same room!!", there },
      { "Your path is blocked", gone },
      { "You sense no ki.", gone },
      { "No one is around by that name.", gone },
      { "^You can't seem to sense .* ki from here", gone },
      { "You are attacked and lose the trail!", again(8) },
      { "You lose the trail.", again(3) },
      -- from another world it starts tracking, and loses the trail before the first step
      { "'s ki trail.", function()
        if not run.here and (G.rooms or 0) == rooms then gone() else after("pursue", 3, try) end
      end },
      { "You can not concentrate while fighting.", again(5) },
    }, 180, try)
    send("pursue " .. who)
  end
  try()
end
-- Who is who: the word that finds them, and the name that proves it
local WHO = {
  nera = { "nera", "Registrar Nera" }, dema = { "dema", "Dema" }, ilex = { "ilex", "Keeper Ilex" },
  tavi = { "tavi", "Courier Tavi" }, pela = { "pela", "Boatwright Pela" }, sorel = { "sorel", "Engineer Sorel" },
  mevi = { "mevi", "Technician Mevi" }, odo = { "odo", "Routekeeper Odo" }, noll = { "noll", "Tidekeeper Noll" },
  guardian = { "guardian", "the guardian attendant" },
}
G.WHO = WHO
local function see(who, done)
  local w = type(who) == "table" and who or WHO[who]
  pursue(w[1], w[2], done, function()
    if run.here then return fail("Can't sense " .. w[2]) end
    travel(function() pursue(w[1], w[2], done) end)
  end)
end

-- ---------------------------------------------------------------- the bosses
-- find = what `pursue` takes, or see + path from somebody; key = `challenge <key>`
local BOSS = {
  varr       = { name = "Warden Varr", find = "varr", size = "16 trillion" },
  rusk       = { name = "Marshal Rusk", find = "rusk", size = "18 trillion" },
  ulm        = { name = "Salvage Warden Ulm", find = "ulm", size = "20 trillion" },
  engine     = { name = "the Crown Engine", find = "2.engine", size = "26 trillion" },     -- 1. is Engineer Sorel
  forgemaster = { name = "Crown Forgemaster Draz", see = "nera", path = "s6e2n2e", room = "The Forgemaster's Hearth", size = "30 trillion" },
  tamagami   = { name = "Tamagami Number One", find = "tamagami", size = "36 trillion" },
  custodian  = { name = "the Unbound Custodian", see = "mevi", path = "en", room = "The Containment Vault", size = "45 trillion" },
  anise      = { name = "Chief Scientist Anise", see = "mevi", path = "e", room = "Anise's Resonance Laboratory", size = "45 trillion" },
}
local ALIAS = { draz = "forgemaster", warden = "varr", marshal = "rusk", tama = "tamagami", crown = "engine" }
G.BOSS = BOSS

-- `challenge` until it is taken up, then until the boss is dead. A boss that is away comes back at the
-- bosses' respawn: look again every minute.
local function boss(key, done)
  local b = BOSS[key]
  local tries = 0
  local try
  local function wait(why)
    tries = tries + 1
    if tries > 30 then return fail(b.name .. " never came back") end
    if tries == 1 then say(b.name .. " " .. why .. ": trying again every minute") end
    after("back", 60, try)
  end
  local function challenge()
    local dead = false
    watch("dead", { { b.name .. " is dead!", function()
      dead = true
      unwatch("ask")
      mine().beat[key] = true
      save()
      send("get all")
      after("fought", 2, done)
    end } }, 1500, function() fail("The fight with " .. b.name .. " didn't end in 25 minutes") end)
    ask("challenge " .. key, "Your challenge is accepted", 8, function()
      if not dead and G.attack ~= "kill" then send(G.attack .. " " .. key) end      -- the challenge itself starts the fight
    end, function()
      if dead then return end
      unwatch("dead")
      wait("doesn't take the challenge")
    end)
  end
  try = function()
    if b.see then return see(b.see, function() walk(b.path, b.room, challenge) end) end
    pursue(b.find, b.name, challenge, function()
      if not run.here then return see("nera", try) end         -- not in the realm yet, maybe
      wait("is away")
    end)
  end
  say(b.name .. " (" .. b.size .. ")")
  try()
end

-- The answer to an announced blow: "Only the marked fighter can cut tether; two rounds to respond!".
-- Only in a challenge, and only an answer known from the fights or named by the boss's own room
-- ("challenge rusk. Brace sweep when he winds the chain."). A blow at somebody else is left alone when the
-- game gave your name; a profile's name may be anything (the iOS client says CKMud), so without it every
-- blow is answered: the game takes the answer from the marked fighter only.
local ANSWERS = { ["ground chain"] = true, ["brace sweep"] = true, ["cut tether"] = true, ["vent furnace"] = true,
  ["quench hammer"] = true, ["ground coil"] = true, ["yield feint"] = true, ["yield weight"] = true }
local recent = {}
function G.warning(s, who)
  local cmd = s:match("can (%l+ %l+); two rounds") or s:match("must use (%l+ %l+)%.") or s:match("must choose (%l+ %l+)")
  if not cmd then return nil end
  if who and not has(s:lower(), who:lower()) then return nil end
  return cmd
end
local function duel(l)
  if has(l, "Your challenge is accepted.") then G.fighting, recent = true, {}; return end
  if l:find("^When your local quest permits: challenge ") then G.hint = l:lower() end
  if not G.fighting then return end
  if l:find("^You are dead!") then G.fighting = false; return end
  for _, b in pairs(BOSS) do if l:find(b.name .. " is dead!", 1, true) then G.fighting = false; return end end
  l = l:match("^%s*(.-)%s*$")
  if l == "" or l:sub(1, 1) == "[" then recent = {}; return end
  recent[#recent + 1] = l
  if #recent > 3 then table.remove(recent, 1) end
  if not has(l, "respond!") then return end
  local cmd = G.warning(table.concat(recent, " "), gameName())
  recent = {}
  if not cmd or G.answer == "off" then return end
  if ANSWERS[cmd] or (G.hint and has(G.hint, cmd)) then return send(cmd) end
  info("red", "Answer this one yourself, quickly: " .. cmd)
end

-- ---------------------------------------------------------------- the main story
local story          -- read the docket, do the next part
local function account(done)
  see("nera", function() hear("say account", function() done() end, 3) end)
end

-- Names in the Ash
local WITNESS = "Nera asks how to keep the testimony, and the choice is for good: dr1 witness publish (the public "
  .. "register, where the officers see it too) or dr1 witness shelter (sealed copies for the families, Dema's name "
  .. "kept out). Then dr1 start"
local function names(docket)
  say("Names in the Ash: the docket, the axle and Dema")
  local function report()
    see("nera", function()
      hear("say report", function()
        local w = mine().witness
        if not w then G.stop(true); return info("yellow", WITNESS) end
        hear("say " .. w, function() if shared() then mine().witness = nil; save() end; story() end, 3)
      end, 3)
    end)
  end
  local function dema()
    if not has(docket, "say convoy to Dema") then return report() end
    see("dema", function() hear("say convoy", report) end)
  end
  local function axle()
    if not has(docket, "inspect axle") then return dema() end
    see("nera", function() walk("3s", nil, function() hear("inspect axle", dema) end) end)
  end
  if not has(docket, "read docket") then return axle() end
  see("nera", function() walk("n", "The Copying Room", function() hear("read docket", axle) end) end)
end

-- The four local stories: the giver's word, the fieldbook, three checks on the way out, a boss
local LOCAL = {
  water = { who = "ilex", word = "water", book = "waterbook", boss = "varr", title = "Water Before Iron",
    todo = { { "2e", "read gauge" }, { "ed", "trace diversion" }, { "e", "isolate main" } } },
  road = { who = "tavi", word = "road", book = "roadbook", boss = "rusk", title = "The Names on the Wagon",
    todo = { { "e", "read signal" }, { "e", "inspect tracks" }, { "ed", "say passengers" } } },
  boat = { who = "pela", word = "passage", book = "shorebook", boss = "ulm", title = "A Boat Worth Trusting",
    todo = { { "e", "sight buoy" }, { "e", "inspect hull" }, { "e", "say departure" } } },
  rescue = { who = "sorel", word = "rescue", book = "rescuebook", boss = "engine", title = "Bring Them Out Alive",
    todo = { { "e", "open vent" }, { "e", "test lift" }, { "de", "light beacon" } } },
}
G.LOCAL = LOCAL
local NOBOOK = "You do not see that here."
local function localStory(id, done)
  local s = LOCAL[id]
  run.rounds = run.rounds or {}
  hear("look " .. s.book, function(book)
    if has(book, "Local story complete") then return done() end
    run.rounds[id] = (run.rounds[id] or 0) + 1
    if run.rounds[id] > 3 then return fail(s.title .. " is still not done after three tries") end
    say(s.title)
    local function report()
      see(s.who, function()
        ask("say report", "The preparations are sound", 5, function()
          boss(s.boss, function()
            see(s.who, function() hear("say report", function() localStory(id, done) end, 3) end)
          end)
        end, function() localStory(id, done) end)          -- reported already, or a check is missing
      end)
    end
    local function checks(notes)
      local i = 0
      local function nxt()
        i = i + 1
        local t = s.todo[i]
        if not t then return report() end
        walk(t[1], nil, function()
          -- "Read gauge at the Spill Tower" is in the notes until it has been done
          local pending = t[2]:sub(1, 1):upper() .. t[2]:sub(2)
          if not has(notes, pending) then return nxt() end
          hear(t[2], nxt)
        end)
      end
      local left = false
      for _, t in ipairs(s.todo) do if has(notes, t[2]:sub(1, 1):upper() .. t[2]:sub(2)) then left = true end end
      if not left then return report() end
      see(s.who, nxt)
    end
    if not has(book, NOBOOK) then return checks(book) end
    see(s.who, function()
      hear("say " .. s.word, function()
        hear("look " .. s.book, function(notes)
          if not has(notes, NOBOOK) then return checks(notes) end
          hear("say notes", function()                     -- the book was lost
            hear("look " .. s.book, function(again)
              if has(again, NOBOOK) then return fail("No fieldbook from " .. WHO[s.who][2]) end
              checks(again)
            end)
          end)
        end)
      end, 3)
    end)
  end)
end

local function regions()
  localStory("water", function() localStory("road", function() localStory("boat", function()
    hear("look rescuebook", function(book)
      local function rescue() localStory("rescue", function() account(story) end) end
      if not has(book, NOBOOK) then return rescue() end
      account(rescue)
    end)
  end) end) end)
end

-- a boss, then Nera's word on it. Beaten before (stopped on the way back)? Then only the word.
local function finale(key)
  local p = mine()
  local function tell() p.beat[key] = nil; save(); account(story) end
  if p.beat[key] then return tell() end
  boss(key, tell)
end
local ANISE = "Anise signed the transfers, and the choice is for good: dr1 anise help (she gets the crew out, you "
  .. "fight the Unbound Custodian) or dr1 anise oppose (you fight Anise). Both finish the investigation. Then dr1 start"
local function anise()
  local c = mine().anise
  if not c then G.stop(true); return info("yellow", ANISE) end
  local key = c == "help" and "custodian" or "anise"
  if mine().beat[key] then return finale(key) end
  see("mevi", function() hear("say terms", function() hear("say choose " .. c, function() finale(key) end) end) end)
end

-- Odo's commission: a marker at three entrances, and Sir Warp knows the way here
local function pin()
  run.stage = "pin"
  forgetChoices()             -- the investigation is over (or not asked about)
  say("Odo's portal pin")
  local function done()
    G.stop(true)
    mine().pin = true
    save()
    info("green", "The First Demon Realm pin is registered with Sir Warp")
  end
  see("odo", function()
    hear("say pin", function(t)
      if has(t, "is registered with Sir Warp") then return done() end
      if not has(t, "ttune marker") and not has(t, "marker") then
        G.stop(true)
        return info("yellow", "Odo has no more work on the pin (done already?)")
      end
      local stops, i = { "ilex", "tavi", "pela" }, 0
      local function nxt()
        i = i + 1
        if not stops[i] then
          return see("odo", function()
            ask("say pin", "is registered with Sir Warp", 6, done, function() fail("Odo didn't register the pin") end)
          end)
        end
        see(stops[i], function() walk("w", nil, function() hear("attune marker", nxt) end) end)
      end
      nxt()
    end, 3)
  end)
end

-- What the docket says, and what to do about it (the first that matches)
local DOCKET = {
  { "The investigation is complete.", "pin" }, { "The signed orders lead to Chief Scientist Anise", "anise" },
  { "challenge forgemaster", "draz" }, { "Help Ilex secure water", "regions" }, { "Say search to Nera", "search" },
  { "First complete and file the missing-convoy investigation", "names" },
}
G.DOCKET = DOCKET
local PART = {
  pin = pin, anise = anise, regions = regions, names = names,
  draz = function() finale("forgemaster") end,
  search = function() see("nera", function() hear("say search", story) end) end,
  begin = function() see("nera", function() hear("say missing", story, 3) end) end,
}
story = function()
  hear("look docket", function(t)
    local part
    for _, d in ipairs(DOCKET) do if has(t, d[1]) then part = d[2]; break end end
    if not part then
      if not has(t, NOBOOK) then return fail("The docket says nothing I know (send Vorrac what look docket shows)") end
      part = "begin"
    end
    run.stage = part
    run.seen = run.seen or {}
    run.seen[part] = (run.seen[part] or 0) + 1
    if run.seen[part] > 3 then return fail("Still at the same part of the story after three tries (" .. part .. ")") end
    PART[part](t)
  end)
end

-- ---------------------------------------------------------------- Tamagami Number One
local function tamagami()
  local function won()
    G.stop(true)
    info("green", "Tamagami Number One is beaten: the One-Star Dragon Ball is yours")
  end
  local function fight() boss("tamagami", won) end
  local function trial()
    say("The storm-damaged trial: Noll's chart, the seal, the sight, then the three stations")
    see("noll", function() hear("ask noll guardian", function()
      walk("w", "The Relief Wreck", function() hear("inspect wardseal", function()
        walk("w", "The Bell Buoy Lookout", function() hear("align sight", function()
          see("guardian", function()
            walk("n", "The Balance Stone", function() hear("balance weight", function()
              walk("2s", "The Silent Gong", function() hear("still gong", function()
                walk("ne", "The Distance Line", function() hear("respect line", function()
                  walk("w", "The Guardian's Court", function()
                    ask("say report", { "The trial is true", "Challenge tamagami on the dais" }, 6, fight,
                      function() fail("The attendant didn't take the report (look trialstone)") end)
                  end)
                end) end)
              end) end)
            end) end)
          end)
        end) end)
      end) end)
    end) end)
  end
  see("guardian", function(greeting)
    if has(greeting, "Your victory is recorded") or mine().beat.tamagami then return fight() end
    hear("say trial", trial, 3)
  end)
end

-- ---------------------------------------------------------------- the side jobs
-- `route <job>` says where the next step is from here and what to type there
local SIDE = {
  { "screen", "bessa", "Screenkeeper Bessa" }, { "relief", "hurn", "Keeper Hurn" }, { "mealcrate", "daro", "Daro the meal courier" },
  { "harness", "zekk", "Mender Zekk" }, { "roadrelief", "vesh", "Relief Keeper Vesh", "relief" }, { "waymarks", "scout", "A cart scout" },
  { "reliefcradle", "velsa", "Launch keeper Velsa" }, { "channelviews", "tessu", "Channel reader Tessu" },
  { "rescueclaim", "renet", "Claim examiner Renet" }, { "voyagevoices", "saya", "Tide archivist Saya" },
  { "reliefstock", "marn", "Freight clerk Marn" }, { "washbranch", "pumpwright", "Pumpwright Nemi" },
  { "lockerwitness", "ivo", "Recovery surveyor Ivo" }, { "honestcount", "oram", "Records clerk Oram" },
}
G.SIDE = SIDE
-- commands no job asks for
local NEVER = { quit = true, give = true, drop = true, junk = true, sell = true, kill = true, remort = true, delete = true }
local function safe(cmd)
  local verb = cmd:match("^(%l+)")
  return verb and not NEVER[verb] and not cmd:find("[^%l%d ]") and true or false
end
-- "To The Press Bay: west, south. Then inspect counter." or "Your next task is here. check buckle."
function G.route(t)
  local cmd = t:match("Your next task is here%. ([%l%d ]+)%.") or t:match("Your contact is here%. ([%l%d ]+)%.")
  if cmd then return {}, nil, safe(cmd) and cmd or nil end
  local room, way, last = t:match("To (The [^:]+): ([%l%d, ]+)%. Then ([%l%d ]+)%.")
  if not room then room, way, last = t:match("To (%u[^:%.]*): ([%l%d, ]+)%. Then ([%l%d ]+)%.") end
  if not room then return nil end
  local list = gameDirs(way)
  if not list or not safe(last) then return nil end
  return list, room, last
end
local function sideJob(job, done)
  local word = job[4] or job[1]
  local p = mine()
  local n, paid = 0, false
  local function finished()
    p.side[job[1]] = true
    save()
    after("next", 1, done)
  end
  local function nxt()
    if paid then return finished() end
    n = n + 1
    if n > 15 then return fail("The job " .. word .. " never ended") end
    hear("route " .. word, function(t)
      local way, room, cmd = G.route(t)
      if not way or not cmd then return fail("No directions for " .. word .. " (route " .. word .. ")") end
      if cmd == "say " .. word then return finished() end       -- not on offer any more: done before
      walk(way, room, function()
        watch("paid", { { "^You have received %d+ tokens%.", function() paid = true end } })
        hear(cmd, nxt)
      end)
    end)
  end
  say("Side job: " .. job[1] .. " (" .. job[3] .. ")")
  see({ job[2], job[3] }, function() hear("say " .. word, nxt, 3) end)
end
local function side(arg)
  local list = {}
  for _, j in ipairs(SIDE) do
    if arg and arg == j[1] or not arg and not mine().side[j[1]] then list[#list + 1] = j end
  end
  if #list == 0 then
    G.stop(true)
    return info("yellow", arg and ("No side job called " .. arg .. " (dr1 status lists them)") or "All fourteen side jobs are done")
  end
  local i = 0
  local function nxt()
    i = i + 1
    if list[i] then return sideJob(list[i], nxt) end
    G.stop(true)
    info("green", #list == 1 and "The side job is done" or "The side jobs are done")
  end
  nxt()
end

-- ---------------------------------------------------------------- the city's paid jobs
-- `say help <job>` at the giver: "At Drill Court, inspect mealboard. From here: north, west, ..." and
-- then back to report, or a delivery ("At Scale Hall, give chainsample dekk. From here: ..."), which
-- ends where it is handed over.
local CITY = {
  { "suppercount", "ott", "Runner Ott" }, { "lastverse", "singer", "Singer Nemi" }, { "watercheck", "pellin", "Valvekeeper Pellin" },
  { "measure", "eri", "Chainmaker Eri" }, { "seatcheck", "vela", "Stagekeeper Vela" }, { "notice", "besh", "Printer Besh" },
  { "lamplight", "pavo", "Lamplighter Pavo" }, { "supper", "senra", "Host Senra" },
}
G.CITY = CITY
local PAUSE = 20 * 60
function G.errand(t)
  local room, cmd, way = t:match("At ([^,%.]+), ([%l%d ]+)%. From here: ([%l%d, ]+)%.")
  if not room then return nil end
  local what = cmd:match("^give (%l+) %l+$")                -- a parcel, never a number or `all`
  if not (safe(cmd) or what and what ~= "all" and what ~= "zenni") then return nil end
  local list = gameDirs(way)
  if not list then return nil end
  return list, room, cmd, has(t, "say report")
end
local function clock() return type(os) == "table" and type(os.time) == "function" and os.time() or nil end
local function pause()
  local t, last = clock(), mine().paidAt
  if not t or not last or t < last or t - last >= PAUSE then return nil end
  return math.ceil((PAUSE - (t - last)) / 60)
end
local function city(arg)
  local job
  for _, j in ipairs(CITY) do
    if not job and (arg and arg == j[1] or not arg and not mine().city[j[1]]) then job = j end
  end
  if not job then
    G.stop(true)
    return info("yellow", arg and ("No city job called " .. arg .. " (dr1 status lists them)") or "All eight city jobs are done (dr1 city <job> tries one again)")
  end
  local left = pause()
  if left then G.stop(true); return info("yellow", "The city pays one job every twenty minutes: the next one in about " .. left .. " min") end
  say("City job: " .. job[1] .. " (" .. job[3] .. ")")
  local who = { job[2], job[3] }
  see(who, function()
    hear("say accept " .. job[1], function(t)
      if has(t, "You have only recently taken paid city work") then
        G.stop(true)
        return info("yellow", "The city pays one job every twenty minutes: try again a little later")
      end
      mine().paidAt = clock()
      save()
      hear("say help " .. job[1], function(help)
        local way, room, cmd, report = G.errand(help)
        if not way then return fail("No directions for " .. job[1] .. " in say help " .. job[1] .. ": do this one by hand (thirty minutes)") end
        local function paid()
          G.stop(true)
          mine().city[job[1]] = true
          save()
          info("green", "City job done: " .. job[1] .. ". The next one opens twenty minutes after you took this")
        end
        local TOKENS = "^You have received %d+ tokens%."
        walk(way, room, function()
          if not report then
            return ask(cmd, TOKENS, 8, paid, function() fail("Nobody at " .. room .. " took the parcel (" .. cmd .. ")") end)
          end
          hear(cmd, function()
            see(who, function()
              ask("say report " .. job[1], TOKENS, 8, paid,
                function() fail(job[3] .. " didn't take the report on " .. job[1] .. " (say help " .. job[1] .. ")") end)
            end)
          end, 3)
        end)
      end, 3)
    end, 3)
  end)
end

-- ---------------------------------------------------------------- starting
local function rematch(arg)
  local key = arg and (BOSS[arg:lower()] and arg:lower() or ALIAS[arg:lower()])
  if not key then
    G.stop(true)
    return info("red", "Which boss? varr, rusk, ulm, engine, draz, tamagami, custodian or anise")
  end
  boss(key, function() G.stop(true); info("green", BOSS[key].name .. " is beaten") end)
end
local JOBS = { start = function() story() end, pin = pin, tamagami = tamagami, side = side, city = city, boss = rematch }
local function begin(job, arg)
  G.stop(true)
  run.active, run.job = true, job
  JOBS[job](arg)
end
G.begin = begin

-- every line from the game
function G.line(l)
  if l:find("^Status:%s") and G.prev then
    G.where = G.prev:gsub("^%s+", ""):gsub("%s+$", "")
    G.rooms = (G.rooms or 0) + 1
    if run.active and run.onRoom then run.onRoom() end
  end
  G.prev = l
  duel(l)
  if not run.active then return end
  if run.heard then run.heard[#run.heard + 1] = l end
  if l == "You are dead!  You are sent to the Next Dimension." then run.quiet = nil; return fail("You died") end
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
local function tally(list, done)
  local t = {}
  for _, j in ipairs(list) do t[#t + 1] = (done[j[1]] and "<green>" or "<grey>") .. j[1] end
  return table.concat(t, " ")
end
function G.status()
  local p = mine()
  info("white", "Side jobs (green: done with dr1): " .. tally(SIDE, p.side))
  info("white", "City jobs: " .. tally(CITY, p.city) .. "<white>" .. (pause() and (". Next in about " .. pause() .. " min") or ""))
  info("white", "Choices: witness " .. (p.witness or "not made") .. ", anise " .. (p.anise or "not made"))
  info("white", "Attack: " .. G.attack .. ". Travel: " .. G.travel .. ". Answers to the bosses: " .. G.answer)
  if run.active then info("white", "Running: " .. tostring(run.stage or run.job)) end
end

G.HELP = {
  { "dr1 start",          "Registrar Nera's investigation from wherever you are in it, then the portal pin" },
  { "dr1 witness <how>",  "Your answer to Nera, for good: publish or shelter (dr1 start stops to ask)" },
  { "dr1 anise <how>",    "Your answer at the laboratory, for good: help or oppose (it stops to ask)" },
  { "dr1 pin",            "Only Odo's pin: Sir Warp then knows the First Demon Realm" },
  { "dr1 tamagami",       "The guardian's trial, then Tamagami Number One: the One-Star Dragon Ball" },
  { "dr1 side [job]",     "The fourteen side jobs (150 tokens each, no fights), or one of them" },
  { "dr1 city [job]",     "The city's next paid job (650 tokens, one every twenty minutes)" },
  { "dr1 boss <name>",    "One boss again: varr, rusk, ulm, engine, draz, tamagami, custodian, anise" },
  { "dr1 answer on|off",  "Answer the bosses' announced blows, also in fights you start yourself" },
  { "dr1 stop",           "Stop" },
  { "dr1 status",         "Jobs done, choices and settings" },
  { "dr1 attack <cmd>",   "Sent when a challenge is taken up (default kill: the challenge is enough)" },
  { "dr1 travel <cmds>",  "Your own way from anywhere to this realm's map, `;` between commands" },
  { "",                   "  (default warp: Duu's Golden Wrapper and Sir Warp, or the tunnel before the pin)" },
  { "dr1 reset",          "Forget this character's progress and choices" },
  { "dr1 update",         "Update this package" },
}
function G.help()
  info("cyan", "DR1 " .. G.VERSION .. ", the First Demon Realm quests:")
  for _, h in ipairs(G.HELP) do out(string.format("<white>  %-20s<grey>%s\n", h[1], h[2])) end
  out("<grey>  The bosses: Varr 16, Rusk 18, Ulm 20, the Crown Engine 26, Draz 30, Tamagami 36, the\n"
    .. "  Custodian or Anise 45 trillion.\n")
end

local CHOICES = { witness = { publish = true, shelter = true }, anise = { help = true, oppose = true } }
function G.command(c, arg)
  if c == nil or c == "help" then return G.help() end
  c = c:lower()
  if c == "run" or c == "nera" then c = "start" end
  if c == "tama" then c = "tamagami" end
  if JOBS[c] then return begin(c, arg and arg:lower()) end
  if c == "stop" then return G.stop() end
  if c == "status" then return G.status() end
  if CHOICES[c] then
    local a = arg and arg:lower()
    if not CHOICES[c][a or ""] then return info("yellow", c == "witness" and WITNESS or ANISE) end
    mine()[c] = a
    save()
    return info("white", "Noted: " .. c .. " " .. a .. ". dr1 start goes on")
  end
  if c == "answer" then
    if arg == "on" or arg == "off" then G.answer = arg; save() end
    return info("white", "Answers to the bosses: " .. G.answer)
  end
  if c == "attack" or c == "travel" then
    if arg then G[c] = arg; save() end
    return info("white", (c == "attack" and "Attack: " or "Travel: ") .. G[c])
  end
  if c == "reset" then G.progress[me() or "?"] = nil; mine(); save(); return info("white", "Forgot this character's progress") end
  info("red", "Unknown command. Type `dr1 help`.")
end

-- Gumshoe's repeat waits while a run is going (tools/shared/CKMudBusy.lua)
if type(rawget(_G, "CKMudBusy")) == "table" then CKMudBusy.register("DR1", function() return run.active end) end
