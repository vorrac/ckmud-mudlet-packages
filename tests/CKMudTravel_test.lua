-- tools/shared/CKMudTravel.lua: portal instead of instant transmission for Kaio-shin and Demons.
-- Run from the repo root: lua tests/CKMudTravel_test.lua
local function ok(cond, what) assert(cond, what); print("OK  " .. what) end
local files, trig = {}, nil
function getMudletHomeDir() return "/home" end
io.exists = function(p) return files[p] ~= nil end
function table.save(p, t) local c = {}; for k, v in pairs(t) do c[k] = v end; files[p] = c end
function table.load(p, into) for k, v in pairs(files[p] or {}) do into[k] = v end end
local killed = {}
function tempRegexTrigger(pattern, fn) trig = { pattern = pattern, fn = fn, id = #killed + 100 }; return trig.id end
function killTrigger(id) killed[#killed + 1] = id end
local function load_() CKMudTravel = nil; dofile("tools/shared/CKMudTravel.lua"); return CKMudTravel end
local function score(r) line = "Race: " .. r .. "    "; matches = { "Race:" }; trig.fn() end

-- unknown race: instant transmission as it was
local T = load_()
ok(T.cmd("focus 'instant' bulma") == "focus 'instant' bulma", "race unknown: instant transmission")
ok(T.cmd("it innkeeper") == "it innkeeper" and T.cmd("recall") == "recall", "other commands untouched")

-- the MSDP package's race (from score)
MSDP = { Player = { race = "Kaio-shin" } }
ok(T.cmd("focus 'instant' bulma") == "focus 'portal' bulma", "Kaio-shin: portal")
ok(T.cmd("it innkeeper") == "focus 'portal' innkeeper", "it <target> too")
ok(T.cmd("focus instant king kai") == "focus 'portal' king kai", "focus instant without quotes, a two-word target")
ok(T.cmd("pursue gravedigger") == "pursue gravedigger" and T.cmd("recall") == "recall", "the rest of a path untouched")
MSDP.Player.race = "Demon"
ok(T.cmd("focus 'instant' gine") == "focus 'portal' gine", "Demon: portal")
for _, r in ipairs({ "Icer", "Saiya-jin", "Human", "Majin", "Namek", "Half-Breed" }) do
  MSDP.Player.race = r
  ok(T.cmd("focus 'instant' gine") == "focus 'instant' gine", r .. ": instant transmission")
end
MSDP = nil

-- the score line, remembered for the next login (no MSDP package: the CKMud clients)
score("Kaio-shin")
ok(T.cmd("focus 'instant' roshi") == "focus 'portal' roshi" and files["/home/ckmud_race.lua"].race == "Kaio-shin", "Race: Kaio-shin from score: portal, saved")
T = load_()
ok(T.race == "Kaio-shin" and T.cmd("it roshi") == "focus 'portal' roshi", "after a restart: still portal")
score("Saiya-jin")
ok(T.cmd("it roshi") == "it roshi", "remort to Saiya-jin: instant transmission again")
-- the old CK script's score line: "Race: Kaio-shin    <Red>Error: Race Change from nil..."
line = "Race: Kaio-shin    <Red>Error: Race Change from nil"; matches = nil; trig.fn()
ok(T.race == "Kaio-shin", "the race word only, from the old CK score line")

-- a client with no tempRegexTrigger: a plain tempTrigger instead
do
  local saveRegex, plain = tempRegexTrigger, nil
  tempRegexTrigger = nil
  function tempTrigger(text, fn) plain = { text = text, fn = fn }; return 7 end
  local keep = CKMudTravel; CKMudTravel = nil
  dofile("tools/shared/CKMudTravel.lua")
  ok(plain and plain.text == "Race:" and CKMudTravel.trigger == 7, "no tempRegexTrigger: tempTrigger on \"Race:\"")
  line = "Race: Demon"; plain.fn()
  ok(CKMudTravel.cmd("it gine") == "focus 'portal' gine", "  and its score line still gives portal")
  CKMudTravel.sawRace("Kaio-shin")
  tempRegexTrigger, tempTrigger, CKMudTravel = saveRegex, nil, keep
end

-- a second package loads the same version: one trigger, the first copy stays
local first, ntrig = CKMudTravel, trig
dofile("tools/shared/CKMudTravel.lua")
ok(CKMudTravel == first and trig == ntrig, "loaded twice: installed once")

-- a newer version loading in the same session (an update) replaces the old copy and its trigger
CKMudTravel.version = 0
local oldId = CKMudTravel.trigger
dofile("tools/shared/CKMudTravel.lua")
ok(CKMudTravel ~= first and killed[#killed] == oldId and CKMudTravel.race == "Kaio-shin", "newer copy: takes over, old trigger killed, race kept")
T = CKMudTravel

-- what each teleport says
ok(T.arrived("You step through the portal.") and T.arrived("You touch two fingers to your forehead and disappear suddenly."), "arrived: both teleports")
ok(T.failed("You lost your concentration!") and T.failed("You failed.") and not T.failed("You fail to notice"), "failed: both teleports")

-- ---------------------------------------------------------------- the real iOS shim (CK clients)
local SHIM = (os.getenv("HOME") or "") ..
  "/Workspaces/Personal/CKMud-2D-iPhone-handoff/ios/CKMudCore/Sources/CKMudCore/Plugins/Resources/mudlet-shim.lua"
local h = _VERSION ~= "Lua 5.1" and io.open(SHIM)   -- the iOS shim is Lua 5.4 code
if not h then print("CKMudTravel on the client shim: SKIPPED (no shim at " .. SHIM .. ")"); print("CKMudTravel: ALL PASSED"); return end
local shimSrc = h:read("*a"); h:close()
local mine = assert(io.open("tools/shared/CKMudTravel.lua")):read("*a")
if _VERSION ~= "Lua 5.4" then
  shimSrc = shimSrc:gsub('for l in s:gmatch%("%[%^\\n%]%+"%) do\n(%s+)l = l:gsub', 'for l0 in s:gmatch("[^\\n]+") do\n%1local l = l0:gsub')
end
local realIo, realPrint = io, print
CKMudTravel, MSDP, msdp, getMudletHomeDir, tempRegexTrigger, killTrigger = nil, nil, nil, nil, nil, nil
local stored, regex = {}, {}
mud = setmetatable({
  _saveTable = function(p, data) stored[p] = data; return true end,
  _loadTable = function(p) return stored[p] end,
}, { __index = function(_, k) if type(k) == "string" and k:sub(1, 1) == "_" then return function() end end end })
assert(load(shimSrc, "=Lua54MudletShim"))()
print = realPrint
local shimRegex = mud.triggerRegex   -- the shim's own; record what goes through it
mud.triggerRegex = function(p, fn) regex[#regex + 1] = { p = p, fn = fn }; return shimRegex(p, fn) end
assert(load(mine, "=CKMud travel"))()
ok(CKMudTravel and #regex == 1 and CKMudTravel.cmd("focus 'instant' bulma") == "focus 'instant' bulma", "iOS shim: installs, one score trigger, race unknown: instant")
line = "Race: Kaio-shin    "; matches = { "Race:" }; regex[1].fn()
ok(CKMudTravel.cmd("focus 'instant' bulma") == "focus 'portal' bulma", "iOS shim: Race: Kaio-shin from score: portal")
ok(stored["/profile/ckmud_race.lua"] ~= nil, "iOS shim: the race is saved")
CKMudTravel = nil
assert(load(mine, "=CKMud travel"))()
ok(CKMudTravel.race == "Kaio-shin" and CKMudTravel.cmd("it innkeeper") == "focus 'portal' innkeeper", "iOS shim: after a restart the saved race still gives portal")
io = realIo
print("CKMudTravel: ALL PASSED")
