-- ChristmasQuest: the Christmas event, from Roshi Clause's gift to Grinch Piccolo. Type `xmas help`.
-- Roshi Clause's daily present (a Ticket to the Polar Express), the Conductor in King Cold Square,
-- the train to the North Pole, the Winter Moon, Piccolo's snowman lookout, Santa's three stolen
-- presents, the snowman guards, Santa's house and Robot Santa, the mechanoid reindeer, cornering
-- Piccolo, then Robot Santa's last fights on Iceria and Grinch Piccolo on Earth.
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
-- reinstalled or updated mid-run: the old copy's timers would still fire and stop the new run
if type(X._kill) == "function" then pcall(X._kill) end

-- ---------------------------------------------------------------- settings
X.DEFAULTS = {
  attack = "kill",              -- on everything that fights back
  moon   = "finalk moon",       -- any ki attack breaks the Winter Moon (xmas set moon to change it)
  bag    = "",                  -- where you keep the Polar Express ticket (empty: carried)
  gift   = true,                -- Roshi Clause's daily present first
  santa  = true,                -- Santa's house, the elves and Robot Santa
  deer   = true,                -- the nine mechanoid reindeer
  loot   = true,                -- `get all` after each boss
  join   = false,               -- board a Polar Express someone else called (their North Pole run)
  deaths = 3,                   -- killed by Grinch Piccolo: heal and go back this many times (0: stop)
  vitamin = "vitamin",          -- what to swallow after a senzu, best first ("cig medicine, vitamin")
}
X.set = X.set or {}
for k, v in pairs(X.DEFAULTS) do if X.set[k] == nil then X.set[k] = v end end
local S = X.set
local FILE = (type(getMudletHomeDir) == "function" and getMudletHomeDir() or ".") .. "/christmasquest.lua"
local function save() if type(table.save) == "function" then pcall(table.save, FILE, S) end end
do
  local t = {}
  if type(table.load) == "function" and fileExists(FILE) then pcall(table.load, FILE, t) end
  for k, v in pairs(t) do
    if (X.DEFAULTS[k] ~= nil and type(v) == type(X.DEFAULTS[k])) or ((k == "giftAt" or k == "trainAt") and type(v) == "number")
      or (k == "trainMine" and type(v) == "boolean") then S[k] = v end
  end
end

local function info(color, msg) cecho("\n<" .. color .. ">[xmas] " .. msg .. "\n") end
local function sendAll(cmds) for c in tostring(cmds or ""):gmatch("[^;]+") do send(c) end end
local function now() return type(getEpoch) == "function" and getEpoch() or os.time() end

-- ---------------------------------------------------------------- game lines
X.TRACKED   = "^You have successfully tracked down (.+)!$"
X.HERE      = "You're already in the same room!!"
X.NO_TRAIL  = { "^You can't seem to sense .+'s ki from here%.$", "^You lose .+'s ki trail%.$",
                "^No one is around by that name%.$", "^You sense no ki%.$" }
X.PORTAL    = "You step through the portal."
X.JUMPED    = "You are attacked and lose the trail!"
X.FIGHTING  = "You can not concentrate while fighting."
X.WALKED    = "They don't seem to be here."   -- the target left the room before the attack
X.GIFT_GOT  = "^Roshi Clause gives you A beautifully wrapped christmas present"
-- the Zeno Button: recall to King Kai's Planet, press button to the Grand Atrium, walk to the
-- planet's vortex (pursue doesn't follow a trail from space, so land on the planet first)
X.ZENO = { Earth = { "s", "s" }, Iceria = { "n", "w", "w" } }
X.GIFT_EVERY = 24 * 3600   -- Roshi Clause gives one present a day
X.INV_START = "You are carrying in your Inventory:"
X.INV_END   = "To see additional inventory use:"
X.TICKET    = "A Ticket to the Polar Express"
X.TRAIN_UP  = "The Polar Express is awaiting passengers here."
X.ABOARD    = "^%[Quest: Conductor%] Alllllll Aboard!!!"
X.BOARDED   = "You board the train bound for the North Pole."
-- the train ends: Robot Santa's death, or the hour is up
X.TRAIN_END = { "^%[Quest: Conductor%] Looks like Santa's workshop needs some repairs!",
                "^%[Quest: Conductor%] Thats it folks, The Polar Express is leaving the station" }
X.TRAIN_HOUR = 61 * 60
X.MOON_HIT  = "into the Winter Moon for"
X.MOON_DOWN = { "shatters into glowing debris!", "[Quest: Bulma] The Winter Moon is gone" }
X.PRESENT   = "A stolen present lies half buried in the snow."
X.GOT       = "You get a stolen present."
X.HANDED    = "^You hand Bulma %d+ of Santa's stolen presents"
X.ALL_BACK  = "Bulma says, 'That is all of them!"
X.SOME_BACK = "^Bulma says, 'Thanks! That makes (%d) of 3"
X.SNOWY     = "Santa's Village: Snowy Path"
X.CENTRAL   = "Santa's Village: Hot Chocolate Central"
X.SUMMIT    = "Santa's Village: Hot Chocolate Summit"
X.PEAK      = "Santa's Village: Hot Chocolate Peak"
X.SLUSH     = "[Quest: Vegeta] Piccolo's snowmen are nothing but slush now."
X.FLED      = "Robot Santa hops on his sleigh and flies off."
X.SUMMONED  = "[Quest: Robot Santa] Hoooo Hoooo Hoooo!"
X.DIED      = "You are dead!  You are sent to the Next Dimension."
X.HEAL_TO   = 90    -- % powerlevel to go back to Grinch Piccolo with
X.HEAL_WAIT = 600   -- seconds to rest for it once the vitamins are gone
X.GRINCH_UP = "[RAID: Grinch Piccolo] Noise, noise, NOISE!"
X.DEER = { "Dasher", "Dancer", "Prancer", "Vixen", "Comet", "Cupid", "Donner", "Blitzen", "Rudolph" }
X.ELVES = { { "jingle", "Jingle Twizzlestix" }, { "tinsel", "Tinsel Jollygood" }, { "elfie", "Elfie the Elf" } }
X.LANE = "Santa's Village: Candy Cane Lane"
X.KEYPAD = "buns"
-- Candy Cane Lane from the 2026-12 logs: the room map stitched together (moving north shifts it a row
-- down, west two columns right), each room's exits by x,y from the entrance, and the present's room
X.LANE_MAP = {
  "                o    ",
  "    .           ^    ",
  "  ^ ^ ^ . ^     ^    ",
  "^ . .   .     . .    ",
  "  ^ . ^ ^     .      ",
  "  .       ^ ^ ^ ^ . .",
  "  ^ ^ ^ . .         ^",
  "                    ^",
}
X.LANE_MAP_COL = 8   -- map column of the first character
X.LANE_ROOMS = {
  ["-3,4"] = "s",
  ["-4,3"] = "es",
  ["-3,3"] = "new",
  ["-2,3"] = "ew",
  ["-1,3"] = "esw",
  ["0,3"] = "w",
  ["-4,2"] = "nsw",
  ["-3,2"] = "s",
  ["-1,2"] = "ns",
  ["-4,1"] = "ns",
  ["-3,1"] = "ne",
  ["-2,1"] = "ew",
  ["-1,1"] = "nw",
  ["-4,0"] = "ns",
  ["0,0"] = "es",
  ["-4,-1"] = "ne",
  ["-3,-1"] = "ew",
  ["-2,-1"] = "ew",
  ["-1,-1"] = "ew",
  ["0,-1"] = "nw",
}
X.LANE_PRESENT = "-3,2"
X.KEYPAD_HERE = "A Magical Keypad is affixed to the locked door."
X.STAGES = { "gift", "ticket", "moon", "lookout", "presents", "bulma", "snowmen", "santa", "deer", "corner", "robot", "grinch" }
-- the North Pole's own steps, in order (Santa's house and the deer don't count), and what Bulma, Gohan,
-- Krillin, Vegeta and Goku say to you while each one is on
X.STEP = { moon = 1, lookout = 2, presents = 3, bulma = 3, snowmen = 4, corner = 5, grinch = 6 }
X.SAYS = {
  { "Winter Moon has to go first", "moon" },
  { "He left a snowman lookout on the", "lookout" },
  { "Santa's stolen presents are o", "presents" }, { "Santa's stolen presents: on", "presents" }, { "%d of 3 are", "presents" },
  { "Piccolo's snowmen are ", "snowmen" }, { "Piccolo's snowmen think they", "snowmen" }, { "%d of 4 are", "snowmen" },
  { "found Piccolo in the Stall", "corner" },
  { "Piccolo is sitting on Santa's sack", "grinch" },
}
X.MOON_GONE = "There is nothing left of the Winter Moon to hit."
X.AT_POLE = { moon = true, lookout = true, presents = true, bulma = true, snowmen = true, santa = true, deer = true, corner = true }

local function anyMatch(l, list) for _, p in ipairs(list) do if l:find(p) then return true end end end

-- ---------------------------------------------------------------- the run
local run = {}
X._run = function() return run end
local function setTimer(secs, fn)
  if run.timer then killTimer(run.timer) end
  run.timer = tempTimer(secs, function() run.timer = nil; if run.active then fn() end end)
end
local function stopTimer() if run.timer then killTimer(run.timer); run.timer = nil end end
local function stopList() if run.list then run.list.stop(); run.list = nil end end
local function stopBeat() if run.beat then killTimer(run.beat); run.beat = nil end end
local function stopWalk() if run.walk then run.walk.stop(); run.walk = nil end end
function X._kill() stopTimer(); stopBeat(); stopList(); stopWalk(); run.active = false end

function X.stop(quiet)
  local was = run.active
  stopTimer(); stopBeat(); stopList(); stopWalk()
  run = {}
  if was and not quiet then info("yellow", "Stopped") end
end
local skip
local function fail(msg)
  -- Robot Santa going wrong mustn't cost you Grinch Piccolo
  if run.stage == "robot" then run.rival = nil; return skip(msg .. ": leaving Robot Santa") end
  X.stop(true); info("red", msg .. " - stopped")
end
local function waitFor(what, secs, handler, onTimeout)
  run.wait, run.handler = what, handler
  setTimer(secs, onTimeout or function() fail("Timed out waiting for " .. what) end)
end

-- the stages, in order; each ends with nextStage()
local STAGE = {}
local function pastStep(stage)   -- the North Pole is past this step already
  return run.quest and X.STEP[stage] and X.STEP[stage] < X.STEP[run.quest] or false
end
local function nextStage()
  stopBeat(); stopWalk()
  run.fight, run.room, run.handler, run.retry = nil, nil, nil, nil
  -- took the train for `xmas from <stage>`: on to that stage
  if run.resumeAt and run.stage == "ticket" then
    for i, s in ipairs(X.STAGES) do if s == run.resumeAt then run.at = i - 1 end end
    run.resumeAt = nil
  end
  run.at = run.at + 1
  local from = run.at
  while X.STAGES[run.at] and pastStep(X.STAGES[run.at]) do run.at = run.at + 1 end
  if run.at > from and X.STAGES[from] ~= "bulma" then info("white", "Already done at the North Pole: on to " .. X.STAGES[run.at]) end
  local name = X.STAGES[run.at]
  if not name then
    local santa = run.santaDead
    X.stop(true)
    return info("green", "Christmas done: Grinch Piccolo is beaten" .. (santa and " and Robot Santa too" or ""))
  end
  run.stage = name
  setTimer(0.3, STAGE[name])
end
skip = function(msg) info("yellow", msg); nextStage() end

-- to `planet` through its Zeno Button vortex, then `then_` (pursue there)
local function travel(planet, then_)
  run.retry = function() travel(planet, then_) end
  send("recall"); send("press button")
  for _, d in ipairs(X.ZENO[planet]) do send(d) end
  send("enter vortex")
  waitFor(planet, 20, function(l) if l == X.PORTAL then setTimer(0.3, then_); return true end end,
    function() fail("Didn't get through the " .. planet .. " vortex (no Zeno Button?)") end)
end

-- pursue `who`; arrived(), or lost(line) when there's no trail
local function pursue(who, arrived, lost, secs)
  run.retry = function() pursue(who, arrived, lost, secs) end
  run.room = nil
  send("pursue " .. who)
  waitFor(who, secs or 120, function(l)
    -- whoever is there has spoken and the room is all in by now
    if l:find(X.TRACKED) or l == X.HERE then setTimer(0.2, arrived); return true end
    if l == X.FIGHTING then setTimer(2, function() pursue(who, arrived, lost, secs) end); return true end
    -- jumped by something on the way (a rival we didn't spot): after it dies, pursue again
    if l == X.JUMPED then
      info("yellow", "Attacked on the way to " .. who .. ": after the fight, again")
      waitFor("the fight", 600, function(t)
        if t:find(" is dead!", 1, true) then setTimer(2, function() pursue(who, arrived, lost, secs) end); return true end
      end, function() fail("The fight on the way to " .. who .. " is taking too long") end)
      return true
    end
    if anyMatch(l, X.NO_TRAIL) then
      if lost then lost(l) else fail("Can't find " .. who .. ": " .. l) end
      return true
    end
  end)
end

-- fight `name` (attacked as `kw`) until "<name> is dead!"; the attack goes out again when nothing
-- has happened for a while ([Target: ...] on the prompt says the fight is on). A target that walks off is
-- pursued again; opts.gone(line) when there's no trail (otherwise it stops), opts.stay: it never moves
local function fight(kw, name, done, opts)
  opts = opts or {}
  run.retry = function() fight(kw, name, done, opts) end
  run.fight = { kw = kw, name = name, done = done, opts = opts, seen = now(), chases = opts.chases }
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
local function chase(f)
  f.chases = (f.chases or 0) + 1
  run.fight = nil; stopBeat()
  if f.chases > 10 then return fail(f.name .. " keeps walking off") end
  info("yellow", f.name .. " walked off: after them")
  f.opts.chases = f.chases
  setTimer(0.3, function() pursue(f.kw, function() fight(f.kw, f.name, f.done, f.opts) end, f.opts.gone) end)
end
local function dead(l, name)
  return l:lower():find(name:lower() .. " is dead!", 1, true) == 1
end
-- after a kill: pick up the drops, then on
local function looted(after)
  if S.loot then send("get all") end
  setTimer(0.3, after)
end

-- walk `steps` ({ dir, room }...) all at once (tools/shared/CKMudWalk.lua), then done()
local function walk(steps, done)
  local moves, rooms, tries = {}, {}, 0
  for i, s in ipairs(steps) do moves[i], rooms[i] = s[1], s[2] end
  stopTimer()
  run.wait, run.handler = rooms[#rooms], nil
  run.retry = function() end            -- after a rival the walk goes on by itself
  stopWalk()
  run.walk = CKMudWalk({ moves = moves, rooms = rooms, settle = 0.3, tempTimer = tempTimer, killTimer = killTimer, send = function(c) send(c) end,
    onRoom = function(_, _, good) if good then tries = 0 end end,
    done = function()
      run.walk = nil
      if run.rival then run.retry = done; return end
      done()
    end,
    again = function(why, info)
      local at = steps[info.good + 1]
      if why == "fight" then
        tries = tries + 1
        if tries <= 200 then return 3 end
        return fail("Stuck in a fight on the way to " .. at[2])
      end
      if why == "silent" then return fail("Timed out waiting for " .. at[2]) end
      fail("Couldn't go " .. at[1] .. " towards " .. at[2])
    end })
end

-- ---- Roshi Clause's daily present: once every 24 hours, so only when it's due
local function span(secs)
  local m = math.max(1, math.ceil(secs / 60))
  return m >= 60 and string.format("%dh %02dm", math.floor(m / 60), m % 60) or (m .. " minutes")
end
local function giftLeft() return S.giftAt and (S.giftAt + X.GIFT_EVERY - now()) or 0 end
STAGE.gift = function()
  if not S.gift then run.giftNote = "Roshi Clause's present is off (xmas set gift on)"; return nextStage() end
  local left = giftLeft()
  if left > 0 then
    run.giftNote = "Roshi Clause's present is already collected, the next one in " .. span(left)
    info("white", run.giftNote .. ": looking for a ticket")
    return nextStage()
  end
  info("white", "Roshi Clause's present")
  travel("Earth", function()
    pursue("roshi clause", function()
      send("say yes")
      waitFor("Roshi Clause", 10, function(l)
        if l:find("Roshi Clause gives you", 1, true) then
          S.giftAt = now(); save()
          send("unwrap")
          waitFor("the present", 8, function(t)
            if t:find(X.TICKET, 1, true) then info("green", "Unwrapped: a Ticket to the Polar Express"); nextStage(); return true end
          end, nextStage)
          return true
        end
        local mins = l:match("you still have (%d+) minutes till your eligible again")
        if mins then
          S.giftAt = now() - X.GIFT_EVERY + tonumber(mins) * 60; save()
          run.giftNote = "Roshi Clause already gave you today's present, the next one in " .. span(tonumber(mins) * 60)
          info("yellow", run.giftNote .. ": looking for a ticket")
          nextStage(); return true
        end
      end, nextStage)
    end, function(l)
      run.giftNote = "Couldn't find Roshi Clause (" .. l .. ")"
      skip(run.giftNote .. ": looking for a ticket")
    end)
  end)
end

-- ---- the ticket: in the inventory (or the bag, if set), then the Conductor and the train
local function findTicket(done)
  run.retry = function() findTicket(done) end   -- a rival jumped in: read it again after
  stopTimer()
  run.wait, run.handler = "the inventory", nil
  -- every page of it (tools/shared/CKMudPager.lua). With attacks still queued the answer can take half a
  -- minute, for the list as for the bag: wait for it, late is not the same as no ticket
  run.list = CKMudPager({ cmd = "inventory", tries = 19, tempTimer = tempTimer, killTimer = killTimer, done = function(lines, whole)
    run.list = nil
    local open, found = false, false
    for _, l in ipairs(lines) do
      if l == X.INV_START then open = true
      elseif l:find(X.INV_END, 1, true) then open = false
      elseif open and l:find(X.TICKET, 1, true) then found = true end
    end
    if not found and not whole then
      return fail("The game never showed your inventory (busy with queued commands?): try xmas from ticket again in a moment")
    end
    if found or S.bag == "" then return done(found) end
    send("get polar " .. S.bag)
    waitFor("the " .. S.bag, 45, function(t)
      if t:find("You get " .. X.TICKET, 1, true) then done(true); return true end
    end, function() done(false) end)
  end })
end
local function board()
  send("board")
  waitFor("the train", 15, function(l)
    if l == X.BOARDED then 
      info("green", "On the Polar Express to the North Pole")
      run.handler = nil
      setTimer(2, nextStage)   -- Bulma's welcome says which step it's at
      return true
    end
  end)
end
-- someone else called the train (the Conductor's call goes out to everyone): their North Pole
local function trainAge()
  local age = S.trainAt and (now() - S.trainAt)
  if age and age >= 0 and age <= X.TRAIN_HOUR then return age end
end
local function othersTrain() if not S.trainMine then return trainAge() end end
local function myTrain() return S.trainMine and trainAge() ~= nil end
local function notTheirs(age)
  local left = age and math.max(1, math.floor((3600 - age) / 60 + 0.5))
  fail("Someone else's Polar Express is running" .. (left and (" (about " .. left .. " min left)") or "")
    .. ": not taking their North Pole. Try again once it leaves, or xmas set join on to ride along")
end
local function giveTicket()
  run.giving = true
  send("give polar conductor")
  waitFor("the Conductor", 10, function(l)
    if l:find(X.ABOARD) or l:find("You give " .. X.TICKET .. " to Conductor", 1, true) then run.giving = false; setTimer(0.3, board); return true end
    if l:find("^You don't seem to have") then fail("The Conductor didn't get the ticket: " .. l); return true end
  end)
end
STAGE.ticket = function()
  findTicket(function(found)
    if not found then
      local why = run.giftNote
      if not why then
        local left = giftLeft()
        why = left > 0 and ("Roshi Clause's next present in " .. span(left)) or "Roshi Clause has a present for you (xmas start)"
      end
      return fail("No Ticket to the Polar Express in your inventory" .. (S.bag ~= "" and (" or " .. S.bag) or "") .. ". " .. why)
    end
    local age = othersTrain()
    if age and not S.join then return notTheirs(age) end
    info("white", "To the Conductor in King Cold Square")
    travel("Iceria", function()
      run.trainUp = false
      pursue("conductor", function()
        -- a train is waiting: ours from earlier, or someone else's (unless joining)
        if run.trainUp then
          if myTrain() or S.join then return board() end
          return notTheirs(othersTrain())
        end
        giveTicket()
      end)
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
      if l:find(X.MOON_GONE, 1, true) then info("green", "The Winter Moon is gone already"); nextStage(); return true end
      if anyMatch(l, { "shatters into glowing debris!" }) or l:find(X.MOON_DOWN[2], 1, true) then
        info("green", "The Winter Moon is down"); nextStage(); return true
      end
      if l:find(X.MOON_HIT, 1, true) then run.moonHits = run.moonHits + 1; setTimer(1.5, shoot); return true end
    end, shoot)
  end
  shoot()
end

local toSummit   -- on foot to the Hot Chocolate Summit (below, with the other walks)
-- ---- Piccolo's snowman lookout on the Hot Chocolate Peak
STAGE.lookout = function()
  info("white", "Piccolo's snowman lookout")
  local function onPeak()
    if run.room and run.room.lookout then return fight("lookout", "a snowman lookout", function() nextStage() end, { stay = true }) end
    skip("No snowman lookout on the Hot Chocolate Peak: on to the presents")
  end
  pursue("lookout", function()
    if run.room and run.room.title == X.PEAK then return onPeak() end
    -- another lookout somewhere else (Piccolo's is dead already?): walk up to the Peak and look
    info("yellow", "That lookout isn't on the Hot Chocolate Peak: walking up there")
    toSummit(function()
      send("up")
      waitFor("the Peak", 10, function(l) if l == X.PEAK then setTimer(1, onPeak); return true end end)
    end, function(why) skip("Can't reach the Hot Chocolate Peak (" .. why .. "): on to the presents") end)
  end, function(l) skip("No snowman lookout (" .. l .. "): on to the presents") end)
end

-- ---- the three stolen presents: the Summit (down from the Peak), the Workshop Office, the end of Candy Cane Lane
local function counted(after)
  run.presents = (run.presents or 0) + 1
  info("green", "Present " .. run.presents .. " of 3")
  setTimer(0.3, after); return true
end
local function getPresent(after)
  send("get present")
  waitFor("the present", 5, function(l)
    if l == X.GOT then return counted(after) end
  end, after)
end
-- Candy Cane Lane: look through it, room by room, for the present (the exits name the rooms next door)
local OPP = { north = "south", south = "north", east = "west", west = "east" }
local STEP = { north = { 0, 1 }, south = { 0, -1 }, east = { 1, 0 }, west = { -1, 0 } }
local function search(done)
  local pos, seen, back = { 0, 0 }, { ["0,0"] = true }, {}
  local function key(p) return p[1] .. "," .. p[2] end
  local look
  local function move(dir, backing)
    run.room = nil
    send(dir)
    local arrived = false
    waitFor("Candy Cane Lane", 15, function(l)
      if l == X.LANE and not arrived then
        arrived = true
        local d = STEP[dir]; pos = { pos[1] + d[1], pos[2] + d[2] }
        if not backing then back[#back + 1] = OPP[dir] end
        seen[key(pos)] = true
        setTimer(1, look)   -- in case no prompt shows
        return
      end
      -- the prompt: the room is all in, look straight away
      if arrived and l:find("^%[Time: ") then stopTimer(); look(); return true end
      if l == "Alas, you cannot go that way..." then setTimer(0.3, look); return true end
    end, look)
  end
  look = function()
    local r = run.room or {}
    if r.present then return getPresent(done) end
    for _, dir in ipairs({ "west", "north", "south", "east" }) do
      local d = STEP[dir]
      if (r.exits or {})[dir] == X.LANE and not seen[(pos[1] + d[1]) .. "," .. (pos[2] + d[2])] then return move(dir) end
    end
    local b = table.remove(back)
    if not b then info("yellow", "No present found on Candy Cane Lane"); return done() end
    move(b, true)
  end
  look()
end
-- which lane room is this? match its map against the stitched one
function X.laneRoom(map)
  if type(map) ~= "table" or #map == 0 then return nil end
  local best, bestBad, bestGood, second = nil, math.huge, 0, math.huge
  for k in pairs(X.LANE_ROOMS) do
    local x, y = k:match("^(-?%d+),(-?%d+)$"); x, y = tonumber(x), tonumber(y)
    local good, bad = 0, 0
    for r, row in ipairs(map) do
      local R = X.LANE_MAP[r - 1 - y + 1]
      for c = 1, #row do
        local b = row:byte(c)
        if b > 127 then break end   -- your marker (and other players) aren't plain characters
        local col = (c - 1) + 2 * x - X.LANE_MAP_COL + 1
        local v = (R and col >= 1 and col <= #R) and R:sub(col, col) or " "
        local ch = string.char(b)
        if not (ch == " " and v == " ") then if ch == v then good = good + 1 else bad = bad + 1 end end
      end
    end
    if bad < bestBad or (bad == bestBad and good > bestGood) then second = math.min(second, bestBad); best, bestBad, bestGood = k, bad, good
    else second = math.min(second, bad) end
  end
  if best and bestBad <= 3 and bestGood >= 10 and second - bestBad >= 8 then return best end
end
-- the shortest way from room `from` to the present's
local FULL = { n = "north", s = "south", e = "east", w = "west" }
function X.laneRoute(from)
  if not X.LANE_ROOMS[from] then return nil end
  local prev, q, seen = {}, { from }, { [from] = true }
  while #q > 0 do
    local k = table.remove(q, 1)
    if k == X.LANE_PRESENT then break end
    local x, y = k:match("^(-?%d+),(-?%d+)$"); x, y = tonumber(x), tonumber(y)
    for ch in X.LANE_ROOMS[k]:gmatch(".") do
      local d = STEP[FULL[ch]]
      local n = (x + d[1]) .. "," .. (y + d[2])
      if X.LANE_ROOMS[n] and not seen[n] then seen[n] = true; prev[n] = { k, FULL[ch] }; q[#q + 1] = n end
    end
  end
  if not seen[X.LANE_PRESENT] then return nil end
  local path, k = {}, X.LANE_PRESENT
  while k ~= from do table.insert(path, 1, prev[k][2]); k = prev[k][1] end
  return path
end
local function searchLane(done, at)   -- at: the room when we know it (some clients draw the map differently)
  local here = at or X.laneRoom(run.room and run.room.map)
  local path = here and X.laneRoute(here)
  if not path then return search(done) end
  info("white", "Candy Cane Lane: " .. #path .. " rooms to the present")
  for _, d in ipairs(path) do send(d) end
  send("get present")
  waitFor("the present", 5 + #path * 0.5, function(l)
    if l == X.GOT then return counted(done) end
  end, function() info("yellow", "The present wasn't where the map says: searching the lane"); search(done) end)
end
-- on foot to the room titled `goal`, through rooms titled as in `through`, following their exits
-- (they name the rooms next door) in `order`, back out of dead ends; arrived() or lost(why)
local STEP3 = { north = { 0, 1, 0 }, south = { 0, -1, 0 }, east = { 1, 0, 0 }, west = { -1, 0, 0 }, up = { 0, 0, 1 }, down = { 0, 0, -1 } }
local OPP3 = { north = "south", south = "north", east = "west", west = "east", up = "down", down = "up" }
local function seek(goal, through, order, arrived, lost, most)
  local pos, back, moves = { 0, 0, 0 }, {}, 0
  local function key(p, d) d = d and STEP3[d] or { 0, 0, 0 }; return (p[1] + d[1]) .. "," .. (p[2] + d[2]) .. "," .. (p[3] + d[3]) end
  local seen = { [key(pos)] = true }
  local look
  local function move(dir, backing)
    moves = moves + 1
    if moves > (most or 60) then return lost("no way found in " .. (most or 60) .. " moves") end
    local was = run.room
    run.room = nil
    send(dir)
    local got = false
    waitFor("the next room", 15, function(l)
      if l:find("^Santa's Village: ") and not got then
        got = true
        pos = { pos[1] + STEP3[dir][1], pos[2] + STEP3[dir][2], pos[3] + STEP3[dir][3] }
        if not backing then back[#back + 1] = OPP3[dir] end
        seen[key(pos)] = true
        setTimer(1, look)   -- in case no prompt shows
        return
      end
      if got and l:find("^%[Time: ") then stopTimer(); look(); return true end
      if l == "Alas, you cannot go that way..." then
        -- still in the same room: don't try that way again
        run.room = was; seen[key(pos, dir)] = true
        setTimer(0.3, look); return true
      end
    end, look)
  end
  look = function()
    local r = run.room or {}
    if r.title == goal then return arrived() end
    local ex = r.exits or {}
    for _, dir in ipairs(order) do if ex[dir] == goal then return move(dir) end end
    for _, dir in ipairs(order) do
      if ex[dir] and through[ex[dir]] and not seen[key(pos, dir)] then return move(dir) end
    end
    local b = table.remove(back)
    if not b then return lost("explored every way") end
    move(b, true)
  end
  look()
end
-- walk a known route ("n e2 u": letters, a number repeats), a batch of moves at a time; arrived() when it
-- ends in the room titled `goal`, otherwise lost(why)
local WORD = { n = "north", s = "south", e = "east", w = "west", u = "up", d = "down" }
function X.steps(route)
  local out = {}
  for d, n in route:gmatch("([nsewud])(%d*)") do for _ = 1, tonumber(n) or 1 do out[#out + 1] = WORD[d] end end
  return out
end
local FOLLOW_BATCH = 15   -- moves sent at once
local function follow(route, goal, arrived, lost)
  local steps, i = X.steps(route), 0
  local function batch()
    if i >= #steps then
      if run.room and run.room.title == goal then return arrived() end
      return lost("the usual way ended somewhere else")
    end
    local want = math.min(FOLLOW_BATCH, #steps - i)
    local got, blocked = 0, false   -- answers: a room, or no way
    run.room = nil
    -- jumped on the way: no telling which room we're in
    run.retry = function() lost("attacked on the way") end
    for k = i + 1, i + want do send(steps[k]) end
    i = i + want
    waitFor("the next rooms", 15, function(l)
      if l:find("^Santa's Village: ") then
        got = got + 1
        if got == want then   -- in case no prompt shows
          setTimer(1, function() if blocked then lost("no way through on the usual way") else batch() end end)
        end
      elseif l == "Alas, you cannot go that way..." then
        -- the moves behind it still run: wait for them all before trying another way
        got, blocked = got + 1, true
        if got == want then stopTimer(); lost("no way through on the usual way"); return true end
      elseif got == want and l:find("^%[Time: ") then
        stopTimer()
        if blocked then lost("no way through on the usual way") else batch() end
        return true
      end
    end, function() lost("no answer on the usual way") end)
  end
  batch()
end
-- The North Pole is always the same (stitched from the 2026-11-26 to 2026-12-20 logs). Candy Cane Lane is a
-- floor up: the Snowy Path climbs at its north-west end, past the turn to Reindeer Run.
local FORK = "n e n e2 n5 w3 n u n2 w5"   -- from three east of Gohan (two north, two west of Krillin) to the lane
X.ROUTE = {
  summit  = "w2 u n3 e u e5 u e2 u",      -- from Gohan
  krillin = "w2 n2 " .. FORK,             -- to the lane, from Krillin at the Toy Workshop door
  office  = "s w s w2 n2 " .. FORK,       -- from the Workshop Office
  bulma   = "n4 e3 " .. FORK,             -- from Bulma at the train stop
}
-- backup, when a route doesn't work: follow the exits to Candy Cane Lane
local function toLane(arrived, lost)
  seek(X.LANE, { [X.SNOWY] = true }, { "up", "west", "north", "south", "east", "down" }, arrived, lost, 150)
end
-- to the Hot Chocolate Summit from Gohan, up through Hot Chocolate Central (pursue lookout finds other
-- lookouts once Piccolo's is dead)
toSummit = function(arrived, lost)
  local r = run.room
  if r and r.title == X.SUMMIT then return arrived() end
  local function climb()
    seek(X.SUMMIT, { [X.SNOWY] = true, [X.CENTRAL] = true }, { "up", "west", "north", "east", "south", "down" }, arrived, lost, 150)
  end
  if r and (r.title == X.CENTRAL or r.title == X.PEAK) then return climb() end
  pursue("gohan", function()
    if pastStep(run.stage) then return nextStage() end   -- Gohan says we're further along
    follow(X.ROUTE.summit, X.SUMMIT, arrived, function() pursue("gohan", climb, function(l) lost("can't find Gohan: " .. l) end) end)
  end, function(l) lost("can't find Gohan: " .. l) end)
end
-- the lane's present, walking there from `from` ("office" or "bulma"); if that goes wrong, again from
-- Krillin, then by the exits, and last by tracking the candy
local function laneFetch(done, from)
  local function inLane() searchLane(done, "0,0") end
  local function candy(why)
    info("yellow", "Couldn't walk to Candy Cane Lane (" .. why .. "): tracking the candy there")
    pursue("candy", function()
      if run.room and run.room.title == X.LANE then return searchLane(done) end
      info("yellow", "Couldn't find Candy Cane Lane"); done()
    end, function() info("yellow", "Couldn't find Candy Cane Lane"); done() end)
  end
  local function fromKrillin()
    pursue("krillin", function()
      follow(X.ROUTE.krillin, X.LANE, inLane, function(why)
        info("yellow", "Not at Candy Cane Lane (" .. why .. "): following the exits")
        pursue("krillin", function() toLane(inLane, candy) end, function(l) candy("can't find Krillin: " .. l) end)
      end)
    end, function(l) candy("can't find Krillin: " .. l) end)
  end
  info("white", "Walking to Candy Cane Lane")
  follow(X.ROUTE[from], X.LANE, inLane, function(why)
    info("yellow", "Not at Candy Cane Lane (" .. why .. "): again from Krillin")
    fromKrillin()
  end)
end
STAGE.presents = function()
  info("white", "Santa's stolen presents")
  run.presents = run.presents or 0
  if run.room and run.room.title == X.SUMMIT then
    run.room = nil; send("look")
  else
    -- after the lookout we stand on the Peak; the Summit is just below
    send("down")
  end
  waitFor("the Summit", 10, function(l)
    if l == "Santa's Village: Hot Chocolate Summit" then setTimer(0.3, function() getPresent(function()
      pursue("krillin", function()
        walk({ { "n", "Santa's Village: Toy Workshop" }, { "e", "Santa's Village: Toy Workshop" }, { "n", "Santa's Village: Workshop Office" } }, function()
          getPresent(function() laneFetch(nextStage, "office") end)
        end)
      end)
    end) end); return true end
    if l == "Alas, you cannot go that way..." then
      info("yellow", "Not on the Hot Chocolate Peak: walking to the Summit from Gohan")
      toSummit(function() STAGE.presents() end, function(why) fail("Can't find the Hot Chocolate Summit (" .. why .. ")") end)
      return true
    end
  end)
end

-- ---- back to Bulma at the train stop
-- Bulma counts them: "That is all of them!" or "Thanks! That makes 2 of 3." (the hand line alone says nothing)
local function bulmaSaid(l)
  if l:find(X.ALL_BACK, 1, true) or l:find("[Quest: Bulma] Every last present", 1, true) then return "all" end
  local n = l:match(X.SOME_BACK)
  if n then return "some", tonumber(n) end
end
local function bulmaAnswer(kind, n)
  if kind == "all" then info("green", "Bulma has all of Santa's presents"); return nextStage() end
  run.handler = nil
  run.bulmaTrips = (run.bulmaTrips or 0) + 1
  if run.bulmaTrips > 2 then return fail("Bulma has " .. n .. " of 3 presents: get the rest and `xmas from bulma`") end
  info("yellow", "Bulma has " .. n .. " of 3: the last one's at the far end of Candy Cane Lane")
  setTimer(1, function() laneFetch(STAGE.bulma, "bulma") end)
end
STAGE.bulma = function()
  info("white", "Taking the presents to Bulma")
  run.back = nil
  pursue("bulma", function()
    waitFor("Bulma", 6, function(l)
      local kind, n = bulmaSaid(l)
      if kind then bulmaAnswer(kind, n); return true end
    end, function()
      if pastStep("bulma") then info("green", "Bulma has all of Santa's presents already"); return nextStage() end
      -- nothing to hand in: she took them earlier (we walked past her) and says how many are back
      if run.back and run.back > 0 then return bulmaAnswer(run.back >= 3 and "all" or "some", run.back) end
      fail("Bulma didn't take the presents (" .. (run.presents or 0) .. " of 3 found): get the rest and `xmas from bulma`")
    end)
  end)
end

-- ---- the snowman guards at the Toy Workshop door
STAGE.snowmen = function()
  info("white", "Piccolo's snowman guards at the Toy Workshop")
  run.guards, run.guardsDown = 0, nil
  pursue("krillin", function()
    if pastStep("snowmen") then info("green", "The snowmen are slush already"); return nextStage() end
    run.guards = run.guardsDown or 0   -- "2 of 4 are down"
    local function hit()
      fight("snowman", "a snowman guard", function()
        run.guards = run.guards + 1
        if run.guards >= 4 or run.slush then info("green", "The snowmen are slush"); return nextStage() end
        setTimer(0.3, hit)
      end, { stay = true, handler = function(l) if l:find(X.SLUSH, 1, true) then run.slush = true end end })
    end
    hit()
  end)
end

-- ---- Santa's house: the keypad, the key, the three elves, then Robot Santa in the Big Man's Bedroom
local function robotFirst(after)
  pursue("santa", function()
    fight("santa", "Robot Santa", function() run.santaDead = true; looted(after) end,
      { gone = after, handler = function(l) if l == X.FLED then run.santaFled = true; run.fight = nil; info("green", "Robot Santa flew off to Iceria: he's next once Piccolo is cornered"); stopBeat(); setTimer(0.5, after); return true end end })
  end, function(l) info("yellow", "Can't find Robot Santa (" .. l .. ")"); after() end)
end
STAGE.santa = function()
  if not S.santa then return nextStage() end
  info("white", "Santa's house: the key, the elves, Robot Santa")
  pursue("krillin", function()
    -- the keypad: north, then three east from Krillin at the door (the Workshop Office is north of the 2nd)
    local TW = "Santa's Village: Toy Workshop"
    walk({ { "n", TW }, { "e", TW }, { "e", TW }, { "e", TW } }, function()
      if not (run.room and run.room.keypad) then info("yellow", "No keypad in this room: trying it anyway") end
      send("say " .. X.KEYPAD)
      waitFor("the keypad door", 5, function(l) if l == "The door slides open." then
        walk({ { "n", "Santa's Village: Back Office" } }, function()
          send("get all safe")
          setTimer(0.5, function()
            local i = 0
            local function elf()
              i = i + 1
              local e = X.ELVES[i]
              if not e then
                return robotFirst(nextStage)
              end
              pursue(e[1], function() fight(e[1], e[2], function() looted(elf) end, { gone = elf }) end,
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
      fight(name:lower(), "Mechanoid " .. name, function() looted(deer) end, { gone = deer })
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

-- ---- Robot Santa's last fights on Iceria (his death closes the North Pole, so only once
-- Piccolo is cornered; Grinch Piccolo stays on Earth until he's beaten)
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
  travel("Iceria", hunt)
end

-- ---- Grinch Piccolo in the wilds south of Roshi Island, Earth
STAGE.grinch = function()
  info("white", "Off to Grinch Piccolo on Earth")
  travel("Earth", function()
    pursue("grinch", function()
      fight("grinch", "Grinch Piccolo", function() info("green", "Grinch Piccolo is beaten!"); looted(nextStage) end, { secs = 2700 })
    end, nil, 300)
  end)
end

-- Killed by him: the Afterlife is safe, vitamins work there and so does recall. A senzu first unless it's
-- on cooldown, then the vitamins, until the powerlevel is back up; out of both it rests. Then done()
local function recover(done)
  local out, senzuAt, blind, told, giveUp = {}, 0, 0, false, now() + X.HEAL_WAIT
  local check
  local function pick()
    if not out.senzu and now() >= senzuAt then return "senzu" end
    for piece in S.vitamin:gmatch("[^,]+") do
      local kw = piece:match("^%s*(.-)%s*$")
      if kw ~= "" and not out[kw] then return kw end
    end
  end
  local function swallow(pct)
    local kw = pick()
    if not kw then
      if not pct then return done() end
      if now() >= giveUp then return fail("Out of vitamins and still at " .. pct .. "% powerlevel. Heal up, then `xmas from grinch`") end
      if not told then told = true; info("yellow", "No senzu ready and no vitamins (" .. S.vitamin .. "): resting until " .. X.HEAL_TO .. "%") end
      return setTimer(20, check)
    end
    local function without() out[kw] = true; run.handler = nil; swallow(pct) end
    send("swallow " .. kw)
    waitFor(kw, 4, function(l)
      local mins = l:match("^You can not swallow a senzu bean again for (%d+) minute")
      if mins then senzuAt = now() + tonumber(mins) * 60; run.handler = nil; swallow(pct); return true end
      if l:find("^You don't seem to have") or l:find("^You can only swallow") then without(); return true end
      if l:find("^You swallow ") or l:find("^You pluck the bean ") or l:find("^You feel healthier after eating") then
        if kw == "senzu" then senzuAt = now() + 300 end
        run.handler = nil; setTimer(1.5, check); return true
      end
    end, without)
  end
  local function judge(pct)
    run.handler = nil
    if not pct then blind = blind + 1 end   -- no % to read (own prompt, no MSDP): three swallows and go
    if (pct and pct >= X.HEAL_TO) or blind > 3 then return done() end
    swallow(pct)
  end
  -- the prompt after a swallow still shows the % from before it, so look and read the next one
  check = function()
    run.retry = check
    send("look")
    waitFor("your powerlevel", 4, function(l)
      local pct = l:match("^%[Pl: [%d,]+ (%d+)%%")
      if pct then judge(tonumber(pct)); return true end
    end, function()
      local m = rawget(_G, "msdp")
      local c, x = tonumber(type(m) == "table" and m.POWERLEVEL), tonumber(type(m) == "table" and m.POWERLEVEL_MAX)
      judge(c and x and x > 0 and math.floor(c / x * 100) or nil)
    end)
  end
  check()
end
local function died()
  stopTimer(); stopBeat(); stopList(); stopWalk()
  run.fight, run.rival, run.handler, run.retry = nil, nil, nil, nil
  run.deaths = (run.deaths or 0) + 1
  if run.deaths > S.deaths then return fail("Killed at Grinch Piccolo" .. (S.deaths > 0 and (" " .. run.deaths .. " times") or "")) end
  info("yellow", "You died (" .. run.deaths .. " of " .. S.deaths .. " comebacks): healing up, then back to Grinch Piccolo")
  -- a moment for your own triggers to transform and buff again
  setTimer(10, function() recover(STAGE.grinch) end)
end

-- no stage named: already at the North Pole, ask Bulma (then Gohan) which step it's at and go on from there
function X.resume()
  local function on() run.at = 2; nextStage() end   -- from the moon, past whatever is done
  local function ask(who, after) pursue(who, function() if run.quest then on() else after() end end, after, 60) end
  run.room = nil
  send("look")
  waitFor("a look around", 5, function(l)
    if l:find("^Santa's Village: ") then
      run.handler = nil
      info("white", "At the North Pole already: asking Bulma how far it is")
      setTimer(1, function() ask("bulma", function() ask("gohan", on) end) end); return true
    end
    if l:find("^Status:%s") then nextStage(); return true end
  end, nextStage)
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
  if not from then return X.resume() end
  if not X.AT_POLE[from] then return nextStage() end
  -- these stages are at the North Pole: elsewhere, take the Polar Express first
  run.room = nil
  send("look")
  waitFor("a look around", 5, function(l)
    if l:find("^Santa's Village: ") then nextStage(); return true end
    if l:find("^Status:%s") then
      info("white", "Not at the North Pole: the Polar Express first, then " .. from)
      run.resumeAt = from
      for i, s in ipairs(X.STAGES) do if s == "ticket" then run.at = i - 1 end end
      nextStage(); return true
    end
  end, nextStage)
end

-- A rival jumps you: fight back, then pick up where it was
function X.rival(name)
  if run.rival then return end
  run.rival = { name = name, fight = run.fight }
  run.fight = nil
  stopTimer(); stopBeat(); stopList()
  info("yellow", "Rival: " .. name .. " - fighting back")
  send(S.attack .. " " .. name:match("^(%S+)"):lower())
  run.wait, run.handler = name .. " to die", nil
  setTimer(600, function() fail("The fight with " .. name .. " is taking too long") end)
end

-- ---------------------------------------------------------------- every line
local DIRS = { North = "north", South = "south", East = "east", West = "west", Up = "up", Down = "down" }
local function trainWatch(l)
  if l:find(X.ABOARD) then
    S.trainAt, S.trainMine = now(), run.giving == true; save()
  elseif S.trainAt and (l:find(X.TRAIN_END[1]) or l:find(X.TRAIN_END[2])) then
    S.trainAt, S.trainMine = nil, nil; save()
  end
end
function X.line(l)
  if type(l) ~= "string" then return end
  -- today's present, collected by hand too: no trip to Roshi Clause for nothing
  if l:find(X.GIFT_GOT) then S.giftAt = now(); save() end
  -- the Conductor's calls reach everyone: keep track even between runs
  if l:find("^%[Quest: Conductor%]") then trainWatch(l) end
  if not run.active then return end
  -- Bulma (or Gohan) counting: "... Get them and bring them to me. 2 of 3 are back.'"
  local back = l:match("(%d) of 3")
  if back then run.back = tonumber(back) end
  local down = l:match("(%d) of 4 are")
  if down then run.guardsDown = tonumber(down) end
  -- which step the North Pole is at ([Quest: ...] lines go out to everyone, for any train)
  if l:sub(1, 1) ~= "[" then
    for _, q in ipairs(X.SAYS) do 
      if l:find(q[1]) then   -- it only ever goes forward
        if not run.quest or X.STEP[q[2]] > X.STEP[run.quest] then run.quest = q[2] end
        break
      end
    end
  end
  -- the room: title, exits, what's in it
  if l:find("^Santa's Village: ") then run.room = { title = l, exits = {}, map = {} }; run.exitsOpen = false; run.mapAt = 0
  elseif run.room and run.mapAt and run.mapAt < 2 and l:find("^o%-%-%-") then run.mapAt = run.mapAt + 1
  elseif run.room and run.mapAt == 1 then table.insert(run.room.map, l)
  elseif l == "Obvious exits:" then run.exitsOpen = run.room ~= nil
  elseif run.exitsOpen then
    local d, to = l:match("^(%a+)%s+%-%s+(.+)$")
    if d and DIRS[d] then run.room.exits[DIRS[d]] = to else run.exitsOpen = false end
  end
  if l == X.PRESENT and run.room then run.room.present = true end
  if run.room and l:find("^A snowman lookout stands watch") then run.room.lookout = true end
  if l == X.KEYPAD_HERE and run.room then run.room.keypad = true end
  if l == X.TRAIN_UP then run.trainUp = true end
  if l:find("^%[Target: ") and run.fight then run.fight.seen = now() end
  if run.walk then run.walk.line(l); if not run.active then return end end

  if l == X.DIED and run.stage == "grinch" then return died() end
  local rival = l:match("^(.-) flies out of nowhere and attacks you!")
    or l:match("^The sky splits open as (.-) crashes down upon you")
  if rival then return X.rival(rival) end
  if run.rival then
    if dead(l, run.rival.name) then
      run.rival = nil
      info("green", "Rival down")
      setTimer(2, function() if run.retry then run.retry() end end)
    end
    return
  end
  -- Bulma takes them as you arrive, often before the "tracked down" line: catch that too
  if run.stage == "bulma" then
    local kind, n = bulmaSaid(l)
    if kind then return bulmaAnswer(kind, n) end
  end
  if run.fight then
    local f = run.fight
    if f.opts.handler and f.opts.handler(l) then return end
    if dead(l, f.name) then run.fight = nil; stopBeat(); stopTimer(); return f.done() end
    if l == X.WALKED and not f.opts.stay then return chase(f) end
    return
  end
  if run.list then run.list.line(l) end
  if run.handler and run.handler(l) then return end
end

-- ---------------------------------------------------------------- `xmas` alias
local function onoff(v) return v and "on" or "off" end
function X.help()
  cecho("\n<cyan>Christmas: Roshi Clause, the Polar Express, the North Pole and Grinch Piccolo (xmas):\n")
  local rows = {
    { "xmas start", "The whole event: gift, train, North Pole, Robot Santa, then Grinch Piccolo (at the North Pole: on from where it is)" },
    { "xmas from <stage>", table.concat(X.STAGES, ", ") },
    { "xmas set attack <cmd>", "Attack (now: " .. S.attack .. ")" },
    { "xmas set moon <cmd>", "Any ki attack at the Winter Moon (now: " .. S.moon .. ")" },
    { "xmas set bag <container>", "Where the Polar Express ticket is (now: " .. (S.bag ~= "" and S.bag or "carried") .. ")" },
    { "xmas set gift on|off", "Roshi Clause's daily present first, when 24 hours have passed (now: " .. onoff(S.gift) .. (giftLeft() > 0 and (", next in " .. span(giftLeft())) or "") .. ")" },
    { "xmas set santa on|off", "Santa's house, the elves and Robot Santa (now: " .. onoff(S.santa) .. ")" },
    { "xmas set deer on|off", "The nine mechanoid reindeer (now: " .. onoff(S.deer) .. ")" },
    { "xmas set join on|off", "Board a Polar Express someone else called (now: " .. onoff(S.join) .. ")" },
    { "xmas set loot on|off", "get all after each boss (now: " .. onoff(S.loot) .. ")" },
    { "xmas set deaths <n>", "Killed by Grinch Piccolo: heal and go back this many times, 0 stops (now: " .. S.deaths .. ")" },
    { "xmas set vitamin <kw,...>", "What to swallow for that after a senzu, best first (now: " .. S.vitamin .. ")" },
    { "xmas stop", "Stop" },
    { "xmas update", "Update ChristmasQuest to the latest release" },
  }
  for _, h in ipairs(rows) do cecho(string.format("  <yellow>%-27s<white>%s\n", h[1], h[2])) end
end

function X.setting(k, v)
  if X.DEFAULTS[k] == nil then return info("red", "No setting '" .. tostring(k) .. "'. Type xmas help") end
  if type(X.DEFAULTS[k]) == "boolean" then
    if v ~= "on" and v ~= "off" then return info("red", "xmas set " .. k .. " on|off") end
    S[k] = v == "on"
  elseif type(X.DEFAULTS[k]) == "number" then
    if not (v and v:find("^%d+$")) then return info("red", "xmas set " .. k .. " <number>") end
    S[k] = tonumber(v)
  else
    if not v then return info("red", "xmas set " .. k .. " <value>") end
    S[k] = (k == "bag" and (v == "off" or v == "none")) and "" or v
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
