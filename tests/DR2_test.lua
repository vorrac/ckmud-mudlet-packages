-- DR2: the seed bell, The Empty Cradle and the old fisher. Run from the repo root:
-- lua tests/DR2_test.lua
-- The rooms are the ones Vorricer walked (tests/fixtures/dr2_map.lua) and the lines are the
-- game's own (20-25 December 2026 logs), but for the shut doors and the tide, which are made up.
table.unpack = table.unpack or unpack
local now, id, timers, inbox, sent = 0, 0, {}, {}, {}
local respond
function send(c) sent[#sent + 1] = c; if respond then respond(c) end end
function cecho(s) LOG = (LOG or "") .. s end
function tempTimer(d, f) id = id + 1; timers[id] = { at = now + d, f = f }; return id end
function killTimer(i) if i then timers[i] = nil end end
function registerAnonymousEventHandler() return 1 end
MSDP = { Player = { name = "Tester" } }
local function say(...) for _, l in ipairs({ ... }) do inbox[#inbox + 1] = l end end
local function pump() while #inbox > 0 do dr2.line(table.remove(inbox, 1)) end end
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
local MAP = dofile("tests/fixtures/dr2_map.lua")
dofile("tools/shared/CKMudPager.lua")
dofile("tools/shared/CKMudWalk.lua")
dofile("packages/DR2/src/DR2.lua")
-- how many moves went out without a line from the game in between
local inARow, together = 0, 0
do
  local send0, line0 = send, dr2.line
  function send(c)
    inARow = (#c == 1 or c == "north" or c == "south" or c == "east" or c == "west" or c == "up" or c == "down") and inARow + 1 or 0
    together = math.max(together, inARow)
    return send0(c)
  end
  function dr2.line(l) inARow = 0; return line0(l) end
end
local G = dr2
ok(G.attack == "kill", "default attack is kill")
ok(G.travel == "use wrapper;w;enter", "default travel is the wrapper and Sir Warp's wormhole")

-- ---------------------------------------------------------------- the routes, on the map
local AT = {}
for k, r in pairs(MAP) do AT[r.name] = AT[r.name] or {}; table.insert(AT[r.name], k) end
local names = 0
for name, r in pairs(G.ROUTES) do
  names = names + 1
  local good, why
  for _, k in ipairs(AT[r[1]] or {}) do
    local at = k
    for i, d in ipairs(G.dirs(r[2])) do
      local to = MAP[at].exits[d]
      if not to then why = "no " .. d .. " at step " .. i .. " (" .. MAP[at].name .. ")"; at = nil; break end
      at = to
    end
    if at and MAP[at].name == r[3] then good = true end
  end
  assert(good, name .. ": " .. tostring(why or r[1]))
end
ok(names > 35, "all " .. names .. " walks lead where they say, on the rooms walked in the game")
local CHAIN = { { "crown", "bough", "buttress", "taproot", "well", "warden", "elder" },
  { "dorrow", "sziv", "skeg", "hobnar", "kessick" }, { "hut", "shed", "jetty", "smoker", "diver", "sea", "reef",
  "whelk", "kelp", "pearl", "brine", "lair" }, { "hearth", "dish", "basin", "basinPool", "grafts" }, { "shipping", "collar" }, { "kennels", "latrine", "kitchen" },
  { "fork", "eastLane" } }
for _, c in ipairs(CHAIN) do
  for i = 2, #c do assert(G.ROUTES[c[i - 1]][3] == G.ROUTES[c[i]][1], c[i] .. " starts where " .. c[i - 1] .. " ends") end
end
ok(true, "each walk starts where the one before it ends")

-- ---------------------------------------------------------------- the model
local W
local function key(name) return AT[name][1] end
local HOME = { keeper = "Court of the Tree", kaioshin = "House at the Top of the Terraces", gaunt = "Hollowroot Quay",
  kraken = "Kraken's Lair", quartermaster = "Quartermaster's Store", gubb = "Quartermaster's Store", dregg = "Still House",
  brunt = "Armoury", hask = "Drill Shed", vesk = "Prison Office", orderly = "Blackgut Latrine Row", dealer = "Blackgut Mess Hall",
  clerk = "Blackgut Guardhouse" }
local LABEL = { keeper = "the temple keeper", kaioshin = "a young Kaioshin woman", gaunt = "a gaunt collared demon",
  kraken = "the Kraken of the Brinemaw", gubb = "Captain Gubb", dregg = "Captain Dregg", brunt = "Captain Brunt",
  hask = "Captain Hask", vesk = "Captain Vesk", orderly = "the latrine orderly", dealer = "the card dealer", clerk = "the rota clerk" }
local AREA = { { "Collarhold", "Collarhold Landing" }, { "Feral Grove", "Rootfall Landing" }, { "Hollowroot", "Hollowroot Gate" },
  { "Brinemaw", "Wrack Landing" }, { "Camp Blackgut", "Blackgut Gate" } }
local NUM = { 3, 4, 5, 6, 7 }
local FOES = { dorrow = { "Lieutenant Dorrow", "First Tower Post" }, sziv = { "Lieutenant Sziv", "Second Tower Post" },
  skeg = { "Lieutenant Skeg", "Third Tower Post" }, hobnar = { "Lieutenant Hobnar", "Fourth Tower Post" },
  kessick = { "Commander Kessick", "Commander's Office" }, warden = { "the Warden of the Grove", "Warden's Hollow" },
  kraken = { "the Kraken of the Brinemaw", "Kraken's Lair" }, gaharu = { "Gaharu the Rootfather", "The Nursery" } }
local GRAFT = { ["Crown Graft"] = "crown", ["Bough Graft"] = "bough", ["Buttress Graft"] = "buttress", ["Taproot Graft"] = "taproot" }
local function name() return MAP[W.at] and MAP[W.at].name or W.at end
local function dead(who) say(who .. " is dead!  R.I.P.") end
local function room() say(name(), "Status:  Normal", "Gravity: Normal    Regen: Normal") end
local TALK = {
  word = { 'The keeper tells you, "The archive teaches the sounds. Read the vault\'s spiral as the temple hand' },
  boats = { 'The keeper tells you, "The older cradles were emptied too. Find the year.' },
  acolytes = { 'The keeper tells you, "The three acolytes are in their hall."' },
  boathouse = { 'The keeper tells you, "The officer counted our fruit as payment.', 'The ledger names the meeting. Read it before you leave."' },
  reader = { 'The keeper tells you, "Take the fort ledger to the old reader in his moss-covered dome."' },
  vault = { 'The keeper tells you, "He used the nursery we trusted him to tend.' },
  finished = { 'The keeper tells you, "I have kept the pages.' },
  account = { 'The keeper tells you, "Your account is beside the cradle record. I check the remaining cradles ' },
}
local function carrying(s) return W.inv[s] end
local function greet()
  local at = name()
  if at == "Court of the Tree" then
    if W.stage == "leads" and carrying("the tide bell") and carrying("the sap soaked cutting") and carrying("the commander's ledger") then
      W.stage = "boathouse"
    end
    say(table.unpack(TALK[W.stage] or {}))
  elseif at == "House at the Top of the Terraces" then
    if W.bell == "bought" then say("a young Kaioshin woman says, 'It's dead. They left it on that shelf until it went dead.")
    elseif W.bell == "warm" then say("a young Kaioshin woman says, 'I heard it on the stair. Bring it here, under the arm, and ring it.'")
    elseif W.bell == "new" then say('The young Glind tells you, "If you can help, say bell"') end
  elseif at == "Bark Shelters" then W.incense = true
  elseif at == "Hermits' Camp" and W.burnt then W.inv["a keeper's pruning blade"] = true
  elseif at == "Mooring Hut" then W.twine = true
  elseif at == "Smoke Hut" then W.bait = 0
  elseif at == "Saltkettle Jetty" then
    if W.fisher == "done" then say('The old fisher tells you, "So it is dead. Saltkettle fishes the deep water again.')
    elseif W.fisher == "net" then W.fisher = "bait"; say('The old fisher tells you, "Now the beast. It comes to a bait, if the bait is right, and the smoker')
    else say('The old fisher tells you, "The torn net hangs in the shed."') end
  elseif at == "Boathouse" and W.stage == "boathouse" then
    later(40, function()
      if name() ~= "Boathouse" then return end
      W.contact = true
      say("The contact steps round the patrol launch with a padded case. He has come for fruit; he finds you")
    end)
  elseif at == "Hermit's Dome" and W.stage == "reader" then W.follow = true; say("old Namekian hermit starts following you.") end
end
-- Camp Blackgut: W.camp is the job on the tag, W.next the captain who has the following one
local TAGS = {
  order = "Stamped small on the back: NEW POSTINGS REPORT TO THE QUARTERMASTER. In this camp that means east ",
  stew = "Dregg's job: scoop a load from the kennels' muck heap, up the barracks lane; from the latrine pit, ",
  latrine = "Brunt's job: take her charge up the sanitation entry to the latrine row, prime it under the bench ",
  cards = "Dregg's job: sit in at the card table in the mess hall, up the mess lane, and while the dealer is ",
  plank = "Vesk's job: in Brunt's armoury, through the back of Gubb's store, pry up the loose plank by her ",
  evidence = "Hask's story: a red tipped match, Dregg's green spirit, and a light struck left handed. slip the two",
  boots = "Vesk's job: in the interrogation room, south through the cells at the far end of the prison, say ",
  corridor = "Brunt's job: read the rota board in the guardhouse, then walk the lab corridor, south off the road ",
  still = "Hask's job: in Dregg's still house, up the mess lane at the north end of the mess block, pull the ",
  notes = "Gubb's job: the posts know your face now. Walk the lab corridor, south off the road between the ",
  discharged = "The scratched-out number is your discharge. The gate still takes the tag; insult a captain in their ",
  stuDead = "Majin Stu defeated. The laboratory growth has stopped; the lost fruit cannot be restored.",
}
local AFTER = { order = { "dregg", "stew" }, stew = { "brunt", "latrine" }, latrine = { "dregg", "cards" }, cards = { "vesk", "plank" },
  plank = { "hask", "evidence" }, evidence = { "vesk", "boots" }, boots = { "brunt", "corridor" }, corridor = { "hask", "still" },
  still = { "gubb", "notes" } }
local WHERE = { gubb = "Camp Kitchen", vesk = "Interrogation Room" }   -- where they turn on you
local function finish(job) if W.camp == job and not W.over then W.over = true end end
local function angry(who) W.angry = who end
local function hour() return math.floor(now / 60) % 24 end
local function campGreet(at)
  local nx = AFTER[W.camp]
  if W.over and nx and at == HOME[nx[1]] then
    W.camp, W.over = nx[2], nil
    if W.camp == "latrine" then W.charge = true end
    if W.camp == "evidence" then W.ev = {} end
    say(LABEL[nx[1]] .. " says, 'A job for you.'")
  elseif W.camp == "latrine" and at == "Armoury" and not W.blown then W.charge = true end
  if at == "Blackgut Mess Hall" and W.camp == "cards" and not W.dealt then
    W.dealt, W.pots = true, 0
    local function turn()
      if W.over then return end
      W.turned = true
      say("The card dealer twists round on his stool to bawl at the serving hatch for his supper, and his eyes ")
      later(10, function() W.turned = nil; say("The card dealer swings back round to the table, still muttering about his supper.") end)
      later(60, turn)
    end
    later(20, turn)
  end
  local odd = hour() % 2 == 1
  if W.camp == "corridor" and ((odd and at:find("Post One")) or (not odd and (at == "Laboratory Post Two" or at == "Laboratory Post Four"))) then
    W.caught = true
  end
end
local CAMPCMD = {
  ["sign book"] = function(at) if at == "Shipping Office" then W.inv["a Gendarmerie uniform"] = true; say("You find tomorrow's boat in the newest shipping book and put your name at the foot of its list, ") end end,
  ["stamp tag"] = function(at) if at == "Collar Store" then W.inv["a collar tag"] = true; W.camp = "order"; say("You lay a tin blank on the die, haul the lever down with both hands and lift out a collar tag, the ") end end,
  ["look tag"] = function()
    say(W.inv["a collar tag"] and TAGS[W.camp] or "You do not see that here.")
    if W.camp == "stuDead" and W.told then say("The keeper has your account. Your victory remains recorded if you challenge Stu again.") end
  end,
  ["forge order"] = function(at) if at == "Camp Records Hut" and W.camp == "order" then W.paper = true; say("You lay a blank transfer form under the impression guide, press the back of your collar tag into the ") end end,
  ["give order gubb"] = function(at) if at == HOME.gubb and W.paper then W.paper = nil; finish("order"); say("Captain Gubb says, 'Lovely. A transfer from the fort in a hand I'd swear to in front of the general, ") end end,
  ["scoop slops"] = function(at) if at == "Still House" then W.s1 = true; say("You scrape a handful of the black slops out of the still's drip tray into a rag. It smokes a little.") end end,
  ["scoop muck"] = function(at) if at == "Camp Kennels" then W.s2 = true; say("You get a load of hound muck off the heap with a broken bowl and wrap it in a rag. The hounds watch ") end end,
  ["scoop pit"] = function(at) if at == "Blackgut Latrine Row" then W.s3 = true; say("You lean over the pit and come up with a ladle of black sludge in a rag, warm and heavier than it ") end end,
  ["stir pot"] = function(at) if at == "Camp Kitchen" and W.s1 and W.s2 and W.s3 and W.camp == "stew" and not W.calm then say("You tip the muck, the sludge and the slops into Gubb's private tasting pot and work them under with "); angry("gubb") end end,
  ["prime charge"] = function(at)
    if at ~= "Blackgut Latrine Row" or not W.charge then return end
    W.charge = nil
    say("You wedge the charge on the props under the bench, yank the pin and hear the fuse start to hiss. A ")
    later(60, function()
      assert(name() ~= "Blackgut Latrine Row", "stood in the latrine row at the bang")
      W.blown = true; say("Behind you the latrine row goes up with a bang that rattles every shutter in the camp, and a warm ")
    end)
  end,
  ["insult hask"] = function(at) if at == HOME.hask and W.blown then say("Captain Hask exclaims, 'Right! On your feet! You're on punishment drill, and I'm the punishment!'"); angry("hask") end end,
  ["insult gubb"] = function(at) if at == HOME.gubb then angry("gubb") end end,
  ["palm card"] = function(at)
    if at ~= "Blackgut Mess Hall" or not W.turned then return end
    W.pots = W.pots + 1
    if W.pots == 2 then finish("cards"); say("The second pot slides your way, and the dealer takes the house's cut off the top without a word. The ") end
  end,
  ["pry plank"] = function(at) if at == "Armoury" and W.camp == "plank" then say("You get your fingers into the split and lever the plank up. Under it is a greasy tin, and in the "); angry("brunt") end end,
  ["slip matches"] = function(at) if at == HOME.vesk and W.ev and not W.ev.m then W.ev.m = true; say("One in. Hask wanted two.") end end,
  ["slip left kid"] = function(at) if at == HOME.vesk and W.ev and W.ev.m then W.camp = "boots"; say("That's both in Vesk's footlocker, and both fit Hask's story. When Hask turns this office over, the ") end end,
  ["say boots"] = function(at) if at == "Interrogation Room" then W.b = 1; say("a prisoner says, 'My boots? Good boots, they were. The turnkey had them off me for leaving half my ") end end,
  ["say bowl"] = function() if W.b == 1 then W.b = 2; say("a prisoner says, 'One bowl a day, that's all we get. But I've watched the cook through the hatch ") end end,
  ["say tally"] = function() if W.b == 2 then angry("vesk"); say("a prisoner says, 'The tally says twenty guests, so that's forty bowls a night. There's six of us, ") end end,
  ["look"] = function() room(); say("[Time: " .. hour() .. ":00]") end,
  ["mark door"] = function(at) if at == "Arinsu's Outer Laboratory" and W.camp == "corridor" and not W.caught then finish("corridor"); say("You scratch Brunt's armoury badge into the paint of the lab door, deep enough that nobody will scrub") end end,
  ["pull bung"] = function(at) if at == "Still House" and W.camp == "still" then say("Dregg has his nose in a cup and his back to his still. You get both hands round the bung and heave. "); angry("dregg") end end,
  ["rifle desk"] = function(at) if at == "Arinsu's Outer Laboratory" and W.camp == "notes" then W.notes = true; say("split. This is where the stolen life was spent. You take the notes.") end end,
  ["give bundle gubb"] = function(at) if at == HOME.gubb and W.notes then W.camp = "discharged"; say("Captain Gubb says, 'That's the last job on my books. Here's your discharge and your pay. But her ") end end,
}
local FIGHTJOB = { gubb = "stew", hask = "latrine", brunt = "plank", vesk = "boots", dregg = "still" }
-- Tamagami Number Two: the lines of four fights (December 2026). W.hint = the hint under each offer
local HINTS = { warmR = { "His right fist is warm enough to make the dust on it smoke.", "right" },
  warmL = { "His left fist is warm enough to make the dust on it smoke.", "left" },
  coldL = { "His left fist is cold and dark, and the dust on it lies undisturbed.", "right" },
  coldR = { "His right fist is cold and dark, and the dust on it lies undisturbed.", "left" },
  gold = { "A thread of gold light leaks between the knuckles of his right fist.", "right" } }
local function tama()
  if name() ~= "Glind Vault" or now < (W.tamaBack or 0) or W.tamaOn then return end
  W.tamaOn = true
  local function offer(at, h)
    if not h then return end
    later(at, function()
      W.light = HINTS[h][2]
      say("Tamagami Number Two steps back and holds out both fists, knuckles up. One of them holds a golden ",
        "light, and every challenger may answer once before they close: choose left or choose right.",
        "Tamagami Number Two says, 'One fist holds the light. I never lie about which. You get one answer. ",
        "Watch before you spend it.'", HINTS[h][1])
    end)
    later(at + 8, function() if W.light then W.missed = (W.missed or 0) + 1; W.light = nil end end)
  end
  for t = 0, 57, 3 do later(t, function() say("[Target: Tamagami Number Two] [Rage: 10%]") end) end
  offer(10, W.hints and W.hints[1]); offer(40, W.hints and W.hints[2])
  later(20, function() say("His left fist is warm enough to make the dust on it smoke.") end)      -- no offer: no answer
  later(60, function()
    W.tamaOn, W.tamaBack, W.loot = nil, now + 1200, true
    W.tamas = (W.tamas or 0) + 1
    dead("Gilded Tamagami Number Two")
  end)
  return true
end
local function campKill(k)
  if k == "tamagami" then return tama() end
  if k == "guard" and W.guard then W.guard = nil; return true end
  if k == "stu" and name() == "Arinsu's Laboratory" and (W.camp == "discharged" or W.camp == "stuDead") and now >= (W.stuBack or 0) then
    say("[RAID: Swollen Majin Stu] Ow, ow, ow! You popped Stu's stitches, you rotten little shits! Now Stu is ")
    later(20, function() W.camp = "stuDead"; W.stu = true; W.kills = (W.kills or 0) + 1; W.loot = true; W.stuBack = now + 1200; dead("Gorged Majin Stu") end)
    return true
  end
  if not W.angry or W.angry ~= k then return end
  W.angry = nil
  later(10, function() finish(FIGHTJOB[k]); dead(LABEL[k]) end)
  return true
end
local function enter(k) W.at = k; room(); greet(); campGreet(name()) end
local LONG = { n = true, s = true, e = true, w = true, u = true, d = true }
local function token()
  local T = { fire = { "Current lead: The sleeping grafts" },
    pool = { "Current lead: The sleeping grafts", "You have read the rim. Return to the sap pool and sink seed" },
    nursery = { "Current lead: The hidden nursery" }, report = { "Current lead: Bring home the truth" },
    finished = { "Temple inquiry: complete" },
    account = { "Laboratory confrontation: complete", "You defeated Majin Stu. The grafted growth in the laboratory" },
    odd = { "Second inquiry: complete" } }
  say("TEMPLE TOKEN | The Empty Cradle")
  say(table.unpack(T[W.stage] or { "Current lead: The keeper" }))
  if W.prepared then say("Your preparation is accepted. Begin within 298 seconds; take part and survive.")
  elseif W.stage == "account" or W.stage == "finished" then
    say("No active preparation is attached to you. Optional Gaharu preparation: SAY GRAFTS to the keeper; ")
  end
end
local function kill(k)
  if campKill(k) then return end
  local at = name()
  if k == "growth" then
    if W.growth then dead("the " .. W.growth .. " growth"); W.growth = nil else say("They aren't here.") end
    return
  elseif k == "contact" and W.contact then W.contact = nil; W.demon = true; return dead("Gendarmerie contact")
  elseif k == "grafted" then
    if W.demon then W.demon = nil; W.stage = "reader"; return dead("grafted Kaioshin") end
    if W.sapling then W.sapling = nil; return dead("an ivorywood grafted Kaioshin") end
    return say("They aren't here.")
  end
  local f = FOES[k]
  if not f or f[2] ~= at or W.dead[k] then return say("They aren't here.") end
  if k == "gaharu" and not W.sap2 then
    -- halfway he calls a graft up: it has to die first
    W.sap2, W.sapling = true, true
    say("[Target: Gaharu] [Rage: 25%]", "The new graft reaches its roots toward Gaharu")
    -- 29 December 2026: a graft fell before the command did, and the fight went on
    if W.stage == "account" then
      say("They don't seem to be here.")
      for t = 3, 30, 3 do later(t, function() if not W.dead.gaharu then say("[Target: Gaharu in Bloom] [Rage: 50%]") end end) end
    end
    return
  end
  if k == "gaharu" and W.stage == "account" then
    return later(25, function() if not W.dead.gaharu then W.dead.gaharu, W.loot = true, true; dead(f[1]) end end)
  end
  W.dead[k] = true
  if k == "kraken" then
    W.inv["the tide bell"] = true
    if W.fisher == "cast" then W.fisher = "done" end
  elseif k == "warden" then W.inv["the sap soaked cutting"] = true
  elseif k == "kessick" then W.inv["the commander's ledger"] = true
  elseif k == "gaharu" and W.stage ~= "account" then W.stage = "report" end
  dead(f[1])
end
respond = function(c)
  if W.log then W.log[#W.log + 1] = c end
  local at = name()
  if CAMPCMD[c] then return CAMPCMD[c](at) end
  if c == "knock capstone" then
    if at == "Old Well Yard" and not W.open then
      W.open = true
      say("You rap your knuckles on the capstone. Something under it knocks back, three slow raps, and the ", "stone grinds aside on a hidden pivot over a pale stair going down.")
    end
    return
  elseif c:find("^choose ") then
    if W.light then
      if c == "choose " .. W.light then W.right = (W.right or 0) + 1 else W.wrong = true end
      W.light = nil
    else W.wrong = true end
    return
  end
  if LONG[c] then
    if c == "d" and at == "Old Well Yard" and not W.open then return say("Alas, you cannot go that way...") end
    if W.guard and at == "Armoury Corner" then return say("No way!  You're fighting for your life!") end
    if W.jump == W.at then W.jump, W.busy = nil, 23 end      -- jumped on the road
    if W.busy and W.busy > 0 then W.busy = W.busy - 1; return say("No way!  You're fighting for your life!") end
    if at == "Sir Warp's Tail" and c == "w" then W.at = "Wormhole"; return room() end
    local to = MAP[W.at] and MAP[W.at].exits[c]
    if not to then return say("Alas, you cannot go that way...") end
    if W.shut[to] and W.shut[to] > 0 then W.shut[to] = W.shut[to] - 1; return say("The door seems to be closed.") end
    if MAP[to].name == "The Nursery" and at == "The Nursery" and not (W.laid or W.stage == "nursery" or W.stage == "account") then return say("Alas, you cannot go that way...") end
    local led = W.follow
    enter(to)
    if led then
      W.steps = (W.steps or 0) + 1
      later(1, function()
        say("old Namekian hermit has arrived.")
        if name() == "Court of the Tree" then
          W.follow = nil
          later(3, function()
            W.stage = "vault"
            say("The lower way floods with the sea, the reader says. The ringers used their bronze bell to lower it. ")
            say(table.unpack(TALK.vault))
          end)
        end
      end)
    end
  elseif c == "get all" and W.loot then
    W.loot = nil     -- the killing combo still holds the next command back
    later(W.lag or 1, function() say("a pile of scorched ash: you can't take that!"); say("You get Saplight [Set].") end)
  elseif c == "use wrapper" and W.at == "Antechamber of Sacred Script" then say("A mysterious force prevents the device from working in this area.")
  elseif c == "crecall" and (W.brawl or 0) > 0 then W.brawl = W.brawl - 1; say("During a fight? Try 'flee' instead.")
  elseif c == "crecall" then if not W.clanless then W.at = "Galactic Federation HeadQuarters"; room() end
  elseif c == "use wrapper" and (W.brawl or 0) > 0 then W.brawl = W.brawl - 1; say("You are a little busy right now!")
  elseif c == "use wrapper" and (W.mute or 0) > 0 then W.mute = W.mute - 1
  elseif c == "use wrapper" then W.at = "Sir Warp's Tail"; room()
  elseif c == "enter" and at == "Wormhole" then
    if not W.warp then return say("You have not been authorized by Sir Warp to enter here.") end
    W.at = "a grassy field"; room()
  elseif c == "enter" and W.field then local f = W.field; W.field = nil; enter(key(f))
  elseif c == "survey" then
    say("Nearby Locations:", " 1. Third Demon Realm Tunnel (you are here)", " 2. First Demon Realm Tunnel, go South")
    for i, a in ipairs(AREA) do say(" " .. NUM[i] .. ". " .. a[1] .. ", go South") end
  elseif c:match("^survey (%d+) fly$") then
    local n = tonumber(c:match("%d+"))
    for i, a in ipairs(AREA) do
      if NUM[i] == n then W.field = a[2]; later(5, function() say("You land on the ground in front of " .. a[1] .. ".") end) end
    end
  elseif c:match("^pursue ") then
    local who = c:match("^pursue (%w+)")
    local home = key(HOME[who])
    if who == "kraken" and W.dead.kraken and W.stray then
      return say("You begin tracking a Namekian Kraken's ki...", "You lose a Namekian Kraken's ki trail.")
    end
    if who == "keeper" and W.stray and not W.at:find("^[HQ]") then
      say("You begin tracking a weathered groundskeeper's ki...")
      W.at = "Arena"; room()
      return say("You have successfully tracked down a weathered groundskeeper!")
    end
    local under = at == "Fruit Vault" or at:find("Root") or at:find("Nursery") or at == "Sap Pool"
    say("You begin tracking " .. LABEL[who] .. "'s ki...")
    -- some worlds know of them but have no way there (Federation HQ, 1-2 January 2027)
    if W.faint and W.at == "Arena" then return say("You lose " .. LABEL[who] .. "'s ki trail.") end
    if W.at == home then return say("You're already in the same room!!") end
    if under and W.at:sub(1, 1) == "H" then return say("Your path is blocked by a closed door.") end
    if W.at:sub(1, 1):gsub("Q", "H") ~= home:sub(1, 1):gsub("Q", "H") or (who == "kraken" and W.dead.kraken) then return say("You can't seem to sense " .. LABEL[who] .. "'s ki from here") end
    W.at = home; room(); greet(); campGreet(name())
    say("You have successfully tracked down " .. LABEL[who] .. "!")
  elseif c == "inventory" then
    say("Vorricer is carrying:")
    for s in pairs(W.inv) do say(s) end
    say("To see additional inventory use: inventory <page>")
  elseif c == "look token" then token()
  elseif c == "where" and not W.at:find("^[HQ]") then say("Vegeta WorldMap:")
  elseif c == "where" then
    say("Hollowroot:", "[Q][1,000,000,001]  the temple keeper - Court of the Tree")
    if not W.dead.gaharu then say("[B][3,000,000,000,001]Gaharu          - The Nursery") end
  elseif c == "say grafts" and at == "Court of the Tree" and (W.stage == "account" or W.stage == "finished") then
    say('The keeper tells you, "The stolen fruit cannot be restored. But a fresh graft can hold what remains ')
  elseif c == "soak cutting" then
    if at ~= "Sap Pool" then return say("Soak this cutting at the Sap Pool beneath the temple.") end
    assert(not W.dead.gaharu, "soaked before Gaharu was up"); W.soaked = now
    say("You soak the young roots in the amber sap. You have three minutes: reach the nursery graft wall and ")
  elseif c == "graft cutting" and at == "The Nursery" and W.soaked and now - W.soaked < 180 and not W.dry then W.prepared = true
  elseif c == "say help" and at == "Court of the Tree" then say(table.unpack(TALK[W.stage] or {}))
  elseif c == "say nakoru" and at == "Before the Vault Door" then
    if W.unread then return say("You say, 'nakoru'") end
    say("The spiral lifts from the wood in a low ridge. The door parts around you, then closes behind your")
    enter(key("Fruit Vault"))
  elseif c == "look wall" and at == "Glind Archive" then W.unread = nil
  elseif c == "look cradles" and at == "Fruit Vault" and W.stage == "word" then W.stage = "boats"
  elseif c == "look bough" and at == "Hall of Rings" then W.bough = true
  elseif c == "say boats" and W.bough and at == "Court of the Tree" then
    W.stage = "acolytes"; say('The keeper tells you, "Those marks go back seven years. Last night someone carried away another')
  elseif c == "accuse nalen" and at == "Acolyte Hall" then
    W.stage = "leads"; say('Nalen the acolyte tells you, "Follow those three letters. Bring word of the ledger, bell and cutting')
  elseif c == "burn incense" and W.incense and at == "Grove's Edge" then W.burnt = true; say("The smoke is thin and blue")
  elseif c == "cut graft" and GRAFT[at] and not W.cut[GRAFT[at]] and W.inv["a keeper's pruning blade"] then
    W.cut[GRAFT[at]] = true; W.growth = GRAFT[at]
  elseif c:match("^kill ") then kill(c:match("^kill (%w+)"))
  elseif c:match("^strike %d$") and at == "Deep Root Way" then
    W.rung = (W.rung or "") .. c:match("%d")
    if W.rung == "312" then W.stage = "fire"; say("The sea bows away from the arch") else say("The water falls one step down the arch") end
  elseif c == "light taper" and at == "East Root Gallery" and MAP[W.at].exits.n then W.taper = true; say("You light a rush taper at the hearth.")
  elseif c == "light dish" and W.taper and at == "Root Hall" then W.dish = true; say("The fire catches in the dish")
  elseif c == "read rim" and W.dish and at == "Root Chamber" then W.stage = "pool"; say("The lit rim reads")
  elseif c == "sink seed" and at == "Sap Pool" and W.stage == "pool" then W.sunk = now; say("The seed sinks")
  elseif c == "lay cutting" and at == "The Nursery" and W.sunk and now - W.sunk < 180 then
    W.laid, W.stage = true, "nursery"; say("The grafts take the cutting into themselves")
  elseif c == "say report" and W.told and at == "Court of the Tree" then
    say('The keeper tells you, "Your account is beside the cradle record. I check the remaining cradles ')
  elseif c == "say report" and W.stu and at == "Court of the Tree" then
    W.told = true; say('The keeper tells you, "Then that growth has stopped. It does not give us back the one who should ')
  elseif c == "say report" and W.stage == "report" and at == "Court of the Tree" then
    W.stage = "finished"; say('The keeper tells you, "I have kept the pages. The upper cradle stays in my care, empty or not. Thank')
  -- the seed bell
  elseif c == "say bell" and W.bell == "new" and at == HOME.kaioshin then say('The young Glind tells you, "The post is the old lesson house, on the ring road east of the tree.')
  elseif c == "give 1000000 zenni desk" and at == "Gendarmerie Front Desk" then W.bell = "bought"; say("paper tag and drops it into your hands.")
  elseif c == "pray" and at == "Namekian Prayer House" and W.bell == "bought" then
    W.bell = "warm"; say("the prayer house elder says, 'These on the cord have nobody left to hear them. I pray over them all")
  elseif c == "ring" and at == HOME.kaioshin and W.bell == "warm" then
    W.bell, W.warp = "rung", true
    say("You lift the bell up under the carved arm and shake it once. It gives one clear note that goes on ")
  -- the old fisher
  elseif c == "mend" and W.twine and at == "Net Shed" then W.fisher = "net"; say("The net is mended and the twine is used up. The old fisher is waiting for it on the jetty.")
  elseif c == "dress bait" and W.bait then
    if W.tide > 0 then W.tide = W.tide - 1; return end
    W.bait = W.bait + 1
    say(({ "That is one chamber of the four", "That is two chambers of the four", "That is three. One chamber is left.",
      "The bait has had all four chambers" })[W.bait])
  elseif c == "cast bait" and W.bait == 4 and at == "Kraken's Lair" then
    W.fisher = "cast"; W.dead.kraken = true
    say("You swing the string out over the hollow and let it go. It sinks slowly, turning, and a slick ")
    later(90, function() W.dead.kraken = nil end)
  end
end
local function world(o)
  G.stop(true)
  timers, events, inbox, sent, LOG = {}, {}, {}, {}, ""
  W = { at = "a grassy field", stage = "word", bell = "rung", warp = true, inv = { ["a temple token"] = true },
    dead = {}, cut = {}, shut = {}, tide = 0 }
  for k, v in pairs(o or {}) do W[k] = v end
  G.progress = {}
end
local DRESSED = { ["a collar tag"] = true, ["a Gendarmerie uniform"] = true }

-- ---------------------------------------------------------------- the seed bell
world({ at = key("Hollowroot Gate"), bell = "new", warp = false })
G.command("bell"); run(400)
ok(W.bell == "rung" and logged("The seed bell rings"), "dr2 bell: the desk, the prayer house and the ring under the arm")
W.bell = "new"; G.command("bell"); run(60)
ok(count("give 1000000 zenni desk") == 1 and logged("rung the seed bell already"), "the million is paid once")
world({ at = key("Hollowroot Gate"), bell = "bought", warp = false })
G.command("bell"); run(400)
ok(W.bell == "rung" and count("give 1000000 zenni desk") == 0, "with the bell already bought it goes straight to the prayer")
world({ at = key("Hollowroot Gate") })
G.command("bell"); run(60)
ok(count("give 1000000 zenni desk") == 0 and logged("has nothing for you"), "already done: nothing is paid")

-- ---------------------------------------------------------------- The Empty Cradle
world({ unread = true })
G.command("start"); run(6000)
ok(W.stage == "finished" and logged("The Empty Cradle is done"), "dr2 start: the whole quest, from the archive to the keeper's thanks (stage " .. W.stage .. ")")
ok(count("say nakoru") >= 2 and count("look wall") == 1, "a shut vault door sends it to the archive wall once")
ok(count("cut graft") == 4, "four grafts cut, once each")
ok(W.rung == "312", "the bell is struck three, one, two")
ok((W.steps or 0) == #G.dirs(G.ROUTES.escort[2]), "the hermit followed every step to the tree")
ok(count("kill grafted") == 2, "the contact's demon and Gaharu's new graft are both cut down")
ok(not G.run().active, "and it stops at the end")

world({ stage = "leads", inv = { ["the tide bell"] = true, ["the commander's ledger"] = true, ["a temple token"] = true } })
G.command("leads"); run(900)
ok(count("kill kraken") == 0 and count("kill dorrow") == 0 and carrying("the sap soaked cutting"), "leads already in the pack are skipped")

world({ stage = "leads", inv = { ["the tide bell"] = true, ["the commander's ledger"] = true, ["a keeper's pruning blade"] = true },
  cut = { crown = true, bough = true } })
G.command("leads"); run(900)
ok(carrying("the sap soaked cutting") and count("burn incense") == 0, "with the blade in hand no incense; grafts already cut are passed")

local stair = key("Fourth Tower Post")
world({ stage = "leads", inv = { ["the tide bell"] = true, ["the sap soaked cutting"] = true }, shut = { [stair] = 5 }, busy = 3 })
G.command("leads"); run(1200)
ok(carrying("the commander's ledger"), "a shut tower door and a fight on the way are waited out")

for _, s in ipairs({ "pool", "nursery", "report" }) do
  world({ stage = s, laid = s == "nursery" })
  G.command("start"); run(1200)
  ok(W.stage == "finished", "carries on from the token's step: " .. s)
end
world({ stage = "finished" })
G.command("start"); run(60)
ok(logged("The Empty Cradle is done") and count("say nakoru") == 0, "finished already: it says so and stops")

-- 29 December 2026: Stu dead too, a page it didn't know, and `pursue keeper` found a groundskeeper
world({ stage = "account" })
G.command("start"); run(300)
ok(logged("The Empty Cradle is done") and count("kill kraken") == 0 and count("use wrapper") == 0, "the token's page after Majin Stu: finished, no trip to the Kraken")
world({ stage = "odd" })
G.command("start"); run(300)
ok(logged("Second inquiry: complete") and count("kill kraken") == 0 and not G.run().active, "a finished page it doesn't know: says so, never starts the leads over")
world({ stage = "report", stray = true, at = "Arena" })
G.command("start"); run(600)
ok(W.stage == "finished" and count("use wrapper") == 1, "another keeper nearby: travels to Hollowroot for the temple's own")
world({ stage = "leads", stray = true, dead = { kraken = true },
  inv = { ["the sap soaked cutting"] = true, ["the commander's ledger"] = true } })
G.command("leads"); later(400, function() W.dead.kraken = nil end); run(900)
ok(carrying("the tide bell") and logged("The Kraken is out"), "an ordinary Kraken's trail is not the one: it waits for the lair's")

-- ---------------------------------------------------------------- Gaharu again
world({ stage = "account", stray = true, at = "Arena", brawl = 3 })
G.command("gaharu"); run(900)
ok(count("use wrapper") == 4, "in a fight the wrapper waits")
ok(logged("Loot: Saplight [Set]") and not logged("Gaharu is gone"), "nobody by that name mid-fight is not the end of it: it stays and loots")
ok(W.prepared and W.dead.gaharu and logged("Gaharu is dead"), "dr2 gaharu: soaked, grafted and killed")
ok(count("kill grafted") == 1 and count("say report") == 0 and not G.run().active, "his new graft is cut down, and no report this time")
-- 29 December 2026: `pursue keeper` from the clan hall found the Naga Script Keeper, deep in the Naga Marsh,
-- where the wrapper doesn't work
world({ stage = "account", stray = true, at = "Arena" })
G.command("gaharu"); run(900)
local first
for _, c in ipairs(sent) do if c == "use wrapper" or c == "pursue keeper" then first = first or c end end
ok(first == "use wrapper" and W.dead.gaharu, "outside Hollowroot it never pursues a keeper: the wrapper first")
world({ stage = "account", at = key("Court of the Tree") })
room(); pump()
G.command("gaharu"); run(900)
ok(count("use wrapper") == 0 and W.dead.gaharu, "already in Hollowroot: no trip")
world({ stage = "account", at = "Antechamber of Sacred Script", brawl = 2 })
G.command("gaharu"); run(900)
ok(count("crecall") == 3 and count("use wrapper") == 2 and W.dead.gaharu, "where the wrapper is refused: clan recall (after the fight), then on")
world({ stage = "account", at = "Antechamber of Sacred Script", clanless = true })
G.command("gaharu"); run(300)
ok(logged("doesn't work here") and not G.run().active and count("crecall") < 4, "no clan recall: says why and stops")
-- a rival pulls you out to a planet, wherever you are: beaten first, then all of it again from there
local RIVALS = {
  { "The sky splits open as Doppel the Changeling crashes down upon you, wreathed in a blazing aura!", "Doppel the Changeling", "use wrapper" },
  { "Slenk the Konatsu flies out of nowhere and attacks you!", "Slenk the Konatsu", "say nakoru" },
  -- the nemesis: the game cuts this line in the middle of the name
  { "The air falls deathly still. A crushing killing intent washes over you as Khonsu the Sphinxian ", "Khonsu the Sphinxian", "soak cutting" },
  { "The sky splits open as Vala the Human crashes down upon you, wreathed in a blazing aura!", "Vala the Human", "look token" },
}
for _, r in ipairs(RIVALS) do
  world({ stage = "account" })
  local plain, jumped, during, up = respond, false, 0, false
  local key1 = r[2]:match("^%S+"):lower()
  respond = function(c)
    if up and c ~= "kill " .. key1 then during = during + 1 end
    if c == r[3] and not jumped then
      jumped, up = true, true
      W.soaked, W.prepared, W.at = nil, nil, "a lush forest"
      say(r[1]); room(); say("You are attacked and lose the trail!", "[Target: " .. r[2] .. "] [Rage: 0%]")
      for t = 5, 45, 5 do later(t, function() say("[Target: " .. r[2] .. "] [Rage: 20%]") end) end
      return later(50, function() up = false; dead(r[2]) end)
    end
    return plain(c)
  end
  G.command("gaharu"); run(1500)
  respond = plain
  ok(jumped and during == 0 and count("kill " .. key1) == 1, "a rival at `" .. r[3] .. "`: fought back once, nothing else sent meanwhile")
  ok(W.prepared and W.dead.gaharu and logged("Loot: Saplight [Set]") and not logged("stopped"), "  then on to Gaharu, killed and looted")
end
world({ stage = "account" })
G.command("gaharu"); run(5); G.line(RIVALS[1][1]); run(20)
ok(count("kill doppel") == 2, "a rival with no fight prompt is attacked again")
G.command("stop"); G.line("Doppel the Changeling is dead!  R.I.P."); local n0 = #sent; run(60)
ok(#sent == n0, "dr2 stop during a rival: it doesn't start again")

world({ stage = "account", dead = { gaharu = true } })
G.command("gaharu"); later(600, function() W.dead.gaharu = nil end); run(1500)
ok(W.prepared and W.dead.gaharu and count("soak cutting") == 1, "Gaharu not up: waits at the pool and soaks only once he is")
world({ stage = "account", dead = { gaharu = true } })
G.command("gaharu"); run(200)
W.at = "Arena"; respond("look"); G.line("Santa's Village"); G.line("Status:  Normal"); W.dead.gaharu = nil; run(200)
ok(logged("no longer waiting for Gaharu") and count("soak cutting") == 0 and not G.run().active, "you leave the pool: it stops waiting")
world({ stage = "account", mute = 2 })
G.command("gaharu"); run(900)
ok(count("use wrapper") == 3 and W.dead.gaharu, "a wrapper that isn't answered in time (a fight) is tried again")
world({ stage = "account", mute = 99 })
G.command("gaharu"); run(300)
ok(count("use wrapper") == 5 and logged("took you nowhere"), "but not for ever")
world({ stage = "account", dry = true })
G.command("gaharu"); run(900)
ok(count("kill gaharu") == 0 and logged("I left Gaharu alone"), "a cutting that didn't take: no fight")
world({ stage = "leads" })
G.command("gaharu"); run(300)
ok(count("soak cutting") == 0 and logged("finish The Empty Cradle first"), "dr2 gaharu before the quest is done says so")

world({ at = key("Hollowroot Gate"), warp = false, stage = "word" })
W.at = "Somewhere else"
G.command("start"); run(60)
ok(logged("do dr2 bell first") and not G.run().active, "a wormhole that won't open says to do dr2 bell first")

-- ---------------------------------------------------------------- the old fisher
world({ fisher = "new", tide = 3 })
G.command("fisher"); run(2500)
ok(W.fisher == "done" and logged("Saltkettle fishes the deep again"), "dr2 fisher: net, bait, tide and Kraken")

-- ---------------------------------------------------------------- Camp Blackgut
world({ stage = "finished", guard = true })
G.command("camp"); run(3000)
ok(W.camp == "discharged" and logged("Camp Blackgut is done"), "dr2 camp: from the shipping book to Gubb's discharge (" .. tostring(W.camp) .. ")")
ok(not W.guard and count("sign book") == 1 and count("stamp tag") == 1, "the wall guard is fought off, one uniform and one tag")
ok(count("palm card") == 2 and count("insult hask") == 1, "two palmed cards, one insult")
ok(not W.caught, "the corridor is walked past empty posts only")
ok(count("kill stu") == 0 and not G.run().active, "it stops before the raid boss")
G.command("stu"); run(600)
ok(W.told and logged("the temple keeper knows"), "dr2 stu: three shapes, then the report to the keeper")
ok(logged("Loot: Saplight [Set]"), "and his loot is named")
-- again, once the keeper has the account: the tag says so, and he comes back with the other bosses
local reports = count("say report")
LOG = ""; G.command("stu"); run(3000)
ok(W.told and W.kills == 2 and count("say report") == reports, "dr2 stu again: waits for him, a second fight and no second report")
ok(logged("dr2 stu fights him again") and logged("isn't here: waiting") and not G.run().active, "  and it says so")
-- from a world that loses the trail before the first step: travel to the camp, don't keep pursuing
world({ stage = "finished", camp = "discharged", faint = true, at = "Arena", inv = DRESSED })
G.command("stu"); run(900)
ok(W.told and not logged("Couldn't reach"), "dr2 stu from Federation HQ: the trail is lost at once, so it travels to the camp")
ok(count("pursue gubb") == 2, "  after one pursue, not five (" .. count("pursue gubb") .. ")")
-- dead, but the keeper hasn't heard yet: the report first, no fight
world({ stage = "finished", camp = "stuDead", stu = true, at = key("Blackgut Gate"), inv = DRESSED })
G.command("stu"); run(600)
ok(W.told and count("kill stu") == 0, "Stu dead and not reported: only the report")
-- the answer to `get all` comes late after a big combo
world({ stage = "finished", camp = "discharged", lag = 7, at = key("Blackgut Gate"), inv = DRESSED })
LOG = ""; G.command("stu"); run(600)
ok(logged("Loot: Saplight [Set]") and W.told, "loot that comes seven seconds late is still named")

for job in pairs(AFTER) do
  local inv = { ["a collar tag"] = true, ["a Gendarmerie uniform"] = true }
  world({ at = key("Blackgut Gate"), camp = job, inv = inv, ev = {}, charge = true })
  G.command("camp"); run(3000)
  ok(W.camp == "discharged" and count("sign book") == 0, "carries on from the tag's job: " .. job)
  world({ camp = job, over = true, inv = inv, ev = {} })
  if job ~= "evidence" then
    G.command("status")                      -- makes this character's entry, whatever its name here
    local who = next(G.progress)
    assert(who, "no entry for the character")
    WHO = who
    G.progress[who].camp = job
    G.command("camp"); run(3000)
    ok(W.camp == "discharged", "job done but the tag still names it, on to the next captain: " .. job)
  end
end
world({ at = key("Blackgut Gate"), camp = "stew", calm = true, inv = DRESSED })
G.command("camp"); run(400)
ok(count("insult gubb") == 1 and W.camp ~= "stew", "a pot that angers nobody: Gubb is insulted in his store")
world({ at = key("Blackgut Gate"), camp = "latrine", inv = DRESSED })
G.command("camp"); run(600)
ok(W.camp ~= "latrine", "no charge in hand: a fresh one from Brunt")
world({ at = key("Blackgut Gate"), camp = "cards", inv = DRESSED })
G.command("stu"); run(60)
ok(logged("until the captains are done") and count("kill stu") == 0, "dr2 stu waits for the discharge")

-- ---------------------------------------------------------------- Tamagami Number Two
for _, h in ipairs({ { "warmR", "gold" }, { "warmL", "coldL" }, { "coldR", "coldR" } }) do
  world({ inv = DRESSED, hints = h })
  LOG = ""; G.command("tamagami"); run(600)
  ok(W.tamas == 1 and W.right == 2 and not W.wrong and not W.missed, "dr2 tamagami: both fists answered right (" .. h[1] .. ", " .. h[2] .. ")")
  ok(logged("Tamagami Number Two is dead. Loot: Saplight [Set]") and not G.run().active, "  his loot is named, and it stops")
end
ok(count("sign book") == 0 and count("knock capstone") == 1, "  one knock, no new uniform")
LOG = ""; G.command("tamagami"); run(3000)
ok(W.tamas == 2 and logged("isn't here: waiting") and count("knock capstone") == 1, "again, from the vault: waits for him there")
world({ inv = DRESSED, open = true })
G.command("tama"); run(600)
ok(W.tamas == 1, "the well stands open already: down all the same")
world({ inv = DRESSED, log = {} })
G.command("tamagami")
local first, last
for s = 1, 600 do
  run(1)
  local e = 0
  for _, c in ipairs(W.log) do if c == "e" then e = e + 1 end end
  if e > 0 then first = first or s end
  if e >= 20 then last = last or s end
end
ok(first and last == first and count("e") == 20 and W.tamas == 1, "the road through the camp: all twenty moves at once")
world({ inv = DRESSED, jump = "K5,0,0" })
G.command("tamagami"); run(700)
ok(not W.jump and W.tamas == 1 and count("e") == 20 + 23, "jumped halfway: waits the fight out, then goes on (" .. count("e") .. " moves)")
world({ inv = DRESSED, at = key("Blackgut Gate") }); W.shut[key("Old Well Yard")] = 1e9
LOG = ""; G.command("tamagami"); run(900)
ok(logged("The way on to Old Well Yard stays shut") and not G.run().active, "the road is shut: gives up and says so")
world({ })
G.command("tamagami"); run(900)
ok(W.tamas == 1 and count("sign book") == 1 and count("stamp tag") == 1 and count("forge order") == 0, "no uniform: fetches it and the tag, then the vault, no captain's job")

-- ---------------------------------------------------------------- the commands
world()
G.command("start"); run(20)
local n = #sent
G.command("stop"); run(60)
ok(#sent == n and logged("Stopped"), "dr2 stop: nothing more is sent")
G.command("attack", "de"); ok(G.attack == "de", "dr2 attack"); G.command("attack", "kill")
G.command("travel", "x;y"); ok(G.travel == "x;y", "dr2 travel"); G.command("travel", "use wrapper;w;enter")
G.command("start"); G.line("You are dead!  You are sent to the Next Dimension.")
ok(not G.run().active, "death stops it")
LOG = ""; G.command("help"); ok(logged("dr2 bell") and logged("dr2 camp") and logged("dr2 travel <cmds>"), "dr2 help")
if not rawget(_G, "mud") then ok(together >= 20, "the moves of a walk go out together (" .. together .. ")") end
print("All DR2 tests passed")
