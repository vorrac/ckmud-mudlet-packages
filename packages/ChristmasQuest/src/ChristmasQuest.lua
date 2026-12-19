-- ChristmasQuest: the Christmas event, from Roshi Clause's gift to Grinch Piccolo. Type `xmas help`.
-- Roshi Clause's daily present (a Ticket to the Polar Express), the Conductor in King Cold Square,
-- the train to the North Pole, the Winter Moon, Piccolo's snowman lookout, Santa's three stolen
-- presents, the snowman guards, Santa's house and Robot Santa, the mechanoid reindeer, cornering
-- Piccolo, then Grinch Piccolo on Earth and Robot Santa's last fights on Iceria.
-- The gift, Robot Santa and the reindeer can be turned off; Grinch Piccolo is the point.
-- Routes and lines from Vorricer's logs (December 2026).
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

xmas = xmas or {}
local X = xmas

-- ---------------------------------------------------------------- settings
X.DEFAULTS = {
  attack = "kill",              -- on everything that fights back
  moon   = "kishot moon",       -- any ki attack breaks the Winter Moon; every race has kishot
  travel = "crecall;leave",     -- gets you to space, to pursue across planets (Conductor, Grinch, Robot Santa)
  bag    = "",                  -- where you keep the Polar Express ticket (empty: carried)
  gift   = true,                -- Roshi Clause's daily present first
  santa  = true,                -- Santa's house, the elves and Robot Santa
  deer   = true,                -- the nine mechanoid reindeer
  loot   = true,                -- `get all` after each boss
}
X.set = X.set or {}
for k, v in pairs(X.DEFAULTS) do if X.set[k] == nil then X.set[k] = v end end
local S = X.set
local FILE = (type(getMudletHomeDir) == "function" and getMudletHomeDir() or ".") .. "/christmasquest.lua"
local function save() if type(table.save) == "function" then pcall(table.save, FILE, S) end end
do
  local t = {}
  if type(table.load) == "function" and fileExists(FILE) then pcall(table.load, FILE, t) end
  for k, v in pairs(t) do if X.DEFAULTS[k] ~= nil and type(v) == type(X.DEFAULTS[k]) then S[k] = v end end
end

local function info(color, msg) cecho("\n<" .. color .. ">[xmas] " .. msg .. "\n") end
local function sendAll(cmds) for c in tostring(cmds or ""):gmatch("[^;]+") do send(c) end end
local function now() return type(getEpoch) == "function" and getEpoch() or os.time() end

-- ---------------------------------------------------------------- game lines
X.TRACKED   = "^You have successfully tracked down (.+)!$"
X.HERE      = "You're already in the same room!!"
X.NO_TRAIL  = { "^You can't seem to sense .+'s ki from here%.$", "^You lose .+'s ki trail%.$",
                "^No one is around by that name%.$", "^You sense no ki%.$" }
X.SPACE     = "You can 'land' here."
X.TRAIN_UP  = "The Polar Express is awaiting passengers here."
X.ABOARD    = "^%[Quest: Conductor%] Alllllll Aboard!!!"
X.BOARDED   = "You board the train bound for the North Pole."
X.MOON_HIT  = "into the Winter Moon for"
X.MOON_DOWN = { "shatters into glowing debris!", "[Quest: Bulma] The Winter Moon is gone" }
X.PRESENT   = "A stolen present lies half buried in the snow."
X.GOT       = "You get a stolen present."
X.HANDED    = "^You hand Bulma %d+ of Santa's stolen presents"
X.SLUSH     = "[Quest: Vegeta] Piccolo's snowmen are nothing but slush now."
X.FLED      = "Robot Santa hops on his sleigh and flies off."
X.SUMMONED  = "[Quest: Robot Santa] Hoooo Hoooo Hoooo!"
X.GRINCH_UP = "[RAID: Grinch Piccolo] Noise, noise, NOISE!"
X.DEER = { "Dasher", "Dancer", "Prancer", "Vixen", "Comet", "Cupid", "Donner", "Blitzen", "Rudolph" }
X.ELVES = { { "jingle", "Jingle Twizzlestix" }, { "tinsel", "Tinsel Jollygood" }, { "elfie", "Elfie the Elf" } }
X.LANE = "Santa's Village: Candy Cane Lane"
X.KEYPAD = "buns"
X.STAGES = { "gift", "ticket", "moon", "lookout", "presents", "bulma", "snowmen", "santa", "deer", "corner", "grinch", "robot" }

local function anyMatch(l, list) for _, p in ipairs(list) do if l:find(p) then return true end end end

-- ---------------------------------------------------------------- the run
local run = {}
X._run = function() return run end
local function setTimer(secs, fn)
  if run.timer then killTimer(run.timer) end
  run.timer = tempTimer(secs, function() run.timer = nil; if run.active then fn() end end)
end
local function stopTimer() if run.timer then killTimer(run.timer); run.timer = nil end end
local function stopBeat() if run.beat then killTimer(run.beat); run.beat = nil end end

function X.stop(quiet)
  local was = run.active
  stopTimer(); stopBeat()
  run = {}
  if was and not quiet then info("yellow", "Stopped") end
end
local function fail(msg) X.stop(true); info("red", msg .. " - stopped") end
local function waitFor(what, secs, handler, onTimeout)
  run.wait, run.handler = what, handler
  setTimer(secs, onTimeout or function() fail("Timed out waiting for " .. what) end)
end

-- the stages, in order; each ends with nextStage()
local STAGE = {}
local function nextStage()
  stopBeat()
  run.fight, run.room, run.handler, run.retry = nil, nil, nil, nil
  run.at = run.at + 1
  local name = X.STAGES[run.at]
  if not name then
    local santa = run.santaDead
    X.stop(true)
    return info("green", "Christmas done: Grinch Piccolo is beaten" .. (santa and " and Robot Santa too" or ""))
  end
  run.stage = name
  setTimer(1.5, STAGE[name])
end
local function skip(msg) info("yellow", msg); nextStage() end

-- crecall;leave into space, then `then_` (pursue across planets)
local function travel(then_)
  if S.travel == "" then return then_() end
  run.retry = function() travel(then_) end
  sendAll(S.travel)
  waitFor("space", 15, function(l) if l == X.SPACE then setTimer(1, then_); return true end end, then_)
end

-- pursue `who`; arrived(), or lost(line) when there's no trail
local function pursue(who, arrived, lost, secs)
  run.retry = function() pursue(who, arrived, lost, secs) end
  run.room = nil
  send("pursue " .. who)
  waitFor(who, secs or 120, function(l)
    if l:find(X.TRACKED) or l == X.HERE then setTimer(1, arrived); return true end
    if anyMatch(l, X.NO_TRAIL) then
      if lost then lost(l) else fail("Can't find " .. who .. ": " .. l) end
      return true
    end
  end)
end

-- fight `name` (attacked as `kw`) until "<name> is dead!"; the attack goes out again when nothing
-- has happened for a while ([Target: ...] on the prompt says the fight is on)
local function fight(kw, name, done, opts)
  opts = opts or {}
  run.retry = function() fight(kw, name, done, opts) end
  run.fight = { kw = kw, name = name, done = done, opts = opts, seen = now() }
  send(S.attack .. " " .. kw)
  stopBeat()
  local function beat()
    run.beat = nil
    local f = run.fight
    if not (run.active and f) then return end
    if now() - f.seen >= 8 then send(S.attack .. " " .. kw); f.seen = now() end
    run.beat = tempTimer(5, beat)
  end
  run.beat = tempTimer(5, beat)
  run.wait, run.handler = name .. " to die", opts.handler
  setTimer(opts.secs or 900, function() fail("The fight with " .. name .. " is taking too long") end)
end
local function dead(l, name)
  return l:lower():find(name:lower() .. " is dead!", 1, true) == 1
end
-- after a kill: pick up the drops, then on
local function looted(after)
  if S.loot then setTimer(1, function() send("get all"); setTimer(1.5, after) end) else setTimer(1, after) end
end

-- walk `steps` ({ dir, room }...), then done()
local function walk(steps, done, i)
  i = i or 1
  local s = steps[i]
  if not s then return done() end
  run.retry = function() walk(steps, done, i) end
  send(s[1])
  waitFor(s[2], 15, function(l)
    if l == s[2] then setTimer(0.5, function() walk(steps, done, i + 1) end); return true end
    if l == "Alas, you cannot go that way..." then fail("Couldn't go " .. s[1] .. " towards " .. s[2]); return true end
  end)
end

-- ---- Roshi Clause's daily present
STAGE.gift = function()
  if not S.gift then return nextStage() end
  info("white", "Roshi Clause's present")
  travel(function()
    pursue("claus", function()
      send("say yes")
      waitFor("Roshi Clause", 10, function(l)
        if l:find("Roshi Clause gives you", 1, true) then
          send("unwrap")
          waitFor("the present", 8, function(t)
            if t:find("A Ticket to the Polar Express", 1, true) then info("green", "Unwrapped: a Ticket to the Polar Express"); nextStage(); return true end
          end, nextStage)
          return true
        end
        local mins = l:match("you still have (%d+) minutes till your eligible again")
        if mins then info("white", "Roshi Clause: next present in " .. mins .. " minutes"); nextStage(); return true end
      end, nextStage)
    end, function(l) skip("Can't find Roshi Clause (" .. l .. "): on to the Conductor") end)
  end)
end

-- ---- the Conductor and the train
local function board()
  send("board")
  waitFor("the train", 15, function(l)
    if l == X.BOARDED then info("green", "On the Polar Express to the North Pole"); nextStage(); return true end
  end)
end
local function giveTicket(fromBag)
  send("give polar conductor")
  waitFor("the Conductor", 10, function(l)
    if l:find(X.ABOARD) or l:find("You give A Ticket to the Polar Express to Conductor", 1, true) then setTimer(1, board); return true end
    if l:find("^You don't seem to have") then
      if S.bag ~= "" and not fromBag then
        send("get polar " .. S.bag); setTimer(1, function() giveTicket(true) end)
      else
        fail("No Ticket to the Polar Express" .. (S.bag ~= "" and (" (not in " .. S.bag .. " either)") or "")
          .. ": Roshi Clause gives one a day (xmas set bag <container> if you keep it in one)")
      end
      return true
    end
  end)
end
STAGE.ticket = function()
  info("white", "To the Conductor in King Cold Square")
  travel(function()
    run.trainUp = false
    pursue("conductor", function()
      -- someone already called the train: just get on
      if run.trainUp then return board() end
      giveTicket(false)
    end)
  end)
end

-- ---- the Winter Moon: any ki attack, until it shatters
STAGE.moon = function()
  info("white", "Breaking the Winter Moon (" .. S.moon .. ")")
  run.moonTries, run.moonHits = 0, 0
  local function shoot()
    run.moonTries = run.moonTries + 1
    -- three tries without a hit: someone broke it already, or the attack can't reach it
    if run.moonTries > 3 and run.moonHits == 0 then return skip("No hit on the Winter Moon after 3 tries: carrying on (broken already?)") end
    if run.moonTries > 80 then return fail("The Winter Moon won't break") end
    run.retry = shoot
    send(S.moon)
    waitFor("the Winter Moon", 8, function(l)
      if anyMatch(l, { "shatters into glowing debris!" }) or l:find(X.MOON_DOWN[2], 1, true) then
        info("green", "The Winter Moon is down"); nextStage(); return true
      end
      if l:find(X.MOON_HIT, 1, true) then run.moonHits = run.moonHits + 1; setTimer(1.5, shoot); return true end
    end, shoot)
  end
  shoot()
end

-- ---- Piccolo's snowman lookout on the Hot Chocolate Peak
STAGE.lookout = function()
  info("white", "Piccolo's snowman lookout")
  pursue("lookout", function()
    fight("lookout", "a snowman lookout", function() nextStage() end)
  end, function(l) skip("No snowman lookout (" .. l .. "): on to the presents") end)
end

-- ---- the three stolen presents: the Summit (down from the Peak), the Workshop Office, the end of Candy Cane Lane
local function getPresent(after)
  send("get present")
  waitFor("the present", 5, function(l)
    if l == X.GOT then run.presents = (run.presents or 0) + 1; info("green", "Present " .. run.presents .. " of 3"); setTimer(0.5, after); return true end
  end, after)
end
-- Candy Cane Lane: look through it, room by room, for the present (the exits name the rooms next door)
local OPP = { north = "south", south = "north", east = "west", west = "east" }
local STEP = { north = { 0, 1 }, south = { 0, -1 }, east = { 1, 0 }, west = { -1, 0 } }
local function searchLane(done)
  local pos, seen, back = { 0, 0 }, { ["0,0"] = true }, {}
  local function key(p) return p[1] .. "," .. p[2] end
  local look
  local function move(dir, backing)
    run.room = nil
    send(dir)
    waitFor("Candy Cane Lane", 15, function(l)
      if l == X.LANE then
        local d = STEP[dir]; pos = { pos[1] + d[1], pos[2] + d[2] }
        if not backing then back[#back + 1] = OPP[dir] end
        seen[key(pos)] = true
        setTimer(1, look); return true
      end
      if l == "Alas, you cannot go that way..." then setTimer(0.5, look); return true end
    end, look)
  end
  look = function()
    local r = run.room or {}
    if r.present then return getPresent(done) end
    for _, dir in ipairs({ "north", "east", "south", "west" }) do
      local d = STEP[dir]
      if (r.exits or {})[dir] == X.LANE and not seen[(pos[1] + d[1]) .. "," .. (pos[2] + d[2])] then return move(dir) end
    end
    local b = table.remove(back)
    if not b then info("yellow", "No present found on Candy Cane Lane"); return done() end
    move(b, true)
  end
  look()
end
STAGE.presents = function()
  info("white", "Santa's stolen presents")
  run.presents = run.presents or 0
  -- after the lookout we stand on the Peak; the Summit is just below
  send("down")
  waitFor("the Summit", 10, function(l)
    if l == "Santa's Village: Hot Chocolate Summit" then setTimer(1, function() getPresent(function()
      pursue("krillin", function()
        walk({ { "n", "Santa's Village: Toy Workshop" }, { "e", "Santa's Village: Toy Workshop" }, { "n", "Santa's Village: Workshop Office" } }, function()
          getPresent(function()
            pursue("candy", function()
              if not (run.room and run.room.title == X.LANE) then info("yellow", "The candy wandered off Candy Cane Lane") end
              searchLane(nextStage)
            end, function(l2) skip("Can't find Candy Cane Lane (" .. l2 .. ")") end)
          end)
        end)
      end)
    end) end); return true end
    if l == "Alas, you cannot go that way..." then
      info("yellow", "Not on the Hot Chocolate Peak: tracking the lookout's spot first")
      pursue("lookout", function() STAGE.presents() end, function() fail("Can't find the Hot Chocolate Summit") end)
      return true
    end
  end)
end

-- ---- back to Bulma at the train stop
STAGE.bulma = function()
  info("white", "Taking the presents to Bulma")
  pursue("bulma", function()
    waitFor("Bulma", 6, function(l)
      if l:find(X.HANDED) or l:find("[Quest: Bulma] Every last present", 1, true) then info("green", "Bulma has all of Santa's presents"); nextStage(); return true end
    end, function()
      fail("Bulma didn't take the presents (" .. (run.presents or 0) .. " of 3 found): get the rest and `xmas from bulma`")
    end)
  end)
end
-- Bulma takes them as you arrive, often before the "tracked down" line: catch that too
local function handedEarly(l) return run.stage == "bulma" and (l:find(X.HANDED) or l:find("[Quest: Bulma] Every last present", 1, true)) end

-- ---- the snowman guards at the Toy Workshop door
STAGE.snowmen = function()
  info("white", "Piccolo's snowman guards at the Toy Workshop")
  run.guards = 0
  pursue("krillin", function()
    local function hit()
      fight("snowman", "a snowman guard", function()
        run.guards = run.guards + 1
        if run.guards >= 4 or run.slush then info("green", "The snowmen are slush"); return nextStage() end
        setTimer(1, hit)
      end, { handler = function(l) if l:find(X.SLUSH, 1, true) then run.slush = true end end })
    end
    hit()
  end)
end

-- ---- Santa's house: the keypad, the key, the three elves, then Robot Santa in the Big Man's Bedroom
local function robotFirst(after)
  pursue("santa", function()
    fight("santa", "Robot Santa", function() run.santaDead = true; looted(after) end,
      { handler = function(l) if l == X.FLED then run.santaFled = true; run.fight = nil; info("green", "Robot Santa flew off to Iceria: he's left for after Grinch Piccolo"); stopBeat(); setTimer(2, after); return true end end })
  end, function(l) info("yellow", "Can't find Robot Santa (" .. l .. ")"); after() end)
end
STAGE.santa = function()
  if not S.santa then return nextStage() end
  info("white", "Santa's house: the key, the elves, Robot Santa")
  pursue("krillin", function()
    walk({ { "n", "Santa's Village: Toy Workshop" }, { "e", "Santa's Village: Toy Workshop" }, { "e", "Santa's Village: Toy Workshop" } }, function()
      send("say " .. X.KEYPAD)
      waitFor("the keypad door", 5, function(l) if l == "The door slides open." then
        walk({ { "n", "Santa's Village: Back Office" } }, function()
          send("get all safe")
          setTimer(1.5, function()
            local i = 0
            local function elf()
              i = i + 1
              local e = X.ELVES[i]
              if not e then
                return robotFirst(nextStage)
              end
              pursue(e[1], function() fight(e[1], e[2], function() looted(elf) end) end,
                function(l2) info("yellow", "Can't find " .. e[2] .. " (" .. l2 .. ")"); elf() end)
            end
            elf()
          end)
        end)
        return true end
      end, function() fail("The keypad door didn't open") end)
    end)
  end)
end

-- ---- the mechanoid reindeer, Dasher to Rudolph, each one after the last
STAGE.deer = function()
  if not S.deer then return nextStage() end
  info("white", "The mechanoid reindeer")
  local i = 0
  local function deer()
    i = i + 1
    local name = X.DEER[i]
    if not name then info("green", "All nine reindeer down"); return nextStage() end
    pursue(name:lower(), function()
      fight(name:lower(), "Mechanoid " .. name, function() looted(deer) end)
    end, function(l)
      if i == 1 then skip("No mechanoid reindeer around (" .. l .. ")")
      else info("yellow", "Can't find Mechanoid " .. name .. ": trying the next one"); deer() end
    end)
  end
  deer()
end

-- ---- corner Piccolo in the Stall at the top of the Reindeer Run
STAGE.corner = function()
  info("white", "Cornering Piccolo in the Stall")
  pursue("piccolo", function()
    send("corner")
    waitFor("Piccolo", 10, function(l)
      if l:find(X.GRINCH_UP, 1, true) or l:find("shoots off toward Earth", 1, true) then info("green", "Piccolo is off to Earth with Santa's sack"); nextStage(); return true end
    end, function() fail("Piccolo didn't run: is he in the Stall?") end)
  end)
end

-- ---- Grinch Piccolo in the wilds south of Roshi Island, Earth
STAGE.grinch = function()
  info("white", "Off to Grinch Piccolo on Earth")
  travel(function()
    pursue("grinch", function()
      fight("grinch", "Grinch Piccolo", function() info("green", "Grinch Piccolo is beaten!"); looted(nextStage) end, { secs = 2700 })
    end, nil, 300)
  end)
end

-- ---- Robot Santa's last fights on Iceria (his death closes the North Pole, so he's last)
STAGE.robot = function()
  if not S.santa or run.santaDead or not run.santaFled then return nextStage() end
  info("white", "Robot Santa on Iceria")
  run.santaLooks = 0
  local function hunt()
    pursue("santa", function()
      fight("santa", "Robot Santa", function() run.santaDead = true; info("green", "Robot Santa is dead"); looted(nextStage) end,
        { secs = 1800, handler = function(l) if l == X.FLED then info("white", "Robot Santa flew off again: after him"); run.fight = nil; stopBeat(); setTimer(3, hunt); return true end end })
    end, function(l)
      run.santaLooks = run.santaLooks + 1
      if run.santaLooks > 15 then return skip("Lost Robot Santa (" .. l .. ")") end
      setTimer(20, hunt)
    end)
  end
  travel(hunt)
end

function X.start(from)
  X.stop(true)
  local at = 0
  if from then
    for i, s in ipairs(X.STAGES) do if s == from then at = i - 1 end end
    if at == 0 and from ~= X.STAGES[1] then return info("red", "No stage '" .. from .. "': " .. table.concat(X.STAGES, ", ")) end
  end
  run = { active = true, at = at }
  -- started past Santa's house: Robot Santa's Iceria fights only if asked for by name
  if from == "robot" then run.santaFled = true end
  info("green", "Christmas: " .. (from and ("from " .. from) or "Roshi Clause to Grinch Piccolo"))
  nextStage()
end

-- A rival jumps you: fight back, then pick up where it was
function X.rival(name)
  if run.rival then return end
  run.rival = { name = name, fight = run.fight }
  run.fight = nil
  stopTimer(); stopBeat()
  info("yellow", "Rival: " .. name .. " - fighting back")
  send(S.attack .. " " .. name:match("^(%S+)"):lower())
  run.wait, run.handler = name .. " to die", nil
  setTimer(600, function() fail("The fight with " .. name .. " is taking too long") end)
end

-- ---------------------------------------------------------------- every line
local DIRS = { North = "north", South = "south", East = "east", West = "west", Up = "up", Down = "down" }
function X.line(l)
  if not run.active or type(l) ~= "string" then return end
  -- the room: title, exits, what's in it
  if l:find("^Santa's Village: ") then run.room = { title = l, exits = {} }; run.exitsOpen = false
  elseif l == "Obvious exits:" then run.exitsOpen = run.room ~= nil
  elseif run.exitsOpen then
    local d, to = l:match("^(%a+)%s+%-%s+(.+)$")
    if d and DIRS[d] then run.room.exits[DIRS[d]] = to else run.exitsOpen = false end
  end
  if l == X.PRESENT and run.room then run.room.present = true end
  if l == X.TRAIN_UP then run.trainUp = true end
  if l:find("^%[Target: ") and run.fight then run.fight.seen = now() end

  local rival = l:match("^(.-) flies out of nowhere and attacks you!")
  if rival then return X.rival(rival) end
  if run.rival then
    if dead(l, run.rival.name) then
      run.rival = nil
      info("green", "Rival down")
      setTimer(2, function() if run.retry then run.retry() end end)
    end
    return
  end
  if handedEarly(l) then info("green", "Bulma has all of Santa's presents"); return nextStage() end
  if run.fight then
    local f = run.fight
    if f.opts.handler and f.opts.handler(l) then return end
    if dead(l, f.name) then run.fight = nil; stopBeat(); stopTimer(); return f.done() end
    return
  end
  if run.handler and run.handler(l) then return end
end

-- ---------------------------------------------------------------- `xmas` alias
local function onoff(v) return v and "on" or "off" end
function X.help()
  cecho("\n<cyan>Christmas: Roshi Clause, the Polar Express, the North Pole and Grinch Piccolo (xmas):\n")
  local rows = {
    { "xmas start", "The whole event: gift, train, North Pole, Grinch Piccolo, then Robot Santa" },
    { "xmas from <stage>", table.concat(X.STAGES, ", ") },
    { "xmas set attack <cmd>", "Attack (now: " .. S.attack .. ")" },
    { "xmas set moon <cmd>", "Any ki attack at the Winter Moon (now: " .. S.moon .. ")" },
    { "xmas set travel <cmds>", "Gets you to space, ;-separated (now: " .. (S.travel ~= "" and S.travel or "none") .. ")" },
    { "xmas set bag <container>", "Where the Polar Express ticket is (now: " .. (S.bag ~= "" and S.bag or "carried") .. ")" },
    { "xmas set gift on|off", "Roshi Clause's daily present first (now: " .. onoff(S.gift) .. ")" },
    { "xmas set santa on|off", "Santa's house, the elves and Robot Santa (now: " .. onoff(S.santa) .. ")" },
    { "xmas set deer on|off", "The nine mechanoid reindeer (now: " .. onoff(S.deer) .. ")" },
    { "xmas set loot on|off", "get all after each boss (now: " .. onoff(S.loot) .. ")" },
    { "xmas stop", "Stop" },
    { "xmas update", "Update ChristmasQuest to the latest release" },
  }
  for _, h in ipairs(rows) do cecho(string.format("  <yellow>%-26s<white>%s\n", h[1], h[2])) end
end

function X.setting(k, v)
  if X.DEFAULTS[k] == nil then return info("red", "No setting '" .. tostring(k) .. "'. Type xmas help") end
  if type(X.DEFAULTS[k]) == "boolean" then
    if v ~= "on" and v ~= "off" then return info("red", "xmas set " .. k .. " on|off") end
    S[k] = v == "on"
  else
    if not v then return info("red", "xmas set " .. k .. " <value>") end
    S[k] = ((k == "travel" or k == "bag") and (v == "off" or v == "none")) and "" or v
  end
  save()
  info("white", k .. ": " .. tostring(type(S[k]) == "boolean" and onoff(S[k]) or (S[k] ~= "" and S[k] or "none")))
end

function X.command(c, arg)
  if c == "start" or c == "go" then X.start()
  elseif c == "from" then X.start(arg)
  elseif c == "set" then
    local k, v = (arg or ""):match("^(%S+)%s*(.*)$")
    X.setting(k, v ~= "" and v or nil)
  elseif c == "stop" then X.stop()
  else X.help() end
end

-- Gumshoe's repeat waits while a run is going (tools/shared/CKMudBusy.lua)
if type(rawget(_G, "CKMudBusy")) == "table" then CKMudBusy.register("ChristmasQuest", function() return run.active end) end
