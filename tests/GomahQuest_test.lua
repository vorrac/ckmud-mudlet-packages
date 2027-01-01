-- GomahQuest: Glorio's quest against King Gomah. Run from the repo root: lua tests/GomahQuest_test.lua
-- A model of the Third Demon Realm: the package's own map (plus the Hatch Road, Kadan Castle and the
-- Abandoned Village), what stands in each room, and the lines Glorio, Neva and the rest say in
-- Vorricer's 10-26 December 2026 logs.
local now, id, timers, inbox, sent = 0, 0, {}, {}, {}
local respond
local handlers = {}
function send(c) c = c:gsub("^de ", "kill "); sent[#sent + 1] = c; if respond then respond(c) end end
function cecho(s) LOG = (LOG or "") .. s end
function tempTimer(d, f) id = id + 1; timers[id] = { at = now + d, f = f }; return id end
function killTimer(i) if i then timers[i] = nil end end
function registerAnonymousEventHandler(ev, fn) handlers[ev] = fn; return 1 end
MSDP = { Player = { name = "Tester" } }
local function say(l) inbox[#inbox + 1] = l end
local function pump() while #inbox > 0 do gomah.line(table.remove(inbox, 1)) end end
-- every room the game shows: its name, then "Status:" (the package reads the name from there)
local function setRoom(where, name)
  say(name)
  say("Status:  Safe")
end
local function run(secs)
  pump()
  for _ = 1, secs * 2 do
    now = now + 0.5
    local due = {}
    for i, t in pairs(timers) do if t.at <= now then due[#due + 1] = i end end
    table.sort(due)
    for _, i in ipairs(due) do local t = timers[i]; if t then timers[i] = nil; t.f(); pump() end end
  end
end
local function ok(c, what) assert(c, what); print("OK  " .. what) end
-- this character's saved progress, whatever name it is kept under (the phone clients have none)
local function saved() local _, p = next(gomah.progress); return p or {} end
local function save1(p) gomah.progress = setmetatable({}, { __index = function(t, k) rawset(t, k, p); return p end }) end
local function sentHas(s) for _, c in ipairs(sent) do if c == s then return true end end end
local function count(s) local n = 0 for _, c in ipairs(sent) do if c == s then n = n + 1 end end return n end
dofile("tools/shared/CKMudPager.lua")
dofile("tools/shared/CKMudWalk.lua")
dofile("packages/GomahQuest/src/GomahQuest.lua")
-- how many moves went out without a line from the game in between
local inARow, together = 0, 0
do
  local send0, line0 = send, gomah.line
  function send(c)
    inARow = (#c == 1 or c == "north" or c == "south" or c == "east" or c == "west" or c == "up" or c == "down") and inARow + 1 or 0
    together = math.max(together, inARow)
    return send0(c)
  end
  function gomah.line(l) inARow = 0; return line0(l) end
end
local G = gomah
local MAP = G.MAP
ok(G.attack == "kill", "default attack is kill"); G.attack = "de"   -- the model answers `de <target>`

-- ---------------------------------------------------------------- the map
for idx, r in pairs(MAP) do
  for d, to in pairs(r.exits) do assert(MAP[to], idx .. " " .. d .. " leads to " .. to .. ", not on the map") end
end
ok(true, "every exit leads to a room on the map")
local BACK = { n = "s", s = "n", e = "w", w = "e", u = "d", d = "u" }
for idx, r in pairs(MAP) do
  for d, to in pairs(r.exits) do
    assert(MAP[to].exits[BACK[d]] == idx, idx .. " " .. d .. " -> " .. to .. " has no way back")
  end
end
ok(true, "every exit has its way back")
local function walk(from, to)
  local out = {}
  for _, s in ipairs(G.path(from, to) or {}) do out[#out + 1] = s[1] end
  return table.concat(out, " ")
end
ok(#G.path("Glorio's Corner", "Neva's Door") == 6, "Glorio to Neva's Door: six rooms, as walked on 10 December")
ok(walk("Neva's Door", "Ambush Rocks"):gsub(" ", ""):len() == 10, "Neva's Door to the Ambush Rocks: ten rooms")
ok(walk("hall:0,0", "hall:0,3") == "n n n", "the gate to the Hall of Mirrors: n n n, as walked on 12 December")
ok(walk("hall:0,0", "hall:5,0") == "e e e e e", "the gate to the Royal Forge: e e e e e, as walked")
ok(#G.path("hall:0,0", "Lab Door") == 5, "the gate to the lab door: five rooms (n n w w w, as walked)")
ok(walk("wing:0,0", "wing:0,5") == "n n n n n", "the throne wing landing to the Throne Room Approach: n n n n n")
ok(walk("wing:0,1", "wing:-1,2") == "n w", "Statue Walk to the Painter's Corner")
ok(walk("wing:0,0", "wing:2,0") == "e e", "the landing to the King's Snack Pantry: e e, as walked")
ok(G.locate ~= nil, "locate")

-- ---------------------------------------------------------------- the model
local W
local ROAD = { "Hatch Road Marker", "Hatch Road", "Hatch Road", "Hatch Road Marker", "Hatch Road", "Hatch Road" }
local LONG = { north = "n", south = "s", east = "e", west = "w", up = "u", down = "d" }
local KEYS = { thief = "a demon thief", kuu = "Majin Kuu", tamagami = "Tamagami Number Three", captain = "a Gendarmerie captain",
  patrol = "a Gendarmerie patrol", guard = "a palace guard", duu = "Majin Duu", arinsu = "Dr. Arinsu",
  warden = "the Honour Warden", degesu = "Degesu", gomah = "King Gomah", enforcer = "Gendarmerie Enforcer" }
local function name(at)
  if MAP[at] then return MAP[at].name end
  if at:find("^tail:%d") then return "Sir Warp's Tail" elseif at:find("^tail:") then return "Wormhole" end
  return at:match("^[^:]+:(.*)$") or at
end
local function mobs(at) W.mobs[at] = W.mobs[at] or {}; return W.mobs[at] end
local function enter(at)
  W.at = at
  local r = MAP[at]
  if at == "Boarded Doors" and W.specsOut then say("Neva's spectacles lie here, one lens cracked. They will not last long out here.") end
  if at == "Ambush Rocks" and (mobs(at)["Majin Kuu"] or 0) > 0 then say("Majin Kuu springs out from behind a rock, cackling!") end
  if at == "Neva's Hideout" then
    local s = W.neva
    if s == "ball" then
      say("Neva says, 'Ahh, my spectacles! Now I can see you. Hm. Glorio said you were taller.'")
      say("Neva says, 'Tamagami guards the Three-Star Ball in Kadan Castle. Bring it here and say 'ball'.'")
    elseif s == "kuu" and W.kuuDead then
      W.neva = "sift"
      say("Neva says, 'Kuu's membrane! Good, good. Now nobody is watching.'")
      say("Neva says, 'Gomah smashed the old seal into three fragments and threw them in the rubble. 'sift' in the back street rubble, the slum ruins and the badlands crater, then bring all three here and say 'forge'.'")
    elseif s == "kuu" then say("Neva says, 'Kuu is at the Ambush Rocks in the badlands. Bring me proof.'")
    elseif s == "sift" and W.pieces >= 3 then say("Neva says, 'All three pieces! Say 'forge' and I will get the anvil.'")
    elseif s == "done" then say("Neva says, 'Gomah? That brat. He calls me smelly. I bathed. Recently. Relatively.'") end
  end
  if at == "wing:-1,2" then say("a trembling court painter says, 'Psst. You are after the King's door, yes? I hid part of the old key inside a portrait, where he would never look.'") end
  if at == "Arinsu's Lab" and (mobs(at)["Dr. Arinsu"] or 0) > 0 then
    say("Dr. Arinsu says, 'Ah, Glorio's little errand runner. You want something from me. Say 'deal' and we can discuss terms.'")
  end
  setRoom(at, name(at))
end
local function glorioGreets()
  local g = W.glorio
  if g == "thieves" then
    if W.thieves >= 5 then
      W.glorio = "neva"
      say("Glorio says, 'Five thieves! The whole market is talking about you now. Here are 100,000,000 zenni and 1,000 tokens.'")
      say("Glorio says, 'He hides in the slums south of the market. Find the door that smells the worst and 'knock'. He is grumpy, so be patient with him.'")
    else say("Glorio says, '" .. W.thieves .. " of 5 thieves so far. They lurk in the back streets east of the market.'") end
  elseif g == "neva" then
    if not W.metNeva and not W.seal then
      say("Glorio says, 'Neva hides in the slums south of the market. Find the door that smells the worst and")
      say("'knock'.'")
    elseif W.seal then
      W.glorio = "conduits"
      say("Glorio says, 'A palace seal! The old Namekian still has it in him. Here are 170,000,000 zenni and 1,700 tokens.'")
      say("Glorio says, 'Take the seal to the palace hatch at the end of the hatch road, north of the market, and use 'unseal hatch'.'")
    else say("Glorio says, 'Neva is handling you now. Go and see him in the slums.'") end
  elseif g == "conduits" then
    if W.smashed >= 3 then
      W.glorio = "duu"
      say("Glorio says, 'All three conduits! I felt the Third Eye flinch from down here. Here are 290,000,000 zenni and 2,900 tokens.'")
      say("Glorio says, 'Now Arinsu. Her lab is in the castle's west wing, and Majin Duu sits in front of the door. Move Duu, then walk in and finish her.'")
    end
  elseif g == "duu" then
    if W.carry["Arinsu's lab keycard"] then
      W.glorio = "key"
      say("Glorio says, 'Arinsu's keycard! She will be sending me bills from her hospital bed. Here are 500,000,000 zenni and 5,000 tokens.'")
      say("Glorio says, 'Only Degesu stands between you and the King now. He guards the throne room doors and will not let anyone past while he breathes.'")
    end
  elseif g == "key" then
    if W.kingDead and not W.paid then
      W.paid = true
      return say("Glorio says, 'A piece of the King's own cape! He fled through a warp to another Demon Realm, and his")
    elseif W.paid then return say("Glorio says, 'The throne is empty, for now. Gomah is cowering in another Demon Realm. He will be ") end
    if not W.keyWhole then say("Glorio says, 'Still no key? Walk the gallery and keep your ears open. The servants and guards gossip about everything.'") end
    say("Glorio says, 'Degesu guards the throne room doors. Beat him, then go straight on to the King.'")
  end
end
local function dies(n)
  local m = mobs(W.at)
  m[n] = m[n] - 1
  if n == "a demon thief" then
    W.thieves = W.thieves + 1
    -- the game: "N of 5 thieves beaten." for 1-4, then "Five thieves! ..." on the fifth
    if W.thieves < 5 then say(W.thieves .. " of 5 thieves beaten.")
    elseif W.thieves == 5 then say("Five thieves! Return to Glorio and say progress.") end
  end
  if n == "Majin Kuu" then W.kuuDead = true; say("Anyone sent here after Kuu has proof now. Take it to Neva.") end
  if n == "Majin Duu" then W.duuDown = true; say("Majin Duu mutters, 'Duu... never got... chocolate.'"); say("Duu is down and the lab door is open. Arinsu is inside!") end
  if n == "Dr. Arinsu" then W.carry["Arinsu's lab keycard"] = true; say("You receive Arinsu's lab keycard.") end
  if n == "the Honour Warden" then W.wardenDead = true end
  if n == "Tamagami Number Three" then W.floorBall = true end
  say(n .. " is dead!  R.I.P.")
  if n == "the Honour Warden" then say("a collared demon prisoner rattles his chains weakly and croaks: Please... 'unchain prisoner'... I have something for you...") end
  if n == "a palace guard" and not W.carry.visor then W.carry.visor = true; say("You get a palace guard visor from the corpse of a palace guard.") end
  if n == "King Gomah" then W.kingDead = true; W.loot = true; mobs(W.at)["Gendarmerie Enforcer"] = 2 end
  if n == "Degesu" then W.loot = true end
end
local function move(d)
  local at = W.at
  if W.road then
    local i = W.road.i + (d == "n" and 1 or -1)
    if d ~= "n" and d ~= "s" then return say("Alas, you cannot go that way...") end
    if i > #ROAD then W.road = nil; return enter("Palace Hatch") end
    if i < 1 then W.road = nil; return enter("Rust Market Gate") end
    W.road.i = i
    W.at = "road"
    return setRoom("road" .. i, ROAD[i])
  end
  if (at == "Rust Market Gate" and d == "n") or (at == "Palace Hatch" and d == "s") then
    W.road = { dir = d, i = at == "Palace Hatch" and #ROAD or 1 }
    W.at = "road"
    return setRoom("road" .. W.road.i, ROAD[W.road.i])
  end
  if at:find("^kadan:") then
    if at == "kadan:Kadan Castle: Throne Chamber" and d == "n" then return enter("kadan:Kadan Castle: Village Entrance") end
    if at == "kadan:Kadan Castle: Village Entrance" and d == "s" then return enter("kadan:Kadan Castle: Throne Chamber") end
    return say("Alas, you cannot go that way...")
  end
  if at:find("^av") then
    local i = tonumber(at:match("%d+"))
    if G.TO_TAMAGAMI[i + 1] == d then return enter("av" .. (i + 1)) end
    if G.FROM_TAMAGAMI[#G.TO_TAMAGAMI - i + 1] == d then return enter("av" .. (i - 1)) end
    return say("Alas, you cannot go that way...")
  end
  if W.fighting then return say("No way!  You're fighting for your life!") end
  local to = MAP[at] and MAP[at].exits[d]
  if not to then return say("Alas, you cannot go that way...") end
  if at == "Neva's Door" and to == "Neva's Hideout" and not W.doorOpen then return say("The door is shut tight and smells of old socks. Try 'knock'.") end
  if at == "Palace Hatch" and d == "u" and not W.hatchOpen then return say("Alas, you cannot go that way...") end
  if at == "Lab Door" and d == "w" and not W.duuDown then return say("Alas, you cannot go that way...") end
  if at == "wing:0,5" and d == "n" and not W.keyWhole then
    return say("A wall of crimson ki blocks the way north. A golden lock glows in the middle of it, shaped like the King's face.")
  end
  enter(to)
end
local function reset(opts)
  opts = opts or {}
  W = {
    glorio = opts.glorio or "thieves", thieves = opts.thieves or 0, neva = opts.neva or "specs", pieces = 0,
    carry = opts.carry or {}, mobs = {}, smashed = 0, conduits = {}, cakes = 0, specsOut = true, sifted = {},
    tokens = 100000,
  }
  for k, v in pairs(opts) do if W[k] == nil then W[k] = v end end
  for _, r in ipairs({ "Rag Market", "Thieves Corner", "Crooked Alley", "Shuttered Lane", "Dead End Alley" }) do
    mobs(r)["a demon thief"] = 2   -- they come back: more than five out there
  end
  mobs("Ambush Rocks")["Majin Kuu"] = 1
  mobs("av6")["Tamagami Number Three"] = 1
  mobs("Palace Hatch")["a palace guard"] = 3
  mobs("hall:0,3")["a Gendarmerie captain"] = 3
  mobs("Lab Door")["Majin Duu"] = 1
  mobs("Arinsu's Lab")["Dr. Arinsu"] = 1
  mobs("wing:-2,1")["the Honour Warden"] = 1
  mobs("wing:0,6")["Degesu"] = 1
  mobs("wing:0,7")["King Gomah"] = 1
  W.conduitAt = { ["hall:0,3"] = true, ["hall:4,1"] = true, ["hall:5,4"] = true }
  enter(opts.start or "Lantern Stalls")
  pump()
end
respond = function(c)
  if W.at:find("^tail:") then
    if c == "south" then return enter(W.at == "tail:0" and "tail:1" or "tail:2") end
    if c == "west" then return enter(W.at == "tail:2" and "tail:third" or "tail:other") end
    if c == "enter" and W.at == "tail:third" then
      if W.barred then return say("You have not been authorized by Sir Warp to enter here.") end
      say("You step through the portal."); return enter("Warp Landing")
    end
  end
  local d = LONG[c] or (c:match("^[nsewud]$") and c)
  if d then return move(d) end
  if c == "look" then
    say(name(W.at)); say("Status:  Safe")
    for n, k in pairs(mobs(W.at)) do if k > 0 then say((k > 1 and ("[" .. k .. "] ") or "") .. n .. " is standing here.") end end
    if W.at == "wing:-2,1" then say("a collared demon prisoner hangs from the wall in a glowing collar, looking very sick.") end
    return
  end
  if c == "inventory" then
    say("You are carrying in your Inventory:")
    for k in pairs(W.carry) do say(k) end
    say("To see additional inventory use:")
    return
  end
  -- suppress: the first try fails now and then, like the game
  if c == "suppress 1" then
    W.suppTries = (W.suppTries or 0) + 1
    if W.suppTries == 1 then return say("You attempt to suppress your powerlevel, but fail to do so.") end
    W.suppressed = true
    return say("You suppress your powerlevel to 1.")
  end
  if c == "suppress" then
    if W.suppressed then W.suppressed = false; return say("You stop suppressing your powerlevel.") end
    W.suppressed = true
    return say("You suppress your powerlevel to 1.")
  end
  -- the ways into the realm: the Pride of King Kadan, or Duu's Golden Wrapper and Sir Warp's wormholes
  if c == "touch pride" then
    if not W.pride then return say("You do not see that here.") end
    say("You touch Pride of King Kadan and get sucked into a portal, eventually reappearing in Kadan Castle.")
    return enter("kadan:Kadan Castle: Gatehouse")
  end
  if c == "use wrapper" then
    if not W.wrapper then return say("You do not have that item.") end
    say("You use Duu's Golden Wrapper and suddenly vanish!"); return enter("tail:0")
  end
  local who = c:match("^pursue (%a+)$")
  if who then
    if W.at:find("^far:") then
      -- another Glorio, on Kami's Lookout
      if who == "glorio" then enter("far:lookout"); return say("You have successfully tracked down Glorio!") end
      return say("You can't seem to sense " .. who .. "'s ki from here.")
    end
    say("You begin tracking " .. who .. "'s ki...")
    -- Juggernaut in Kadan Castle's Hollow Emberway jumps anyone passing at full power
    local inK = W.at:find("^kadan:") or W.at:find("^av")
    if (who == "kadan" or inK) and who ~= "king" and not W.suppressed then
      W.juggernaut = (W.juggernaut or 0) + 1
      say("[BOSS] A Juggernaut pounds the earth with each step, chains wrapped around his fists.")
      return say("You are attacked and lose the trail!")
    end
    if who == "glorio" then
      if W.at == "Glorio's Corner" then say("You're already in the same room!!"); return glorioGreets() end
      glorioGreets()
      enter("Glorio's Corner")
      return say("You have successfully tracked down Glorio!")
    end
    if who == "kadan" then enter("kadan:Kadan Castle: Inner Grounds"); return say("You have successfully tracked down Kadan Noblewoman!") end
    if who == "king" then
      W.kingTries = (W.kingTries or 0) + 1
      if W.kingTries == 1 then
        enter("kadan:Kadan Castle: Royal Hall")
        return say("You are mysteriously transported elsewhere. You lose the trail.")
      end
      enter("kadan:Kadan Castle: Throne Chamber")
      return say("You have successfully tracked down King Kadan!")
    end
    if who == "degesu" and (mobs("wing:0,6")["Degesu"] or 0) > 0 and W.keyWhole then
      enter("wing:0,6"); return say("You have successfully tracked down Degesu!")
    end
    return say("You sense no ki.")
  end
  local key = c:match("^kill (%a+)$")
  if key then
    if W.suppressed then W.foughtSuppressed = true end
    local n = KEYS[key]
    if not n or (mobs(W.at)[n] or 0) < 1 then return say("They aren't here.") end
    if n == "King Gomah" then W.vitAtKing = BossHelpers and BossHelpers.vitAt end
    if n == "Degesu" then W.vitAtDegesu = BossHelpers and BossHelpers.vitAt end
    if n == "King Gomah" then say("A Magic Collar SNAPS shut around your neck! Type struggle to break free!") end
    return dies(n)
  end
  if c == "kill prisoner" then W.prisonerKilled = true; return end
  if c == "get all" then if W.loot then W.loot = nil; W.looted = (W.looted or 0) + 1 end return end
  if c == "powerup" then
    W.powerTries = (W.powerTries or 0) + 1
    if W.powerTries == 1 then return say("You seem to accomplish nothing but alot of screaming.") end
    W.powered = (W.powered or 0) + 1; W.poweredAt = name(W.at)
    return say("You begin screaming, and your aura expands as you power up.")
  end
  if c == "struggle" then W.struggled = true; return end
  if c == "knock" then
    if W.carry["Neva's spectacles"] then
      W.carry["Neva's spectacles"] = nil; W.doorOpen = true; W.neva = "ball"; W.metNeva = true
      return say("You knock and slip the spectacles through the letter slot. A happy grunt, a lock clicks, and the door creaks open to the east.")
    end
    return say("Neva shouts through the door: Glorio? Hah! I open this door for nobody I cannot SEE, and I cannot see a thing. My spectacles fell out the window somewhere in the slums. Find them and knock again. Hurry, the rats eat everything.")
  end
  if c == "get spectacles" then
    if W.at == "Boarded Doors" and W.specsOut then W.specsOut = false; W.carry["Neva's spectacles"] = true; return say("You get Neva's spectacles.") end
    return say("You do not see that here.")
  end
  if c == "enter tunnel" and W.at == "kadan:Kadan Castle: Village Entrance" then say("You step through the portal."); return enter("av0") end
  if c == "enter" and W.at == "av0" then say("You step through the portal."); return enter("kadan:Kadan Castle: Village Entrance") end
  if c == "get drago" and W.floorBall then W.floorBall = nil; W.carry["Three Star Dragonball"] = true; return say("You get Three Star Dragonball.") end
  if c == "say ball" then
    say("You say, 'ball'")
    if W.at == "Neva's Hideout" and W.carry["Three Star Dragonball"] then
      W.carry["Three Star Dragonball"] = nil; W.neva = "kuu"
      say("Neva says, 'Hmm, yes, yes. The spark is still in it. I will keep the ball, the seal will need it.'")
      say("Neva says, 'One problem first. Arinsu's pet, Majin Kuu, has been spying on my door. He lurks at the Ambush Rocks in the badlands west of here. Deal with him and bring me proof, or he will steal the seal the moment I make it.'")
    end
    return
  end
  if c == "sift" then
    local site = ({ ["Slum Ruins"] = 1, ["Badlands Crater"] = 1, ["Back Street Rubble"] = 1 })[W.at]
    if site and not W.sifted[W.at] then W.sifted[W.at] = true; W.pieces = W.pieces + 1; return say("You dig through the rubble and find a piece of the palace seal!") end
    return say("You dig around but find nothing.")
  end
  if c == "say forge" then
    say("You say, 'forge'")
    if W.at == "Neva's Hideout" and W.pieces >= 3 then
      W.seal, W.neva = true, "done"
      say("Neva shuffles to a soot black anvil and lays the three fragments side by side, muttering.")
      say("The pieces glow, crawl together and fuse with a sharp CRACK into a single seal bearing the King's mark!")
      say("Neva says, 'There. The King's own mark. Do not drop it in the bath. Show Glorio, he will know where it goes.'")
    end
    return
  end
  if c == "unseal hatch" then
    if W.at == "Palace Hatch" and W.seal and not W.hatchOpen then
      W.hatchOpen = true
      return say("You press the seal to the hatch. The King's mark flares, the seal melts into the metal, and the hatch grinds open above you!")
    end
    return say("Nothing happens.")
  end
  if c == "smash conduit" then
    if W.conduitAt[W.at] then
      W.conduitAt[W.at] = nil; W.smashed = W.smashed + 1
      say("You smash the conduit apart! Red light sprays across the room and fades.")
      say("The alarm sounds! A Gendarmerie captain and two patrols charge in!")
      local m = mobs(W.at)
      m["a Gendarmerie captain"] = (m["a Gendarmerie captain"] or 0) + 1
      m["a Gendarmerie patrol"] = (m["a Gendarmerie patrol"] or 0) + 2
      if W.smashed == 3 then say("All three conduits are smashed. Return to Glorio and say progress.") end
      return
    end
    return say("There is nothing like that here.")
  end
  if c == "buy chocolate" and W.at == "Rust Market Square" then
    W.carry["a slab of Demon Realm chocolate"] = true
    say("You hand over 50,000 tokens.")
    return say("a Rust Market scrap peddler gives you a slab of Demon Realm chocolate.")
  end
  if c == "buy collar" and W.at == "Rust Market Square" then
    W.carry["a barely used Gendarmerie collar"] = true
    return say("You now have a barely used Gendarmerie collar.")
  end
  if c == "say chocolate" then
    if W.at == "Lab Door" and W.carry["a slab of Demon Realm chocolate"] then
      W.carry["a slab of Demon Realm chocolate"] = nil; W.duuFed = true
      say("Majin Duu snatches the chocolate and swallows it whole. Little pink hearts float up off his head.")
      return say("Majin Duu exclaims, 'MMMM! Best chocolate! You Duu's best friend now!'")
    end
    return say("Majin Duu says, 'Chocolate?! Where?! ...You trick Duu. Duu sad now.'")
  end
  if c == "say deal" and W.at == "Arinsu's Lab" then
    say("Dr. Arinsu says, 'A deal! How wonderful. I do so love a reasonable guest.'")
    return say("Dr. Arinsu says, 'The fee is your life. Nothing personal. It is just good science.'")
  end
  if c == "inspect portrait" then
    W.inspected = W.inspected or {}
    W.inspected[#W.inspected + 1] = W.at
    if W.at == "wing:1,2" then return say("A huge gilded portrait shows the King handing out cake to Majin Duu and Majin Kuu, all three smiling. It is the least believable thing in the palace.") end
    if MAP[W.at] and (MAP[W.at].name:find("Portrait") or MAP[W.at].name:find("Victories") or MAP[W.at].name:find("Greatness")) then
      return say("A huge gilded portrait shows the King running from a battle, crown falling off and cape over his head. The plaque reads: A Tactical Retreat.")
    end
    return say("Look...do we need to learn how to type again?")
  end
  if c == "cut portrait" then
    W.cuts = (W.cuts or 0) + 1
    if W.at == "wing:1,2" then W.carry["Bow of the Gallery Key"] = true; return say("You slice the canvas open, and a heavy gold ring drops into your hand: Bow of the Gallery Key!") end
    return say("You slice the canvas open. Nothing inside but straw, and a whistle shrieks down the hall!")
  end
  if c == "search cake" and W.at == "wing:2,0" then
    W.cakes = W.cakes + 1
    if W.cakes == 3 then
      say("A palace servant walks in, sees you elbow deep in the King's cakes, and SCREAMS for the guards!")
      mobs(W.at)["a Gendarmerie patrol"] = 1
      return
    end
    if W.cakes >= 5 then W.carry["Teeth of the Gallery Key"] = true; return say("You squash a fat pink cake, and something hard and gold crunches inside: Teeth of the Gallery Key!") end
    return say("You squash a cake. Just cake. Very sticky cake.")
  end
  if c == "unchain prisoner" and W.at == "wing:-2,1" then
    if not W.wardenDead then return say("The Honour Warden slaps your hand away from the chains.") end
    W.carry["Shaft of the Gallery Key"] = true
    return say("You wrench the chains loose. The prisoner sags, coughs, coughs harder, and spits a long gold rod into your hand: Shaft of the Gallery Key!")
  end
  if c == "wear gendarmerie" and W.carry["a barely used Gendarmerie collar"] then W.collarOn = true; return say("You wear a barely used Gendarmerie collar around your neck.") end
  if c == "wear palace" and W.carry.visor then
    W.visorOn = true
    say("You are already wearing something on your face."); say("You stop using An Ancient Samurai Mengu.")
    return say("You wear a palace guard visor on your face.")
  end
  if c == "say collar toss" and W.at == "hall:5,0" then
    if (W.collarOn or not W.smithWantsCollar) and W.visorOn and W.carry["Bow of the Gallery Key"] and W.carry["Teeth of the Gallery Key"] and W.carry["Shaft of the Gallery Key"] then
      W.keyWhole = true
      say("the royal blacksmith says, 'Collar toss! I KNEW it. The captain banned that game twice. Fine, fine. ")
      say("the royal blacksmith tosses the three pieces into the fire and pumps the bellows until the coals ")
      say("the royal blacksmith says, 'There. Keep it off the collar toss court this time. The door to Degesu's")
      return say("hall knows this key.'")
    end
    return say("the royal blacksmith says, 'Who are YOU? This forge is for the Gendarmerie. Out, before I collar you myself.'")
  end
end

-- ---------------------------------------------------------------- the whole quest
reset()
G.command("start")
run(9000)
ok(W.thieves == 5, "exactly five thieves, then back to Glorio (\"Five thieves!\" ends the hunt)")
ok(W.carry["Neva's spectacles"] == nil and W.doorOpen, "Neva's spectacles found in the slums and slipped through his door")
ok(sentHas("knock"), "knocked at Neva's door")
ok(W.kingTries == 2, "pursued King Kadan again after the Hall of Judgment threw the pursuit off")
ok(sentHas("enter tunnel") and sentHas("get drago"), "through the tunnel to Tamagami, the ball picked up")
ok(not W.juggernaut, "suppressed through Kadan Castle: Juggernaut never attacked")
ok(not W.foughtSuppressed, "powered back up before every fight")
ok(not W.suppressed, "powered back up at the end")
ok(W.kuuDead, "Majin Kuu beaten at the Ambush Rocks")
ok(W.pieces == 3, "three seal fragments sifted")
ok(W.seal and sentHas("say forge"), "Neva forged the palace seal")
ok(W.hatchOpen and count("unseal hatch") == 1, "the hatch unsealed once")
ok(W.smashed == 3, "three conduits smashed")
ok(W.duuFed and W.duuDown, "Majin Duu fed chocolate, then beaten")
ok(W.carry["Arinsu's lab keycard"], "Dr. Arinsu's keycard")
ok(W.cuts == 1, "only the portrait where the King shares was cut")
ok(W.carry["Bow of the Gallery Key"] and W.carry["Teeth of the Gallery Key"] and W.carry["Shaft of the Gallery Key"],
  "the Bow, the Teeth and the Shaft of the Gallery Key")
ok(not W.prisonerKilled, "the prisoner was never attacked")
ok(W.carry.visor and W.visorOn and not sentHas("buy collar"), "a visor from the palace guards worn, no collar bought")
ok((LOG or ""):find("An Ancient Samurai Mengu", 1, true) ~= nil, "says what the visor replaced")
ok(W.keyWhole, "the blacksmith mended the key")
ok(W.kingDead and W.struggled, "Degesu and King Gomah, struggling out of the Magic Collar")
ok(W.looted == 2, "get all after Degesu and after the King")
ok(W.paid and saved().done and mobs("wing:0,7")["Gendarmerie Enforcer"] == 0, "the King's guards cleared, then Glorio's reward")
ok((LOG or ""):find("King Gomah is down") ~= nil, "says King Gomah is down")
ok(not G.run().active, "stopped at the end")

-- ---------------------------------------------------------------- resuming
-- Glorio's "Still no key?" with two pieces in the pack: straight to the Shaft
sent, LOG = {}, ""
G.progress = {}
reset({ glorio = "key", neva = "done", seal = true, hatchOpen = true, duuDown = true, start = "Lantern Stalls",
  carry = { ["Bow of the Gallery Key"] = true, ["Teeth of the Gallery Key"] = true } })
G.progress.Tester = { sift = {}, conduits = {}, hatch = true, duu = true, arinsu = true }
G.command("start")
run(120)
ok(W.carry["Shaft of the Gallery Key"] and not sentHas("inspect portrait") and not sentHas("search cake"),
  "resumed from Glorio's 'Still no key?' to the missing Shaft only")
G.stop(true)

-- thieves done, Neva not met yet (Vorrac, 13 Dec): "Neva hides in the slums ..." means go to Neva
sent, LOG = {}, ""
reset({ glorio = "neva", thieves = 5, start = "Lantern Stalls" })
G.command("start")
run(400)
ok(sentHas("knock") and W.metNeva, "Glorio: 'Neva hides in the slums' - off to Neva's door")
G.stop(true)
G.command("reset")   -- it got as far as the fragments: forget them for the next test

-- gom start inside Kadan Castle (Vorrac, 13 Dec): suppressed out past Juggernaut, then power back up
sent, LOG = {}, ""
reset({ glorio = "neva", thieves = 5, start = "kadan:Kadan Castle: Hollow Emberway" })
G.command("start")
run(60)
ok(not W.juggernaut and sentHas("suppress 1") and W.at ~= "kadan:Kadan Castle: Hollow Emberway", "start in Kadan Castle: suppress 1 first, out to Glorio")
G.stop(true)
G.command("reset")

-- gom suppress off: straight out, and Juggernaut stops it with a hint
sent, LOG = {}, ""
reset({ glorio = "neva", thieves = 5, start = "kadan:Kadan Castle: Hollow Emberway" })
G.command("suppress", "off")
G.command("start")
run(30)
ok(W.juggernaut == 1 and not sentHas("suppress 1") and (LOG or ""):find("Attacked on the way") ~= nil, "suppress off: attacked, stops and says so")
G.command("suppress", "on")
G.stop(true)
G.command("reset")

-- a job on its own: gom kuu
sent, LOG = {}, ""
reset({ neva = "kuu", start = "Neva's Door", doorOpen = true })
G.command("kuu")
run(300)
ok(W.kuuDead and W.pieces >= 1, "gom kuu: Kuu, back to Neva, then on to the fragments he asks for")
G.stop(true)

-- no room seen yet: looks first
sent, LOG = {}, ""
reset({ start = "Lantern Stalls" })
G.where = nil
G.command("start")
ok(sent[1] == "look", "no room seen yet: looks first")
run(5)
ok(sentHas("inventory") and sentHas("pursue glorio"), "then carries on: inventory, off to Glorio")
G.stop(true)

-- ---------------------------------------------------------------- the quest over again (a remort)
G.stop(true); sent, LOG = {}, ""
reset()
save1({ sift = {}, conduits = {}, key = true, done = true })
G.command("start"); run(20)
ok(not saved().key and not saved().done, "Glorio starts over: the old key and the finished quest are forgotten")

-- ---------------------------------------------------------------- once the key is whole
local HAVE = { glorio = "key", neva = "done", seal = true, hatchOpen = true, duuDown = true, start = "Lantern Stalls" }
G.stop(true); sent, LOG = {}, ""
reset(HAVE); W.keyWhole = true
save1({ sift = {}, conduits = {}, hatch = true, duu = true, arinsu = true })
G.command("start"); run(900)
ok(W.kingDead and not sentHas("inspect portrait") and not sentHas("say collar toss"), "Glorio without \"Still no key?\": the key is whole, straight to Degesu")
sent, LOG = {}, ""
reset(HAVE); W.keyWhole = true; W.paid = true
save1({ sift = {}, conduits = {}, hatch = true, duu = true, arinsu = true, key = true, done = true })
G.command("degesu"); run(900)
ok(W.kingDead and sentHas("pursue degesu") and not sentHas("pursue glorio") and not sentHas("up"), "gom degesu again: pursues him, then the King, no trip to Glorio")
sent, LOG = {}, ""
reset(HAVE); W.keyWhole = true; W.kingDead = true; W.paid = true
save1({ sift = {}, conduits = {}, key = true })
G.command("start"); run(120)
ok(LOG:find("20 minutes") ~= nil and not G.run().active, "Glorio's empty throne: finished, says the respawn")
sent, LOG = {}, ""
reset(HAVE); W.keyWhole = true; W.paid = true
mobs("wing:0,6")["Degesu"] = 0; mobs("wing:0,7")["King Gomah"] = 0
save1({ sift = {}, conduits = {}, hatch = true, key = true, done = true })
G.command("degesu"); run(900)
ok(LOG:find("20 minutes") ~= nil and not G.run().active, "neither is up: says when they're back")
-- a blacksmith who still refuses with the visor on: the collar too
sent, LOG = {}, ""
reset({ glorio = "key", neva = "done", seal = true, hatchOpen = true, duuDown = true, start = "Lantern Stalls",
  carry = { ["Bow of the Gallery Key"] = true, ["Teeth of the Gallery Key"] = true, ["Shaft of the Gallery Key"] = true } })
W.smithWantsCollar = true
save1({ sift = {}, conduits = {}, hatch = true, duu = true, arinsu = true })
G.command("forge"); run(1500)
ok(count("buy collar") == 1 and W.collarOn and W.keyWhole, "refused with the visor on: buys and wears the collar, asks again")

-- ---------------------------------------------------------------- from outside the realm
local WON = { sift = {}, conduits = {}, hatch = true, duu = true, arinsu = true, key = true, done = true }
local function away(opts)
  sent, LOG = {}, ""
  for k, v in pairs(HAVE) do if opts[k] == nil then opts[k] = v end end
  opts.start = "far:Capsule Corp"
  reset(opts); W.keyWhole = true; W.paid = true
  save1(WON)
  G.command("degesu"); run(900)
end
away({ pride = true, wrapper = true })
ok(W.kingDead and not sentHas("use wrapper") and sentHas("suppress 1") and not W.juggernaut and not W.foughtSuppressed,
  "gom degesu from Capsule Corp: touch pride, suppressed out of Kadan Castle, Degesu and the King")
ok(W.powered == 2 and W.powerTries == 3 and W.poweredAt == "Degesu's Antechamber", "two powerups before the King (a failed one again), in Degesu's room")
local vitSaves = 0
local vitPaused
BossHelpers = { vitAt = 65, save = function() vitSaves = vitSaves + 1 end, vitPause = function(s) vitPaused = s end }
away({ pride = true })
ok(W.vitAtDegesu == 65 and W.vitAtKing == 40 and BossHelpers.vitAt == 65 and vitSaves == 1, "boss vitamin: 40% for the King only, 65% again after")
ok(vitPaused == 15, "and BossHelpers holds off healing once the King is dead")
BossHelpers.vitPause = nil   -- an older BossHelpers
BossHelpers.vitAt = 30
away({ pride = true })
ok(W.vitAtKing == 30 and BossHelpers.vitAt == 30, "a lower setting of your own is left alone")
BossHelpers.vitAt = 65
G.command("heal", "off"); G.command("powerup", "0")
away({ pride = true })
ok(W.vitAtKing == 65 and not W.powered and W.kingDead, "gom heal off, gom powerup 0: neither")
G.command("heal", "40"); G.command("powerup", "2")
BossHelpers = nil
away({ wrapper = true })
ok(W.kingDead and sentHas("enter"), "no Pride of King Kadan: the wrapper and the south wormhole")
away({ wrapper = true, barred = true })
ok(not W.kingDead and not G.run().active and LOG:find("Sir Warp won't let you", 1, true) ~= nil, "Sir Warp refuses: stops and says so")
away({})
ok(not G.run().active and LOG:find("Third Demon Realm", 1, true) ~= nil and not sentHas("pursue glorio"),
  "neither item: stops and says where to go, no other Glorio pursued")

-- the crimson wall without the key
G.progress = {}
sent, LOG = {}, ""
reset({ start = "wing:0,4", glorio = "key" })
W.at = "wing:0,4"
G.progress.Tester = { sift = {}, conduits = {}, hatch = true, duu = true, arinsu = true }
G.command("degesu")
run(60)
ok((LOG or ""):find("crimson wall still blocks") ~= nil, "the crimson wall: stops and says the key isn't whole")

G.command("attack", "unravel")
ok(G.attack == "unravel", "gom attack sets the attack")
G.command("chocolate", "off")
ok(G.chocolate == false, "gom chocolate off")
-- the pager on: the inventory in two pages
do
  local plain, seen = respond, nil
  respond, seen = dofile("tests/paged_model.lua")(plain, inbox, { inventory = true })
  G.stop(true); reset(); sent = {}
  W.carry["Neva's spectacles"], W.carry["Arinsu's lab keycard"] = true, true
  G.held = {}
  G.command("start"); run(3)
  ok(G.held["Neva's spectacles"] and G.held["Arinsu's lab keycard"] and seen.paged >= 1 and seen.refused == 0 and G.run().active,
    "pager on: what's on page 2 is seen, nothing refused, the run goes on")
  G.stop(true); respond = plain
end

-- ---------------------------------------------------------------- colours on the CKMud clients
local E = "\27["
ok(G.toAnsi("<grey>hi\n") == E .. "38;2;190;190;190mhi" .. E .. "0m\n", "<grey> becomes ANSI grey, reset before the newline")
ok(G.toAnsi("<white>gom attack <cmd>  <grey>x") == E .. "38;2;255;255;255mgom attack <cmd>  " .. E .. "38;2;190;190;190mx" .. E .. "0m",
   "placeholders like <cmd> stay as they are")
ok(G.toAnsi("<red:white>a<reset>b") == E .. "38;2;255;0;0m" .. E .. "48;2;255;255;255ma" .. E .. "0mb" .. E .. "0m", "fg:bg and <reset>")
ok(G.toAnsi("<#FF8800>a") == E .. "38;2;255;136;0ma" .. E .. "0m", "<#RRGGBB>")
ok(G.toAnsi("no colour, <job> here") == "no colour, <job> here", "text without colours is left alone")
-- in Mudlet (color_table) it's cecho as before; on a client (no color_table, echo there) it's echo with ANSI
LOG = ""; G.out("<grey>x\n"); ok(LOG == "<grey>x\n", "Mudlet: cecho with the tags")
local echoed
echo = function(t) echoed = t end
G.out("<grey>x\n"); ok(LOG == "<grey>x\n" and echoed == E .. "38;2;190;190;190mx" .. E .. "0m\n", "client (no color_table): echo with ANSI")
color_table = {}; echoed = nil; LOG = ""
G.out("<grey>x\n"); ok(echoed == nil and LOG == "<grey>x\n", "Mudlet has color_table: cecho, even with echo there")
color_table, echo = nil, nil
-- gom help in Mudlet: one title, then plain help lines (no [gom] on each, no blank lines between)
LOG = ""; gomah.command("help")
local _, tags = LOG:gsub("%[gom%]", "")
ok(tags == 1 and not LOG:find("\n\n<white>", 1, true), "gom help: one [gom] title, help lines in a block")

if not rawget(_G, "mud") then ok(together >= 5, "the moves of a walk go out together (" .. together .. ")") end
print("All GomahQuest tests passed")
