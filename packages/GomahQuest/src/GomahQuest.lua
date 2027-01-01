-- GomahQuest: Glorio's quest against King Gomah, in the Third Demon Realm. Type `gom help`.
-- Glorio (Glorio's Corner, the Rust Market) sends you, one job at a time:
--   five demon thieves in the back streets east of the market
--   Neva, the old Namekian behind the smelliest door in the slums: first his spectacles (somewhere
--     in the slums), then the Three-Star Ball (Tamagami Number Three, Abandoned Village, Kadan
--     Castle), then Majin Kuu at the Ambush Rocks, then three seal fragments to `sift` (the back
--     street rubble, the slum ruins, the badlands crater), and `say forge`: the palace seal
--   the palace hatch north up the Hatch Road (`unseal hatch`), and the three Third Eye conduits
--     (`smash conduit` in the Hall of Mirrors, the Barracks, the East Tower; each calls the guards)
--   Majin Duu at the lab door (`say chocolate` with a slab from the scrap peddler, then the fight)
--     and Dr. Arinsu in her lab (`say deal`, then the fight): her keycard
--   the three pieces of the gallery key: the Bow in the portrait where the King shares (inspect
--     portrait, cut portrait), the Teeth in a crunchy cake (search cake in the King's Snack Pantry),
--     the Shaft swallowed by the prisoner (kill the Honour Warden, unchain prisoner)
--   the royal blacksmith (east wing) mends it for anyone in a palace guard visor who says
--     `collar toss`; then Degesu at the throne room doors, King Gomah, and Glorio's reward
--
-- All of it comes from Vorricer's own runs (10-26 December 2026 logs): the lines, the
-- commands and the walks. The map is the room names and exits seen on those walks; a walk checks
-- each room's name (the line above "Status:") as it goes. MSDP only names the character, so each
-- one keeps its own progress.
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

gomah = gomah or {}
local G = gomah
-- reinstalled or updated mid-run: the old copy's timers and triggers would still fire into this one
-- (2026-12-20: an old timer stopped a new xmas run). Each copy keeps the ones it makes and the next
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
G.VERSION = "1.4.2"

G.attack = G.attack or "kill"        -- starts each fight: `<attack> <keyword>`
G.chocolate = G.chocolate ~= false -- buy a slab (50,000 tokens) and `say chocolate` to Majin Duu
G.powerups = G.powerups or 2       -- `powerup` this often before the King (each about +25% powerlevel, -25% ki)
if G.heal == nil then G.heal = 40 end -- BossHelpers' `boss vitamin at` during the King's fight (false: leave it)
G.suppress = G.suppress ~= false   -- `suppress 1` through Kadan Castle, so Juggernaut leaves you be
local FILE = (type(getMudletHomeDir) == "function" and getMudletHomeDir() or ".") .. "/gomahquest.lua"
G.progress = G.progress or {}      -- [character] = { sift = {}, conduits = {}, hatch = true, ... }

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
local function info(color, msg) out("\n<" .. color .. ">[gom] " .. msg .. "\n") end
G.info = info
local function save()
  if type(table.save) == "function" then
    pcall(table.save, FILE, { attack = G.attack, chocolate = G.chocolate, suppress = G.suppress, progress = G.progress,
      powerups = G.powerups, heal = G.heal })
  end
end
do
  local t = {}
  if type(table.load) == "function" and fileExists(FILE) then pcall(table.load, FILE, t) end
  if t.attack then G.attack = t.attack end
  if t.chocolate ~= nil then G.chocolate = t.chocolate end
  if t.powerups then G.powerups = t.powerups end
  if t.heal ~= nil then G.heal = t.heal end
  if t.suppress ~= nil then G.suppress = t.suppress end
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
-- The room name: the line just before "Status:" in every room the game shows (MSDP no longer sends it)
local function roomName() return G.where end
local function mine()
  local who = me() or "?"
  G.progress[who] = G.progress[who] or {}
  local p = G.progress[who]
  p.sift, p.conduits = p.sift or {}, p.conduits or {}
  return p
end

-- ---------------------------------------------------------------- the map
-- Outside: every room name is its own (the Hatch Road aside: walked north to the Palace Hatch).
local MAP = {}
local OUTSIDE = {
  ["Glorio's Corner"] = { n="Junk Dealers", w="Lantern Stalls" },
  ["Lantern Stalls"] = { e="Glorio's Corner", n="Rust Market Square", s="Leaning Shacks", w="Rust Market South Row" },
  ["Junk Dealers"] = { e="Rust Market East Row", n="Rust Market North Row", s="Glorio's Corner", w="Rust Market Square" },
  ["Rust Market Square"] = { e="Junk Dealers", n="Rust Market Gate", s="Lantern Stalls", w="Rust Market West Row" },
  ["Rust Market East Row"] = { e="Back Street Bend", n="Spice Stalls", w="Junk Dealers" },
  ["Rust Market North Row"] = { e="Spice Stalls", s="Junk Dealers", w="Rust Market Gate" },
  ["Rust Market South Row"] = { e="Lantern Stalls", n="Rust Market West Row" },
  ["Rust Market West Row"] = { e="Rust Market Square", n="Warp Landing", s="Rust Market South Row" },
  ["Rust Market Gate"] = { e="Rust Market North Row", n="Palace Hatch", s="Rust Market Square", w="Warp Landing" },
  ["Warp Landing"] = { e="Rust Market Gate", s="Rust Market West Row" },
  ["Spice Stalls"] = { s="Rust Market East Row", w="Rust Market North Row" },
  ["Back Street Bend"] = { e="Shuttered Lane", n="Back Street Mouth", s="Rag Market", w="Rust Market East Row" },
  ["Back Street Mouth"] = { e="Crooked Alley", s="Back Street Bend" },
  ["Crooked Alley"] = { e="Pickpocket Row", s="Shuttered Lane", w="Back Street Mouth" },
  ["Pickpocket Row"] = { s="Back Street Rubble", w="Crooked Alley" },
  ["Back Street Rubble"] = { n="Pickpocket Row", s="Thieves Corner", w="Shuttered Lane" },
  ["Shuttered Lane"] = { e="Back Street Rubble", n="Crooked Alley", s="Dead End Alley", w="Back Street Bend" },
  ["Rag Market"] = { e="Dead End Alley", n="Back Street Bend" },
  ["Dead End Alley"] = { e="Thieves Corner", n="Shuttered Lane", w="Rag Market" },
  ["Thieves Corner"] = { n="Back Street Rubble", w="Dead End Alley" },
  ["Leaning Shacks"] = { e="Slum Gutter", n="Lantern Stalls", s="Slum Crossing", w="Slum Steps" },
  ["Slum Steps"] = { e="Leaning Shacks", s="Patchwork Huts" },
  ["Slum Gutter"] = { e="Washing Lines", s="Smoke Alley", w="Leaning Shacks" },
  ["Washing Lines"] = { e="Slum Well", s="Broken Fountain", w="Slum Gutter" },
  ["Slum Well"] = { s="Slum Stairs", w="Washing Lines" },
  ["Slum Crossing"] = { e="Smoke Alley", n="Leaning Shacks", s="Tin Roofs", w="Patchwork Huts" },
  ["Smoke Alley"] = { e="Broken Fountain", n="Slum Gutter", s="Mud Square", w="Slum Crossing" },
  ["Broken Fountain"] = { e="Slum Stairs", n="Washing Lines", s="Neva's Door", w="Smoke Alley" },
  ["Slum Stairs"] = { n="Slum Well", w="Broken Fountain" },
  ["Patchwork Huts"] = { e="Slum Crossing", n="Slum Steps", s="Rat Lane", w="Slum Outskirts" },
  ["Slum Outskirts"] = { e="Patchwork Huts", n="Badlands Rise", s="Badlands Pass", w="Badlands Gully" },
  ["Tin Roofs"] = { e="Mud Square", n="Slum Crossing", s="Slum Edge", w="Rat Lane" },
  ["Mud Square"] = { e="Neva's Door", n="Smoke Alley", s="Boarded Doors", w="Tin Roofs" },
  ["Neva's Door"] = { e="Neva's Hideout", n="Broken Fountain", s="Slum Ruins", w="Mud Square" },
  ["Neva's Hideout"] = { w="Neva's Door" },
  ["Rat Lane"] = { e="Tin Roofs", n="Patchwork Huts", s="Collapsed Tenement" },
  ["Collapsed Tenement"] = { e="Slum Edge", n="Rat Lane" },
  ["Slum Edge"] = { e="Boarded Doors", n="Tin Roofs", w="Collapsed Tenement" },
  ["Boarded Doors"] = { e="Slum Ruins", n="Mud Square", w="Slum Edge" },
  ["Slum Ruins"] = { e="Slum Drain", n="Neva's Door", w="Boarded Doors" },
  ["Slum Drain"] = { w="Slum Ruins" },
  ["Badlands Rise"] = { s="Slum Outskirts", w="Bone Field" },
  ["Bone Field"] = { e="Badlands Rise", s="Badlands Gully", w="Cracked Earth" },
  ["Cracked Earth"] = { e="Bone Field", s="Windworn Rocks", w="Red Rock Flats" },
  ["Red Rock Flats"] = { e="Cracked Earth", s="Rust Mesa", w="Badlands Trail" },
  ["Badlands Trail"] = { e="Red Rock Flats", s="Dust Hollow" },
  ["Badlands Gully"] = { e="Slum Outskirts", n="Bone Field", s="Dry Riverbed", w="Windworn Rocks" },
  ["Windworn Rocks"] = { e="Badlands Gully", n="Cracked Earth", s="Vulture Perch", w="Rust Mesa" },
  ["Rust Mesa"] = { e="Windworn Rocks", n="Red Rock Flats", s="Scorched Ridge", w="Dust Hollow" },
  ["Dust Hollow"] = { e="Rust Mesa", n="Badlands Trail", s="Ambush Rocks" },
  ["Badlands Pass"] = { n="Slum Outskirts", s="Badlands Edge", w="Dry Riverbed" },
  ["Dry Riverbed"] = { e="Badlands Pass", n="Badlands Gully", s="Ash Plain", w="Vulture Perch" },
  ["Vulture Perch"] = { e="Dry Riverbed", n="Windworn Rocks", s="Badlands Crater", w="Scorched Ridge" },
  ["Scorched Ridge"] = { e="Vulture Perch", n="Rust Mesa", s="Sand Drifts", w="Ambush Rocks" },
  ["Ambush Rocks"] = { e="Scorched Ridge", n="Dust Hollow", s="Shattered Spire" },
  ["Badlands Edge"] = { n="Badlands Pass", w="Ash Plain" },
  ["Ash Plain"] = { e="Badlands Edge", n="Dry Riverbed", w="Badlands Crater" },
  ["Badlands Crater"] = { e="Ash Plain", n="Vulture Perch", w="Sand Drifts" },
  ["Sand Drifts"] = { e="Badlands Crater", n="Scorched Ridge", w="Shattered Spire" },
  ["Shattered Spire"] = { e="Sand Drifts", n="Ambush Rocks" },
  ["Palace Hatch"] = { s="Rust Market Gate", u="hall:0,0" },
}
for name, ex in pairs(OUTSIDE) do MAP[name] = { name = name, exits = ex } end
-- The Hatch Road: a dozen rooms called Hatch Road and Hatch Road Marker, walked straight through
local ROAD = { ["Rust Market Gate"] = "n", ["Palace Hatch"] = "s" }

-- Inside the palace most rooms share a name, so they go by place: the ground floor (hall:x,y,
-- the Gate to Gomah's Hideout at 0,0) and the throne wing upstairs (wing:x,y, the landing at 0,0).
local function add(id, name, ex) MAP[id] = { name = name, exits = ex } end
local HALL = {
  -- y = 4 .. 0, x = -2 .. 5
  { -2, 4, "West Wing Corridor" }, { -1, 4, "Palace Hall" }, { 0, 4, "Palace Hall" }, { 1, 4, "Grand Stair" },
  { 2, 4, "Palace Hall" }, { 3, 4, "East Wing Corridor" }, { 4, 4, "East Wing Corridor" }, { 5, 4, "East Tower" },
  { -2, 3, "West Wing Corridor" }, { -1, 3, "Palace Hall" }, { 0, 3, "Hall of Mirrors" }, { 1, 3, "Palace Hall" },
  { 2, 3, "Palace Hall" }, { 3, 3, "East Wing Corridor" }, { 4, 3, "East Wing Corridor" }, { 5, 3, "East Wing Corridor" },
  { -2, 2, "West Wing Corridor" }, { -1, 2, "Palace Hall" }, { 0, 2, "Palace Hall" }, { 1, 2, "Palace Hall" },
  { 2, 2, "Palace Hall" }, { 3, 2, "East Wing Corridor" }, { 4, 2, "Collar Toss Court" }, { 5, 2, "East Wing Corridor" },
  { -2, 1, "West Wing Corridor" }, { -1, 1, "Palace Hall" }, { 0, 1, "Palace Hall" }, { 1, 1, "Palace Hall" },
  { 2, 1, "Palace Hall" }, { 3, 1, "East Wing Corridor" }, { 4, 1, "Barracks" }, { 5, 1, "East Wing Corridor" },
  { -2, 0, "West Wing Corridor" }, { -1, 0, "Palace Hall" }, { 0, 0, "Gate to Gomah's Hideout" }, { 1, 0, "Palace Hall" },
  { 2, 0, "Palace Hall" }, { 3, 0, "East Wing Corridor" }, { 4, 0, "East Wing Corridor" }, { 5, 0, "Royal Forge" },
}
-- the exits each room really has (so a walk never tries a wall)
local HALL_EXITS = {
  ["-2,4"] = "esw", ["-1,4"] = "esw", ["0,4"] = "esw", ["1,4"] = "esw", ["2,4"] = "esw",
  ["3,4"] = "esw", ["4,4"] = "esw", ["5,4"] = "sw",
  ["-2,3"] = "nesw", ["-1,3"] = "nesw", ["0,3"] = "nesw", ["1,3"] = "nesw", ["2,3"] = "nesw",
  ["3,3"] = "nesw", ["4,3"] = "nesw", ["5,3"] = "nsw",
  ["-2,2"] = "nesw", ["-1,2"] = "nesw", ["0,2"] = "nesw", ["1,2"] = "nesw", ["2,2"] = "nesw",
  ["3,2"] = "nesw", ["4,2"] = "nesw", ["5,2"] = "nsw",
  ["-2,1"] = "nesw", ["-1,1"] = "nesw", ["0,1"] = "nesw", ["1,1"] = "nesw", ["2,1"] = "nesw",
  ["3,1"] = "nesw", ["4,1"] = "nesw", ["5,1"] = "nsw",
  ["-2,0"] = "new", ["-1,0"] = "new", ["0,0"] = "new", ["1,0"] = "new", ["2,0"] = "new",
  ["3,0"] = "new", ["4,0"] = "new", ["5,0"] = "nw",
}
local STEP = { n = { 0, 1 }, s = { 0, -1 }, e = { 1, 0 }, w = { -1, 0 } }
local inHall = {}
for _, r in ipairs(HALL) do inHall[r[1] .. "," .. r[2]] = true end
-- (the west wing goes on past x = -2; only the way to the lab door is mapped)
for _, r in ipairs(HALL) do
  local x, y = r[1], r[2]
  local ex = {}
  for d in (HALL_EXITS[x .. "," .. y] or ""):gmatch(".") do
    local to = (x + STEP[d][1]) .. "," .. (y + STEP[d][2])
    if inHall[to] then ex[d] = "hall:" .. to end
  end
  add("hall:" .. x .. "," .. y, r[3], ex)
end
MAP["hall:0,0"].exits.d = "Palace Hatch"
MAP["hall:1,4"].exits.u = "wing:0,0"
MAP["hall:-2,2"].exits.w = "Lab Door"
add("Lab Door", "Lab Door", { e = "hall:-2,2", w = "Arinsu's Lab" })
add("Arinsu's Lab", "Arinsu's Lab", { e = "Lab Door" })
local WING = {
  ["0,0"] = { "Throne Wing Landing", { n = "0,1", e = "1,0", w = "-1,0", d = "hall:1,4" } },
  ["0,1"] = { "Statue Walk", { n = "0,2", s = "0,0", e = "1,1", w = "-1,1" } },
  ["0,2"] = { "Statue Walk", { n = "0,3", s = "0,1", e = "1,2", w = "-1,2" } },
  ["0,3"] = { "Grand Statue Walk", { n = "0,4", s = "0,2", e = "1,3", w = "-1,3" } },
  ["0,4"] = { "The Gilded Promenade", { n = "0,5", s = "0,3", e = "1,4", w = "-1,4" } },
  ["0,5"] = { "Throne Room Approach", { n = "0,6", s = "0,4" } },
  ["0,6"] = { "Degesu's Antechamber", { n = "0,7", s = "0,5" } },
  ["0,7"] = { "Throne of the Demon King", { s = "0,6" } },
  ["-1,0"] = { "Servants' Passage", { e = "0,0", n = "-1,1" } },
  ["-1,1"] = { "Hall of Portraits", { e = "0,1", n = "-1,2", s = "-1,0", w = "-2,1" } },
  ["-1,2"] = { "The Painter's Corner", { e = "0,2", n = "-1,3", s = "-1,1", w = "-2,2" } },
  ["-1,3"] = { "Hall of Royal Decrees", { e = "0,3", n = "-1,4", s = "-1,2", w = "-2,3" } },
  ["-1,4"] = { "Hall of Gomah's Greatness", { e = "0,4", s = "-1,3" } },
  ["-2,1"] = { "Prisoner Alcove", { e = "-1,1", n = "-2,2" } },
  ["-2,2"] = { "Hall of Fake Victories", { e = "-1,2", n = "-2,3", s = "-2,1" } },
  ["-2,3"] = { "Dragon Ball Display", { e = "-1,3", s = "-2,2" } },
  ["1,0"] = { "Gallery Landing", { e = "2,0", n = "1,1", w = "0,0" } },
  ["1,1"] = { "Hall of Portraits", { e = "2,1", n = "1,2", s = "1,0", w = "0,1" } },
  ["1,2"] = { "Hall of Fake Victories", { e = "2,2", n = "1,3", s = "1,1", w = "0,2" } },
  ["1,3"] = { "Hall of Royal Decrees", { e = "2,3", n = "1,4", s = "1,2", w = "0,3" } },
  ["1,4"] = { "Hall of Gomah's Greatness", { s = "1,3", w = "0,4" } },
  ["2,0"] = { "The King's Snack Pantry", { n = "2,1", w = "1,0" } },
  ["2,1"] = { "Prisoner Alcove", { n = "2,2", s = "2,0", w = "1,1" } },
  ["2,2"] = { "The Collar Exhibit", { n = "2,3", s = "2,1", w = "1,2" } },
  ["2,3"] = { "Hall of Gomah's Firsts", { s = "2,2", w = "1,3" } },
}
for at, r in pairs(WING) do
  local ex = {}
  for d, to in pairs(r[2]) do ex[d] = to:find(":") and to or ("wing:" .. to) end
  add("wing:" .. at, r[1], ex)
end
G.MAP = MAP

-- The places the quest goes to
local P = {
  glorio = "Glorio's Corner", square = "Rust Market Square", gate = "Rust Market Gate", hatch = "Palace Hatch",
  door = "Neva's Door", neva = "Neva's Hideout", ambush = "Ambush Rocks",
  inside = "hall:0,0", mirrors = "hall:0,3", barracks = "hall:4,1", tower = "hall:5,4", forge = "hall:5,0",
  lab = "Lab Door", arinsu = "Arinsu's Lab",
  painter = "wing:-1,2", pantry = "wing:2,0", alcove = "wing:-2,1", approach = "wing:0,5",
  antechamber = "wing:0,6", throne = "wing:0,7",
}
G.PLACES = P
-- the five thieves roam the back streets
local BACK = { "Back Street Bend", "Back Street Mouth", "Crooked Alley", "Pickpocket Row", "Back Street Rubble",
  "Thieves Corner", "Dead End Alley", "Rag Market", "Back Street Bend", "Shuttered Lane" }
-- Neva's spectacles lie somewhere in the slums (Vorricer found them at the Boarded Doors)
local SLUMS = { "Mud Square", "Boarded Doors", "Slum Edge", "Collapsed Tenement", "Rat Lane", "Tin Roofs",
  "Slum Crossing", "Patchwork Huts", "Slum Steps", "Leaning Shacks", "Slum Gutter", "Smoke Alley",
  "Washing Lines", "Slum Well", "Slum Stairs", "Broken Fountain", "Neva's Door", "Slum Ruins", "Slum Drain" }
-- the three seal fragments, and the three conduits
G.SIFT = { { "ruins", "Slum Ruins" }, { "crater", "Badlands Crater" }, { "rubble", "Back Street Rubble" } }
G.CONDUITS = { { "mirrors", P.mirrors }, { "barracks", P.barracks }, { "tower", P.tower } }
-- the portraits: the one where the King shares has the Bow (it was the east Hall of Fake Victories)
G.PORTRAITS = { "wing:1,2", "wing:-2,2", "wing:-1,1", "wing:1,1", "wing:-1,4", "wing:1,4" }
local PIECES = { "Bow of the Gallery Key", "Teeth of the Gallery Key", "Shaft of the Gallery Key" }
-- Tamagami Number Three, from Kadan Castle's Village Entrance through the tunnel
G.TO_TAMAGAMI = { "e", "n", "n", "w", "n", "n" }
G.FROM_TAMAGAMI = { "s", "s", "e", "s", "s", "w" }

-- Shortest walk: a list of { dir, id }
function G.path(from, to)
  if from == to then return {} end
  local prev, queue, head = { [from] = false }, { from }, 1
  while head <= #queue do
    local n = queue[head]; head = head + 1
    if n == to then
      local p = {}
      while prev[n] do table.insert(p, 1, { prev[n][2], n }); n = prev[n][1] end
      return p
    end
    local dirs = {}
    for d in pairs(MAP[n] and MAP[n].exits or {}) do dirs[#dirs + 1] = d end
    table.sort(dirs)
    for _, d in ipairs(dirs) do
      local nx = MAP[n].exits[d]
      if prev[nx] == nil and MAP[nx] then prev[nx] = { n, d }; queue[#queue + 1] = nx end
    end
  end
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
-- The King punishes healing, so BossHelpers' auto vitamin waits longer while he's fought
local function healLess()
  local BT = rawget(_G, "BossHelpers")
  if not G.heal or type(BT) ~= "table" or not tonumber(BT.vitAt) or BT.vitAt <= G.heal then return end
  run.vitAt = BT.vitAt
  run.vitLow = G.heal
  BT.vitAt = G.heal
end
local function healAgain()
  local BT = rawget(_G, "BossHelpers")
  if run.vitAt and type(BT) == "table" and BT.vitAt == run.vitLow then   -- else you changed it meanwhile
    BT.vitAt = run.vitAt
    if type(BT.save) == "function" then pcall(BT.save) end
  end
  run.vitAt = nil
end
local function clearAll()
  healAgain()
  for k in pairs(run.watch) do unwatch(k) end
  for _, t in pairs(run.timers or {}) do killTimer(t) end
  run.timers = {}
  run.onRoom, run.looking = nil, nil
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
-- every line for `secs` seconds, then cb(lines)
local function listen(secs, cb)
  run.heard = {}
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
  if was and G.suppressed then info("yellow", "Still suppressed: type suppress to power back up") end
end
local function fail(msg) G.stop(true); info("red", msg .. " - stopped (gom start carries on from where you are)") end
G.fail = fail
local function say(msg) info("cyan", msg) end

-- ---------------------------------------------------------------- walking
-- Where we are: the room we walked into, or the only room with this name
local function locate()
  local name = roomName()
  if not name then return nil end
  if run.node and MAP[run.node] and MAP[run.node].name == name then return run.node end
  if MAP[name] then return name end
  local found
  for id, r in pairs(MAP) do
    if r.name == name then
      if found then return nil end
      found = id
    end
  end
  return found
end
G.locate = locate

-- One step: send it, wait for the next room, check its name
local function stepTo(dir, want, done, retry)
  local function arrived()
    run.onRoom = nil
    unwatch("step")
    local name = roomName()
    if want and MAP[want] and name == MAP[want].name then run.node = want
    else run.node = nil end
    after("arrived", 0.2, function() done(name) end)
  end
  run.onRoom = arrived
  watch("step", {
    { "Alas, you cannot go that way...", function() run.onRoom = nil; retry("shut") end },
    { "No way!  You're fighting for your life!", function() run.onRoom = nil; retry("fight") end },
  }, 15, function() run.onRoom = nil; retry("timeout") end)
  send(dir)
end

local LONG = { n = "north", s = "south", e = "east", w = "west", u = "up", d = "down" }
local anchor
local function walkTo(target, done)
  local shut, fights, timeouts, lost, anchored = 0, 0, 0, 0, false
  local step
  local function retry(why)
    if why == "shut" then
      shut = shut + 1
      if shut > 3 then return fail("The way on to " .. MAP[target].name .. " stays shut") end
    elseif why == "fight" then
      fights = fights + 1
      if fights > 60 then return fail("Stuck in a fight on the way to " .. MAP[target].name) end
      after("walk", 4, step)
      return
    else
      timeouts = timeouts + 1
      if timeouts > 2 then return fail("Never saw the next room after " .. tostring(roomName())) end
    end
    after("walk", 1, step)
  end
  step = function()
    if not run.active then return end
    local here = locate()
    if here == target then return done() end
    if not here then
      if anchored then return fail("Lost: " .. tostring(roomName()) .. " is not on the map") end
      anchored = true
      return anchor(step)
    end
    local p = G.path(here, target)
    if not p or not p[1] then return fail("No way from " .. MAP[here].name .. " to " .. MAP[target].name) end
    -- the Hatch Road: straight on until the far end
    if ROAD[here] and ROAD[p[1][2]] then
      local goal, dir, n = p[1][2], ROAD[here], 0
      local function road(name)
        if name == goal then run.node = goal; return step() end
        if name and name:find("^Hatch Road") then
          n = n + 1
          if n > 25 then return fail("The Hatch Road never ended") end
          return stepTo(LONG[dir], nil, road, retry)
        end
        run.node = nil
        step()
      end
      return stepTo(LONG[dir], nil, road, retry)
    end
    -- everything up to the Hatch Road at once (tools/shared/CKMudWalk.lua), then look at the map again
    local moves, rooms, from = {}, {}, here
    for i, s in ipairs(p) do
      if ROAD[from] and ROAD[s[2]] then break end
      moves[i], rooms[i], from = LONG[s[1]], MAP[s[2]].name, s[2]
    end
    run.node = here
    if run.walk then run.walk.stop() end
    run.walk = CKMudWalk({ moves = moves, rooms = rooms, tempTimer = tempTimer, killTimer = killTimer, send = function(c) send(c) end,
      onRoom = function(name, move, good)
        if good then shut, timeouts = 0, 0 end
        local to = run.node and MAP[run.node].exits[move:sub(1, 1)]
        run.node = to and MAP[to] and MAP[to].name == name and to or nil
      end,
      done = function() run.walk = nil; step() end,
      again = function(why)
        if why ~= "lost" then return retry(why) end
        lost = lost + 1
        if lost > 10 then return fail("Lost on the way to " .. MAP[target].name) end
        after("walk", 0.5, step)
      end })
  end
  step()
end
G.walkTo = walkTo

-- `look`, then what is standing here: counts[name] (a "[3] " in front counts 3)
local function scan(names, cb)
  run.looking = {}
  send("look")
  after("scan", 1.5, function()
    local lines = run.looking or {}
    run.looking = nil
    local counts = {}
    for _, l in ipairs(lines) do
      local n, body = l:match("^%[(%d+)%]%s*(.*)$")
      n = tonumber(n) or 1
      body = body or l
      body = body:gsub("^%[%u+%]%s*", "")
      for _, name in ipairs(names) do
        if body:sub(1, #name + 1) == name .. " " and not has(body, " is dead!") and not has(body, " has arrived.")
            and not has(body, " leaves ") then
          counts[name] = (counts[name] or 0) + n
        end
      end
    end
    cb(counts, lines)
  end)
end

-- Kadan Castle: Juggernaut (Hollow Emberway) jumps anyone at full power, so walk it suppressed
local function inKadan()
  local here = roomName() or ""
  return has(here, "Kadan Castle") or has(here, "Abandoned Village")
end
local function suppress(done)
  if not G.suppress or G.suppressed then return done() end
  local tries = 0
  local function ok() G.suppressed = true; after("supp", 0.5, done) end
  local function try()
    tries = tries + 1
    watch("suppress", {
      { "^You suppress your powerlevel to", ok },
      { "You can not suppress your powerlevel any further", ok },
      { "You already suppressed your power level", ok },
      { "You attempt to suppress your powerlevel, but fail to do so.", function()
          if tries >= 10 then
            info("yellow", "Suppress keeps failing: going on at full power (watch out for Juggernaut)")
            return done()
          end
          after("supp", 1, try)
        end },
    }, 5, function() info("yellow", "No answer to suppress: going on"); done() end)
    send("suppress 1")
  end
  try()
end
local function unsuppress(done)
  if not G.suppressed then return done() end
  G.suppressed = false
  watch("suppress", { { "You stop suppressing your powerlevel.", function() after("supp", 0.5, done) end } }, 4, done)
  send("suppress")
end
G.inKadan = inKadan

-- Into the realm from anywhere else: `touch pride` (Pride of King Kadan) lands in Kadan Castle, from where
-- everyone in the realm can be pursued. Without it Duu's Golden Wrapper to Sir Warp's Tail: its west side
-- has three wormholes, the First Demon Realm's two north of the landing, the Second's right beside it and
-- the Third's two south (all three walked in the logs).
local function inRealm()
  local here = roomName() or ""
  if inKadan() or here:find("^Hatch Road") then return true end
  for _, r in pairs(MAP) do if r.name == here then return true end end
  return false
end
G.inRealm = inRealm
-- send `cmd`: moved(room) when a room shows, stuck() when none does
local function hop(cmd, moved, stuck)
  local function off() run.onRoom = nil; unwatch("hop") end
  run.onRoom = function() off(); after("hop", 0.5, function() moved(roomName() or "") end) end
  watch("hop", {
    { "You have not been authorized by Sir Warp to enter here.", function() off(); fail("Sir Warp won't let you into the Third Demon Realm yet") end },
    { "Alas, you cannot go that way...", function() off(); stuck() end },
  }, 5, function() off(); stuck() end)
  send(cmd)
end
local function reach(done)
  if inRealm() then return done() end
  local function nope() fail("Couldn't get to the Third Demon Realm (no Pride of King Kadan or Duu's Golden Wrapper here?): go there first") end
  local function warp()
    hop("use wrapper", function(room)
      if room ~= "Sir Warp's Tail" then return nope() end
      local way, i = { "south", "south", "west", "enter" }, 0
      local function on()
        i = i + 1
        if way[i] then return hop(way[i], on, nope) end
        run.node = nil
        done()
      end
      on()
    end, nope)
  end
  say("To the Third Demon Realm")
  hop("touch pride", function() if inKadan() then done() else warp() end end, warp)
end

-- One fight: `<attack> <keyword>` until one of `names` is dead. absent() when it isn't here.
local function fight(key, names, done, absent)
  local pats = {}
  for _, n in ipairs(names) do pats[#pats + 1] = { n .. " is dead!", function() done() end } end
  local gone = function() if absent then absent() else done() end end
  pats[#pats + 1] = { "They aren't here.", gone }
  pats[#pats + 1] = { "They don't seem to be here.", gone }
  pats[#pats + 1] = { "^[%u][%a' %-]* who%?$", gone }
  pats[#pats + 1] = { "Cannot find the target of your technique!", gone }
  -- never fight suppressed: power back up first
  unsuppress(function()
    watch("fight", pats, 900, function() fail("The fight with " .. names[1] .. " didn't end in 15 minutes") end)
    send(G.attack .. " " .. key)
  end)
end
G.fight = fight

-- Kill every `names` standing here, one at a time
local function clearRoom(names, keys, done)
  local rounds = 0
  local function again()
    rounds = rounds + 1
    if rounds > 30 then return fail("This room never cleared (" .. names[1] .. ")") end
    scan(names, function(counts)
      for _, n in ipairs(names) do
        if (counts[n] or 0) > 0 then
          return fight(keys[n], { n }, function() after("next", 0.5, again) end, function() after("next", 1, again) end)
        end
      end
      done()
    end)
  end
  again()
end

-- What you carry
local CARRY = { "Three Star Dragonball", "Neva's spectacles", "slab of Demon Realm chocolate", "Gendarmerie collar",
  "visor", "Arinsu's lab keycard", PIECES[1], PIECES[2], PIECES[3] }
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

-- pursue someone: done() once we are with them (lines heard on the way go to cb too)
local function pursue(who, label, done, opts)
  opts = opts or {}
  local tries = 0
  local function try()
    tries = tries + 1
    if tries > (opts.tries or 3) then return fail("Couldn't reach " .. label) end
    watch("pursue", {
      { "You have successfully tracked down " .. label .. "!", function() after("there", 1, done) end },
      { "You're already in the same room!!", function() after("there", 0.5, done) end },
      { "You lose the trail.", function() after("pursue", 2, try) end },
      { "You lose " .. label .. "'s ki trail.", function() after("pursue", 3, try) end },
      { "You sense no ki.", function() if opts.missing then opts.missing() else fail("No ki to follow to " .. label) end end },
      { "^You can't seem to sense .* ki from here", function()
          if opts.missing then opts.missing() else fail(label .. " is out of reach from here") end
        end },
      { "You can not concentrate while fighting.", function() after("pursue", 5, try) end },
      { "You are attacked and lose the trail!", function()
          fail("Attacked on the way to " .. label .. (inKadan() and " (Juggernaut? gom suppress on walks Kadan Castle suppressed)" or ""))
        end },
    }, opts.secs or 180, try)
    send("pursue " .. who)
  end
  try()
end

-- Back to Glorio's Corner (from anywhere in the realm; Kadan Castle too)
anchor = function(done)
  say("Finding Glorio to get my bearings")
  local function go()
    pursue("glorio", "Glorio", function() run.node = "Glorio's Corner"; unsuppress(done) end, {
      missing = function() fail("Can't sense Glorio: go to the Rust Market (Third Demon Realm) first") end })
  end
  if inKadan() then return suppress(go) end
  go()
end

-- ---------------------------------------------------------------- the jobs
local glorio, neva, thieves, spectacles, tamagami, kuu, sift, hatch, conduits, duu, arinsu, key
local bow, teeth, shaft, forgeKey, degesu, king, finished

-- Glorio says where you are when you arrive (or on `say progress`)
local GLORIO = {
  { "Five thieves!", function() return neva() end },
  { "of 5 thieves so far", function() return thieves() end },
  { "Neva is handling you now", function() return neva() end },
  { "Neva hides in the slums", function() return neva() end },                     -- thieves done, Neva not met yet
  { "door that smells the worst", function() return neva() end },
  { "Neva needs all three fragments", function() return sift() end },
  { "A palace seal!", function() return hatch() end },
  { "Take the seal to the palace hatch", function() return hatch() end },          -- unconfirmed as a greeting
  { "'smash conduit' in the", function() return hatch() end },                     -- unconfirmed as a greeting
  { "All three conduits!", function() return duu() end },
  { "Majin Duu sits at the lab door", function() return duu() end },
  { "Arinsu's keycard!", function() return key() end },
  { "Still no key?", function() return key() end },
  -- without "Still no key?" before it, the key is whole
  { "Degesu guards the throne room doors", function() mine().key = true; save(); return degesu() end },
  { "A piece of the King's own cape!", function() return finished() end },
  { "The throne is empty, for now", function() return finished() end },
}
local function fromGlorio(lines, asked)
  for i, g in ipairs(GLORIO) do
    if heard(lines, g[1]) then
      if i <= 5 then mine().key, mine().done = nil, nil; save() end   -- the start of the quest: a new round of it
      return g[2]()
    end
  end
  if asked then return fail("Glorio said nothing I know (say progress to him and tell Vorrac what he says)") end
  listen(3, function(more) fromGlorio(more, true) end)
  send("say progress")
end
glorio = function()
  run.stage = "glorio"
  say("To Glorio")
  run.heard = {}
  local function go()
    pursue("glorio", "Glorio", function()
      run.node = "Glorio's Corner"
      listen(2, function(more)
        local lines = run.before or {}
        for _, l in ipairs(more) do lines[#lines + 1] = l end
        run.before = nil
        unsuppress(function() fromGlorio(lines) end)
      end)
    end, { missing = function() fail("Can't sense Glorio: go to the Rust Market (Third Demon Realm) first") end })
    run.before = run.heard
  end
  if inKadan() then return suppress(go) end
  go()
end

-- Five demon thieves, round and round the back streets
thieves = function()
  run.stage = "thieves"
  say("Five demon thieves in the back streets")
  local i, laps, beaten = 0, 0, false
  local loop
  local function lookHere()
    if beaten then unwatch("thieves"); return glorio() end
    scan({ "a demon thief" }, function(counts)
      if (counts["a demon thief"] or 0) > 0 then
        return fight("thief", { "a demon thief" }, function() after("next", 1, lookHere) end, function() after("next", 1, loop) end)
      end
      loop()
    end)
  end
  -- the fifth kill says "Five thieves! Return to Glorio and say progress." (no "5 of 5")
  watch("thieves", {
    { "^(%d) of 5 thieves beaten%.", function(_, n)
      if tonumber(n) >= 5 then beaten = true end
      return "keep"
    end },
    { "^Five thieves!", function() beaten = true; return "keep" end },
  })
  loop = function()
    if beaten then unwatch("thieves"); return glorio() end
    i = i + 1
    if i > #BACK then i, laps = 1, laps + 1 end
    if laps > 12 then return fail("Not five thieves in twelve laps of the back streets") end
    walkTo(BACK[i], lookHere)
  end
  loop()
end

-- Neva: the door, then what he wants next
local function fromNeva(lines)
  if heard(lines, "All three pieces!") then
    listen(4, function(more)
      if heard(more, "The King's own mark") or heard(more, "single seal") then return glorio() end
      fail("Neva didn't forge the seal")
    end)
    return send("say forge")
  end
  if heard(lines, "Kuu's membrane!") or heard(lines, "'sift' in") then return sift() end
  if heard(lines, "Kuu is at the Ambush Rocks") or heard(lines, "Majin Kuu, has been spying") then return kuu() end
  if heard(lines, "say 'ball'") or heard(lines, "Three-Star Ball") then
    if not G.held["Three Star Dragonball"] then return tamagami() end
    listen(4, function(more)
      if heard(more, "Kuu") then return kuu() end
      fail("Neva didn't take the Three-Star Ball")
    end)
    return send("say ball")
  end
  if heard(lines, "The King's own mark") or heard(lines, "Show Glorio") or heard(lines, "Gomah? That brat") then
    return glorio()
  end
  -- nothing said: the fragments are what is left
  local p = mine()
  if p.sift.ruins and p.sift.crater and p.sift.rubble then
    listen(4, function(more)
      if heard(more, "The King's own mark") or heard(more, "single seal") then return glorio() end
      fail("Neva didn't forge the seal")
    end)
    return send("say forge")
  end
  fail("Neva said nothing I know")
end
neva = function()
  run.stage = "neva"
  say("To Neva in the slums")
  walkTo(P.door, function()
    local function enter()
      run.heard = {}
      watch("door", { { "The door is shut tight", function()
        unwatch("step"); run.onRoom = nil
        watch("knock", {
          { "door creaks open", function() after("in", 1, enter) end },
          { "Neva shouts through the door:", function() spectacles() end },
        }, 10, function() fail("Nobody answered Neva's door") end)
        send("knock")
      end } }, 15)
      stepTo("east", P.neva, function(name)
        unwatch("door")
        if name ~= "Neva's Hideout" then return fail("East of Neva's Door wasn't his hideout") end
        local before = run.heard or {}
        listen(2, function(more)
          for _, l in ipairs(more) do before[#before + 1] = l end
          fromNeva(before)
        end)
      end, function() unwatch("door"); fail("Didn't get into Neva's hideout") end)
    end
    enter()
  end)
end

-- His spectacles fell out the window somewhere in the slums (the rats eat everything)
spectacles = function()
  run.stage = "spectacles"
  say("Looking for Neva's spectacles in the slums")
  local i, laps, found = 0, 0, false
  local loop
  watch("specs", { { "Neva's spectacles lie here", function() found = true; return "keep" end } })
  loop = function()
    if found then
      unwatch("specs")
      watch("got", { { "You get Neva's spectacles.", function() after("back", 1, neva) end } }, 6, function()
        found = false
        watch("specs", { { "Neva's spectacles lie here", function() found = true; return "keep" end } })
        loop()
      end)
      return send("get spectacles")
    end
    i = i + 1
    if i > #SLUMS then i, laps = 1, laps + 1 end
    if laps > 6 then return fail("No spectacles in six laps of the slums") end
    walkTo(SLUMS[i], function() after("look", 0.5, loop) end)
  end
  loop()
end

-- The Three-Star Ball: Kadan Castle, the Abandoned Village, Tamagami Number Three
local function walkDirs(dirs, done)
  local moves, fights = {}, 0
  for i, d in ipairs(dirs) do moves[i] = LONG[d] or d end
  run.node = nil
  if run.walk then run.walk.stop() end
  run.walk = CKMudWalk({ moves = moves, tempTimer = tempTimer, killTimer = killTimer, send = function(c) send(c) end,
    done = function() run.walk = nil; done() end,
    again = function(why)
      fights = fights + 1
      if why == "fight" and fights <= 100 then return 4 end
      fail("The walk to Tamagami broke (" .. why .. ")")
    end })
end
local function homeToNeva() anchor(function() neva() end) end
tamagami = function()
  run.stage = "tamagami"
  say("To Kadan Castle for the Three-Star Ball (Tamagami Number Three)")
  run.node = nil
  local function back()
    suppress(function() walkDirs(G.FROM_TAMAGAMI, function()
      watch("tunnel", { { "You step through the portal.", function()
        after("out", 1, function() stepTo("south", nil, homeToNeva, homeToNeva) end)
      end } }, 15, function() fail("The tunnel back to Kadan Castle didn't take me") end)
      send("enter")
    end) end)
  end
  local function village()
    walkDirs(G.TO_TAMAGAMI, function()
      fight("tamagami", { "Tamagami Number Three" }, function()
        watch("ball", { { "You get Three Star Dragonball", function() G.held["Three Star Dragonball"] = true end } })
        send("get drago")
        after("back", 3, function()
          unwatch("ball")
          if not G.held["Three Star Dragonball"] then info("yellow", "No Three Star Dragonball picked up: check the floor") end
          back()
        end)
      end, function() fail("Tamagami Number Three isn't in the Abandoned Village (respawning?)") end)
    end)
  end
  local function throne()
    stepTo("north", nil, function()
      watch("tunnel", { { "You step through the portal.", function() after("in", 1, village) end } }, 15,
        function() fail("No tunnel at Kadan Castle's Village Entrance") end)
      send("enter tunnel")
    end, function() fail("Couldn't go north from King Kadan's throne") end)
  end
  -- King Kadan's throne: the Hall of Judgment throws a pursuit off now and then, so pursue again
  local function king() pursue("king", "King Kadan", throne, { tries = 6 }) end
  local here = roomName() or ""
  -- through Kadan Castle suppressed (Juggernaut); fight() powers back up for Tamagami
  suppress(function()
    if has(here, "Throne Chamber") then return throne() end
    if has(here, "Kadan Castle") then return king() end
    pursue("kadan", "Kadan Noblewoman", king,
      { missing = function() fail("Kadan Castle is out of reach (it needs the way into Kadan Castle)") end })
  end)
end

-- Majin Kuu jumps you at the Ambush Rocks
kuu = function()
  run.stage = "kuu"
  say("Majin Kuu at the Ambush Rocks")
  local waits = 0
  local function look()
    scan({ "Majin Kuu" }, function(counts)
      if (counts["Majin Kuu"] or 0) > 0 then
        return fight("kuu", { "Majin Kuu" }, function() after("back", 2, neva) end, function() after("look", 2, look) end)
      end
      waits = waits + 1
      if waits > 10 then return fail("Majin Kuu never came to the Ambush Rocks") end
      say("No Kuu here yet: waiting for him")
      after("look", 60, look)
    end)
  end
  walkTo(P.ambush, function()
    watch("ambush", { { "Majin Kuu springs out from behind a rock", function() end } })
    after("look", 2, function() unwatch("ambush"); look() end)
  end)
end

-- The three seal fragments
sift = function()
  run.stage = "sift"
  local p = mine()
  for _, s in ipairs(G.SIFT) do
    if not p.sift[s[1]] then
      say("Sifting in the " .. s[2])
      return walkTo(s[2], function()
        watch("sift", {
          { "find a piece of the palace seal", function() p.sift[s[1]] = true; save(); after("next", 1, sift) end },
        }, 6, function()
          info("yellow", "Nothing new in the " .. s[2] .. ": counting it as done")
          p.sift[s[1]] = true; save(); sift()
        end)
        send("sift")
      end)
    end
  end
  say("All three fragments: to Neva for the seal")
  neva()
end

-- Into the palace: the Hatch Road, `unseal hatch` the first time, then up
local function intoPalace(done)
  local here = locate()
  if here and here:find("^[hw][ai][ln][lg]:") or here == "Lab Door" or here == "Arinsu's Lab" then return done() end
  walkTo(P.hatch, function()
    local p = mine()
    local function up()
      stepTo("up", P.inside, function(name)
        if name == "Gate to Gomah's Hideout" then return done() end
        fail("Up from the hatch didn't lead into the palace")
      end, function(why)
        if why == "shut" and not run.unsealed then
          run.unsealed = true
          watch("unseal", { { "hatch grinds open", function() p.hatch = true; save(); after("up", 1, up) end } }, 6,
            function() fail("The palace hatch won't open (do you carry the palace seal?)") end)
          return send("unseal hatch")
        end
        fail("Couldn't go up through the palace hatch")
      end)
    end
    if not p.hatch then
      run.unsealed = true
      watch("unseal", { { "hatch grinds open", function() p.hatch = true; save(); after("up", 1, up) end } }, 6, up)
      return send("unseal hatch")
    end
    up()
  end)
end
hatch = function()
  run.stage = "conduits"
  say("To the palace hatch, then the three conduits")
  intoPalace(conduits)
end

-- `smash conduit`: the alarm brings a captain and two patrols
local GUARDS = { "a Gendarmerie captain", "a Gendarmerie patrol", "a Royal Honour Guard" }
local GUARD_KEYS = { ["a Gendarmerie captain"] = "captain", ["a Gendarmerie patrol"] = "patrol",
  ["a Royal Honour Guard"] = "guard" }
conduits = function()
  run.stage = "conduits"
  local p = mine()
  for _, c in ipairs(G.CONDUITS) do
    if not p.conduits[c[1]] then
      return walkTo(c[2], function()
        watch("smash", {
          { "You smash the conduit apart!", function()
              p.conduits[c[1]] = true; save()
                      after("fight", 1.5, function()
                clearRoom({ "a Gendarmerie captain", "a Gendarmerie patrol" }, GUARD_KEYS, function() after("next", 1, conduits) end)
              end)
            end },
        }, 6, function()
          info("yellow", "No conduit to smash in the " .. MAP[c[2]].name .. ": counting it as done")
          p.conduits[c[1]] = true; save(); conduits()
        end)
        send("smash conduit")
      end)
    end
  end
  say("All three conduits smashed: back to Glorio")
  glorio()
end

-- Majin Duu: a slab of chocolate first (if `gom chocolate on`), then the fight at the lab door
duu = function()
  run.stage = "duu"
  if mine().duu then return arinsu() end
  local function atDoor()
    local waits = 0
    local function look()
      scan({ "Majin Duu" }, function(counts)
        if (counts["Majin Duu"] or 0) == 0 then
          waits = waits + 1
          if waits > 10 then return fail("Majin Duu never came back to the lab door") end
          say("No Majin Duu at the lab door: waiting for him")
          return after("look", 60, look)
        end
        local function hit()
          watch("duuDown", { { "Duu is down and the lab door is open", function() mine().duu = true; save() end } })
          fight("duu", { "Majin Duu" }, function()
            unwatch("duuDown"); mine().duu = true; save(); after("lab", 2, arinsu)
          end, function() after("look", 2, look) end)
        end
        if G.held["slab of Demon Realm chocolate"] then
          G.held["slab of Demon Realm chocolate"] = nil
          watch("choc", { { "Best chocolate!", function() after("hit", 3, hit) end } }, 8, hit)
          return send("say chocolate")
        end
        hit()
      end)
    end
    look()
  end
  local function toDoor() intoPalace(function() walkTo(P.lab, atDoor) end) end
  if G.chocolate and not G.held["slab of Demon Realm chocolate"] then
    say("Buying a slab of chocolate for Majin Duu (gom chocolate off to skip)")
    return walkTo(P.square, function()
      watch("buy", { { "gives you a slab of Demon Realm chocolate", function()
        G.held["slab of Demon Realm chocolate"] = true; after("go", 1, toDoor)
      end } }, 6, function() info("yellow", "No chocolate bought: Majin Duu gets none"); toDoor() end)
      send("buy chocolate")
    end)
  end
  say("Majin Duu at the lab door")
  toDoor()
end

-- Dr. Arinsu: `say deal`, then the fight (a Lab Majin Test Subject joins in): her keycard
arinsu = function()
  run.stage = "arinsu"
  say("Dr. Arinsu in her lab")
  intoPalace(function()
    walkTo(P.arinsu, function()
      watch("card", { { "You receive Arinsu's lab keycard.", function() G.held["Arinsu's lab keycard"] = true end } })
      local function hit()
        fight("arinsu", { "Dr. Arinsu" }, function()
          unwatch("card"); mine().arinsu = true; save(); after("back", 2, glorio)
        end, function() fail("Dr. Arinsu isn't in her lab") end)
      end
      watch("deal", { { "The fee is your life.", function() hit() end } }, 6, hit)
      send("say deal")
    end)
  end)
end

-- The gallery key: three pieces, then the blacksmith
key = function()
  run.stage = "key"
  if mine().key then return degesu() end
  inventory(function()
    if not G.held[PIECES[1]] then return bow() end
    if not G.held[PIECES[2]] then return teeth() end
    if not G.held[PIECES[3]] then return shaft() end
    forgeKey()
  end)
end

-- The Bow: in the portrait where the King shares (inspect portrait, cut portrait)
bow = function()
  run.stage = "bow"
  say("The Bow of the Gallery Key: the portrait where the King shares")
  local i = 0
  local function nxt()
    i = i + 1
    local at = G.PORTRAITS[i]
    if not at then return fail("No portrait where the King shares (inspect portrait in the gallery rooms)") end
    walkTo(at, function()
      watch("portrait", {
        { "^A huge gilded portrait shows (.*)", function(l)
            if has(l, "cake") or has(l, " shar") then
              watch("cut", { { "Bow of the Gallery Key!", function() G.held[PIECES[1]] = true; after("next", 1, key) end } }, 6,
                function() fail("cut portrait didn't give the Bow") end)
              return send("cut portrait")
            end
            after("next", 0.5, nxt)
          end },
      }, 6, nxt)
      send("inspect portrait")
    end)
  end
  intoPalace(function() walkTo(P.painter, function() after("painter", 2, nxt) end) end)
end

-- The Teeth: in a crunchy cake (search cake in the King's Snack Pantry; a servant may call guards)
teeth = function()
  run.stage = "teeth"
  say("The Teeth of the Gallery Key: squashing cakes in the King's Snack Pantry")
  local tries = 0
  local function search()
    tries = tries + 1
    if tries > 80 then return fail("No Teeth in 80 cakes") end
    watch("cake", {
      { "Teeth of the Gallery Key!", function() G.held[PIECES[2]] = true; after("next", 1, key) end },
      { "SCREAMS for the guards", function()
          after("fight", 1.5, function() clearRoom(GUARDS, GUARD_KEYS, function() after("cake", 1, search) end) end)
        end },
      { "You squash a cake. Just cake.", function() after("cake", 2, search) end },
      { "No way!  You're fighting for your life!", function()
          clearRoom(GUARDS, GUARD_KEYS, function() after("cake", 1, search) end)
        end },
    }, 8, search)
    send("search cake")
  end
  intoPalace(function() walkTo(P.pantry, search) end)
end

-- The Shaft: kill the Honour Warden, then `unchain prisoner` (never hit the prisoner: it is lost then)
shaft = function()
  run.stage = "shaft"
  say("The Shaft of the Gallery Key: the Honour Warden, then the prisoner")
  local waits = 0
  local look
  local function unchain()
    watch("unchain", {
      { "Shaft of the Gallery Key!", function() G.held[PIECES[3]] = true; after("next", 2, key) end },
    }, 8, function()
      waits = waits + 1
      if waits > 10 then return fail("The prisoner never gave up the Shaft") end
      say("The prisoner won't come loose yet: waiting for the Honour Warden")
      after("warden", 60, function() look() end)
    end)
    send("unchain prisoner")
  end
  look = function()
    scan({ "The Honour Warden", "the Honour Warden" }, function(counts)
      if (counts["The Honour Warden"] or 0) + (counts["the Honour Warden"] or 0) > 0 then
        return fight("warden", { "the Honour Warden" }, function() after("unchain", 2, unchain) end,
          function() after("unchain", 1, unchain) end)
      end
      unchain()
    end)
  end
  intoPalace(function() walkTo(P.alcove, look) end)
end

-- The royal blacksmith only works for guards: a palace guard visor on (the guards at the hatch drop it),
-- then `say collar toss`. The Gendarmerie collar alone didn't convince him ("It is junk."), so it is only
-- bought (the scrap peddler, `buy collar`, 25,000,000 zenni) if he refuses the visor.
local function needVisor(done)
  if G.held.visor then return done() end
  say("A palace guard visor: fighting the guards at the palace hatch")
  local kills = 0
  watch("visor", { { "^You get (.*visor.*)", function() G.held.visor = true end } })
  local function more()
    if G.held.visor then unwatch("visor"); return done() end
    kills = kills + 1
    if kills > 15 then return fail("No visor from 15 palace guards") end
    scan({ "a palace guard" }, function(counts)
      if (counts["a palace guard"] or 0) == 0 then
        say("No palace guards here: waiting for them")
        return after("guards", 60, more)
      end
      fight("guard", { "a palace guard" }, function() after("loot", 2, more) end, function() after("loot", 2, more) end)
    end)
  end
  walkTo(P.hatch, more)
end
forgeKey = function()
  run.stage = "forge"
  local collared, off = false, nil
  local ask
  local function collar()
    collared = true
    local function wear() send("wear gendarmerie"); after("wear", 2, ask) end
    if G.held["Gendarmerie collar"] then return wear() end
    say("He wants the collar too: buying one from the scrap peddler (25,000,000 zenni)")
    walkTo(P.square, function()
      watch("collar", { { "You now have a barely used Gendarmerie collar.", function()
        G.held["Gendarmerie collar"] = true; after("go", 1, wear)
      end } }, 6, function() fail("Couldn't buy a Gendarmerie collar (25,000,000 zenni)") end)
      send("buy collar")
    end)
  end
  ask = function()
    intoPalace(function()
      walkTo(P.forge, function()
        local refused = false
        watch("smith", {
          { "Who are YOU? This forge is for the Gendarmerie", function() refused = true; return "keep" end },
          { "There. Keep it off the collar toss court this time.", function()
              mine().key = true; save()
              info("green", "The gallery key is whole" .. (off and (". Your " .. off .. " came off for the visor: wear it again") or ""))
              after("next", 2, degesu)
            end },
        }, 12, function()
          if refused and not collared then return collar() end
          fail(refused and "The blacksmith won't work for you, even with the visor and the collar on"
            or "The blacksmith didn't mend the key (do you carry all three pieces?)")
        end)
        send("say collar toss")
      end)
    end)
  end
  inventory(function()
    if mine().key then return degesu() end
    say("To the royal blacksmith to mend the key")
    needVisor(function()
      watch("off", { { "^You stop using (.*)%.$", function(_, what) off = what end } }, 3)
      send("wear palace")
      after("wear", 3, ask)
    end)
  end)
end

-- Degesu at the throne room doors, then King Gomah. Once the crimson lock has opened, `pursue degesu`
-- leads all the way in. Both are back about 20 minutes after they fall.
local RESPAWN = "Degesu and the King come back about 20 minutes after they fall"
local ENFORCER = { "Gendarmerie Enforcer" }
-- After a boss: the guards he called, then what he dropped
local function loot(done)
  after("loot", 2, function()
    clearRoom(ENFORCER, { ["Gendarmerie Enforcer"] = "enforcer" }, function()
      send("get all")
      after("looted", 1.5, done)
    end)
  end)
end
-- `powerup` G.powerups times: a failed one again, on without it if the game doesn't answer
local function powerUp(done)
  local got, tries = 0, 0
  local function try()
    if got >= G.powerups or tries >= G.powerups + 6 then return done() end
    tries = tries + 1
    watch("powerup", {
      { "You begin screaming, and your aura expands as you power up.", function() got = got + 1; after("powerup", 1, try) end },
      { "You seem to accomplish nothing but alot of screaming.", function() after("powerup", 1, try) end },
    }, 5, done)
    send("powerup")
  end
  try()
end
degesu = function()
  run.stage = "degesu"
  say("Degesu at the throne room doors")
  local function hit()
    run.node = P.antechamber
    fight("degesu", { "Degesu" }, function() loot(king) end, function() after("king", 1, king) end)
  end
  local function walkIn()
    intoPalace(function()
      walkTo(P.approach, function()
        watch("wall", { { "A wall of crimson ki blocks the way north", function()
          unwatch("step"); run.onRoom = nil
          mine().key = nil; save()
          fail("The crimson wall still blocks the throne room (the key isn't whole yet)")
        end } }, 15)
        stepTo("north", P.antechamber, function(name)
          if name ~= "Degesu's Antechamber" then return fail("The way north to Degesu stays shut (the key?)") end
          hit()
        end, function() fail("The way north to Degesu stays shut (the key?)") end)
      end)
    end)
  end
  if not mine().key or (locate() or ""):find("^wing:") then return walkIn() end
  local function go() pursue("degesu", "Degesu", hit, { missing = walkIn }) end
  if inKadan() then return suppress(go) end
  go()
end
king = function()
  run.stage = "king"
  say("King Gomah (don't heal in front of him: he hits back hard for it)")
  local function won()
    -- the fight is over: no vitamin just because your own, higher limit is back
    local BT = rawget(_G, "BossHelpers")
    if run.vitAt and type(BT) == "table" and type(BT.vitPause) == "function" then BT.vitPause(15) end
    healAgain()
    local p = mine()
    p.kings = (p.kings or 0) + 1
    save()
    loot(function()
      info("green", "King Gomah is down (" .. p.kings .. " so far)")
      if p.done then return finished() end
      glorio()
    end)
  end
  local function hit()
    healLess()
    fight("gomah", { "King Gomah" }, won, function() fail("King Gomah isn't on his throne. " .. RESPAWN) end)
  end
  if roomName() == "Throne of the Demon King" then return hit() end
  powerUp(function()
    stepTo("north", P.throne, hit, function() fail("The way north to King Gomah stays shut") end)
  end)
end
-- Glorio has paid (or had already): nothing left but fighting them again
finished = function()
  mine().done, mine().key = true, true
  save()
  G.stop(true)
  info("green", "The quest is done. " .. RESPAWN .. ": gom degesu fights them again")
end

-- ---------------------------------------------------------------- starting
local JOBS = { thieves = function() return thieves() end, neva = function() return neva() end,
  ball = function() return tamagami() end, kuu = function() return kuu() end, sift = function() return sift() end,
  conduits = function() return hatch() end, duu = function() return duu() end, arinsu = function() return arinsu() end,
  key = function() return key() end, bow = function() return bow() end, teeth = function() return teeth() end,
  shaft = function() return shaft() end, forge = function() return forgeKey() end,
  degesu = function() return degesu() end, king = function() return king() end }
G.JOBS = JOBS
local function begin(job)
  G.stop(true)
  run.active = true
  local function go()
    reach(function()
      inventory(function()
        if job then return JOBS[job]() end
        glorio()
      end)
    end)
  end
  if roomName() then return go() end
  -- not seen a room yet: look first
  send("look")
  after("look", 2, function()
    if not roomName() then
      G.stop(true)
      return info("red", "Couldn't tell which room this is (no \"Status:\" line under the room name)")
    end
    go()
  end)
end
G.begin = begin

-- every line from the game
function G.line(l)
  if l:find("^Status:%s") and G.prev then
    G.where = G.prev:gsub("^%s+", ""):gsub("%s+$", "")
    if run.active and run.onRoom then run.onRoom() end
  end
  G.prev = l
  if not run.active then return end
  if run.looking then run.looking[#run.looking + 1] = l end
  if run.list then run.list.line(l) end
  if run.heard then run.heard[#run.heard + 1] = l end
  if l == "You are dead!  You are sent to the Next Dimension." then return fail("You died") end
  if run.walk then run.walk.line(l); if not run.active then return end end
  -- "A Magic Collar SNAPS shut around your neck!", then "The Magic Collar tightens around your neck!" each round
  if has(l, "around your neck! Type struggle to break free!") then send("struggle") end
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
  local function list(t, all)
    local out = {}
    for _, s in ipairs(all) do out[#out + 1] = s[1] .. (t[s[1]] and " done" or " not yet") end
    return table.concat(out, ", ")
  end
  info("white", "Seal fragments: " .. list(p.sift, G.SIFT) .. ". Conduits: " .. list(p.conduits, G.CONDUITS))
  info("white", "Hatch unsealed: " .. (p.hatch and "yes" or "no") .. ". Majin Duu: " .. (p.duu and "down" or "not yet")
    .. ". Dr. Arinsu: " .. (p.arinsu and "down" or "not yet") .. ". Key mended: " .. (p.key and "yes" or "no")
    .. ". King Gomah kills: " .. (p.kings or 0))
  local held = {}
  for _, s in ipairs(PIECES) do if G.held[s] then held[#held + 1] = s end end
  info("white", "Key pieces carried (last checked): " .. (#held > 0 and table.concat(held, ", ") or "none")
    .. ". Attack: " .. G.attack .. ". Chocolate for Duu: " .. (G.chocolate and "on" or "off")
    .. ". Suppress in Kadan Castle: " .. (G.suppress and "on" or "off"))
  if run.active then info("white", "Running: " .. tostring(run.stage)) end
end

G.HELP = {
  { "gom start",            "Find Glorio, hear what he wants next, and do it: on and on to the King" },
  { "gom <job>",            "One job and on from there: thieves, neva, ball, kuu, sift, conduits, duu, arinsu," },
  { "",                     "  key (bow, teeth, shaft), forge, degesu, king" },
  { "gom stop",             "Stop" },
  { "gom status",           "Fragments, conduits, Duu, Arinsu, key pieces" },
  { "gom attack <cmd>",     "The command that starts each fight (now: `<cmd> <keyword>`)" },
  { "gom chocolate on|off", "Buy a slab (50,000 tokens) and say chocolate to Majin Duu first" },
  { "gom powerup <n>",      "powerup this often before King Gomah (2; 0 for none)" },
  { "gom heal <%>|off",     "Against the King, boss vitamin (BossHelpers) waits until you're below this (40)" },
  { "gom suppress on|off",  "suppress 1 through Kadan Castle so Juggernaut leaves you be (on)" },
  { "gom reset",            "Forget this character's fragments, conduits and the rest" },
  { "gom update",           "Update this package" },
}
function G.help()
  info("cyan", "Glorio's quest against King Gomah " .. G.VERSION .. ":")
  for _, h in ipairs(G.HELP) do out(string.format("<white>  %-22s<grey>%s\n", h[1], h[2])) end
  out("<grey>  Start anywhere: it goes to the Third Demon Realm by itself (touch pride, or Duu's Golden\n"
    .. "  Wrapper). Quest done? gom degesu fights Degesu and the King again (back about 20 minutes\n"
    .. "  after they fall).\n")
end

function G.command(c, arg)
  if c == nil or c == "help" then return G.help() end
  if c == "start" or c == "run" then return begin() end
  if JOBS[c] then return begin(c) end
  if c == "stop" then return G.stop() end
  if c == "status" then return G.status() end
  if c == "attack" then
    if not arg then return info("white", "Attack: " .. G.attack) end
    G.attack = arg; save(); return info("white", "Attack: " .. arg)
  end
  if c == "suppress" then
    if arg == "on" or arg == "off" then G.suppress = arg == "on"; save() end
    return info("white", "Suppress through Kadan Castle (Juggernaut): " .. (G.suppress and "on" or "off"))
  end
  if c == "powerup" then
    local n = tonumber(arg)
    if n and n >= 0 and n <= 5 then G.powerups = math.floor(n); save() end
    return info("white", "Powerups before King Gomah: " .. G.powerups)
  end
  if c == "heal" then
    local n = tonumber(((arg or ""):gsub("%%", "")))
    if arg == "off" then G.heal = false; save()
    elseif n and n > 0 and n < 100 then G.heal = n; save() end
    return info("white", "Against King Gomah boss vitamin heals " .. (G.heal and ("below " .. G.heal .. "%") or "as usual"))
  end
  if c == "chocolate" then
    if arg == "on" or arg == "off" then G.chocolate = arg == "on"; save() end
    return info("white", "Chocolate for Majin Duu: " .. (G.chocolate and "on" or "off"))
  end
  if c == "reset" then G.progress[me() or "?"] = {}; save(); return info("white", "Forgot this character's progress") end
  info("red", "Unknown command. Type `gom help`.")
end

-- Gumshoe's repeat waits while a run is going (tools/shared/CKMudBusy.lua)
if type(rawget(_G, "CKMudBusy")) == "table" then CKMudBusy.register("GomahQuest", function() return run.active end) end
