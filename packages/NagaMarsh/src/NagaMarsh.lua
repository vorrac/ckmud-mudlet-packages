-- NagaMarsh: the Naga Marsh seals and Ultimate Omega Porunga, on Namek. Type `naga help`.
-- Elder Moru (Secluded Haven) asks you to break the five seals. Each guardian gives a task:
--   Caretaker Pell  kill 100 Corrupted Naga Marshlings in the Poisoned Reeds
--   Watcher Kalo    escort him through the Mirebound maze to the Heart of the Mire
--   Archivist Torin bring back the Ritual Tablet from the Hall of Sacred Scripts
--   Seer Naava      sit with her, without moving, until she lets go
--   Hunter Rek      bring back the Fallen Namekian Crest (the Naga Coilstriker drops it)
-- and then lets you through his gate to a boss that drops a seal:
--   Zaal'Thek (Seal of Living Root), Mirelord Ssessh (Silent Vigil), High Ritualist Kraxxis
--   (Sacred Spirit, behind the Naga Script Keeper), Vesh'kara the Coil Prophet (Foretold Paths),
--   Broodmother Xal'enthra (Ancestral Oath, behind the Naga Coilstriker).
-- With the five seals Elder Moru forges the Dragon Ascension Relic (`say yes`). On the Altar of
-- Dragon Ascension Ascended Guardian Drakkorym fights you (and turns into Corrupted Guardian
-- Drakkorym); then `put relic porunga` raises Ultimate Omega Porunga, a raid boss on the Namek map.
-- The guardians remember you: next time each says "I have put my faith in you", and only the
-- five bosses, the relic, the altar and Porunga are left.
--
-- Everything here comes from Vorricer's own runs (July to November 2026 logs): the lines, the
-- commands and the walks. The room numbers come from MSDP, so the walks always know where you are:
-- the MSDP package when it's installed, otherwise the client's own `msdp` table and `msdp.ROOM_VNUM`
-- events (Mudlet without the package, and the CKMud clients, which have no MSDP package).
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

naga = naga or {}
local N = naga
-- reinstalled or updated mid-run: the old copy's timers and triggers would still fire into this one
-- (2026-12-20: an old timer stopped a new xmas run). Each copy keeps the ones it makes and the next
-- copy to load kills them, so an update stops a run in progress (start it again).
if type(N._kill) == "function" then pcall(N._kill) end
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
  N._kill = function()
    for id in pairs(timers) do pcall(MUD.killTimer, id) end
    for id in pairs(trigs) do pcall(MUD.killTrigger, id) end
    timers, trigs = {}, {}
  end
end
N.VERSION = "1.4.4"

N.attack = N.attack or "kill"     -- starts each fight: `<attack> <keyword>`
N.area   = N.area or nil        -- optional area attack for the marshlings (two or more in a room)
local FILE = (type(getMudletHomeDir) == "function" and getMudletHomeDir() or ".") .. "/nagamarsh.lua"
N.progress = N.progress or {}   -- [character] = { pell = true, ... } guardians whose seal is done

local function info(color, msg) cecho("\n<" .. color .. ">[naga] " .. msg .. "\n") end
N.info = info
local function save()
  if type(table.save) == "function" then
    pcall(table.save, FILE, { attack = N.attack, area = N.area, progress = N.progress })
  end
end
do
  local t = {}
  if type(table.load) == "function" and fileExists(FILE) then pcall(table.load, FILE, t) end
  if t.attack then N.attack = t.attack end
  if t.area then N.area = t.area end
  if type(t.progress) == "table" then N.progress = t.progress end
end

local unpack = unpack or table.unpack
local function has(l, s) return l:find(s, 1, true) ~= nil end
-- MSDP package first, then the raw `msdp` table (Mudlet's, or the CKMud client's proxy)
local function rawMsdp(k)
  local m = rawget(_G, "msdp")
  if type(m) ~= "table" then return nil end
  local ok, v = pcall(function() return m[k] end)
  if ok and v ~= nil and v ~= "" then return v end
end
local function pkg() local m = rawget(_G, "MSDP"); return type(m) == "table" and m or nil end
local function me()
  local m = pkg()
  local n = m and m.Player and m.Player.name or rawMsdp("CHARACTER_NAME")
  if n == nil and type(getProfileName) == "function" then
    -- no name from the server (it stopped sending CHARACTER_NAME): Mudlet's "CKMUD Vorricer" profile
    local ok, p = pcall(getProfileName)
    n = ok and type(p) == "string" and p:match("(%S+)%s*$") or nil
  end
  return n
end
local function room()
  local m = pkg()
  return m and m.Room and tonumber(m.Room.vnum) or tonumber(rawMsdp("ROOM_VNUM"))
end
local function mine()
  local who = me() or "?"
  N.progress[who] = N.progress[who] or {}
  return N.progress[who]
end

-- ---------------------------------------------------------------- the map
-- Rooms 19700-19860 and their exits. The maze (19783-19796) keeps only the right way: every other
-- exit there drops you into the Devouring Mire, a room with no way out (recall).
N.ROOMS = {
  [19700] = { "Secluded Haven", { s=19701 } },
  [19701] = { "Fork of Living Paths", { n=19700, e=19765, w=19702 } },
  [19702] = { "Path of Foul Waters", { e=19701, s=19703 } },
  [19703] = { "Path of Foul Waters", { n=19702, w=19704 } },
  [19704] = { "Path of Foul Waters", { e=19703, s=19705 } },
  [19705] = { "Path of Foul Waters", { n=19704, w=19706 } },
  [19706] = { "Path of Foul Waters", { e=19705, s=19707 } },
  [19707] = { "Tainted Marshway", { n=19706, w=19708 } },
  [19708] = { "Tainted Marshway", { e=19707, s=19709 } },
  [19709] = { "Tainted Marshway", { n=19708, s=19711, w=19710 } },
  [19710] = { "Marsh Refuge", { e=19709, d=19766 } },
  [19711] = { "Tainted Marshway", { n=19709, e=19712 } },
  [19712] = { "Tainted Marshway", { s=19713, w=19711 } },
  [19713] = { "Tainted Marshway", { n=19712, e=19714 } },
  [19714] = { "Tainted Marshway", { s=19715, w=19713 } },
  [19715] = { "Tainted Marshway", { n=19714, e=19716 } },
  [19716] = { "Tainted Marshway", { s=19717, w=19715 } },
  [19717] = { "Tainted Marshway", { n=19716, s=19718 } },
  [19718] = { "Drowned Grass Trail", { n=19717, w=19719 } },
  [19719] = { "Drowned Grass Trail", { e=19718, s=19720 } },
  [19720] = { "Drowned Grass Trail", { n=19719, s=19850, w=19721 } },
  [19721] = { "Drowned Grass Trail", { e=19720, s=19722 } },
  [19722] = { "Drowned Grass Trail", { n=19721, e=19850, w=19723 } },
  [19723] = { "Mirebound Passage", { e=19722, s=19724 } },
  [19724] = { "Mirebound Passage", { n=19723, s=19726, w=19725 } },
  [19725] = { "Mirebound Outlook", { e=19724, d=19783 } },
  [19726] = { "Runestone Passage", { n=19724, e=19727 } },
  [19727] = { "Runestone Passage", { e=19855, s=19728, w=19726 } },
  [19728] = { "Runestone Passage", { n=19727, e=19729 } },
  [19729] = { "Runestone Passage", { n=19855, s=19730, w=19728 } },
  [19730] = { "Runestone Passage", { n=19729, e=19731 } },
  [19731] = { "Runestone Passage", { s=19732, w=19730 } },
  [19732] = { "Runestone Passage", { n=19731, e=19733 } },
  [19733] = { "Runestone Passage", { e=19735, s=19734, w=19732 } },
  [19734] = { "Rune Archive", { n=19733, d=19800 } },
  [19735] = { "Silent Ledgerway", { n=19736, w=19733 } },
  [19736] = { "Silent Ledgerway", { e=19737, s=19735 } },
  [19737] = { "Silent Ledgerway", { n=19738, w=19736 } },
  [19738] = { "Silent Ledgerway", { n=19859, e=19739, s=19737 } },
  [19739] = { "Silent Ledgerway", { n=19740, w=19738 } },
  [19740] = { "Silent Ledgerway", { e=19741, s=19739, w=19859 } },
  [19741] = { "Silent Ledgerway", { n=19742, w=19740 } },
  [19742] = { "Silent Ledgerway", { n=19744, e=19743, s=19741 } },
  [19743] = { "Chamber of Stillness", { w=19742, d=19825 } },
  [19744] = { "Trail of Fallen Oaths", { s=19742, w=19745 } },
  [19745] = { "Trail of Fallen Oaths", { n=19746, e=19744, w=19854 } },
  [19746] = { "Trail of Fallen Oaths", { s=19745, w=19747 } },
  [19747] = { "Trail of Fallen Oaths", { n=19748, e=19746, s=19854 } },
  [19748] = { "Trail of Fallen Oaths", { s=19747, w=19749 } },
  [19749] = { "Trail of Fallen Oaths", { n=19750, e=19748 } },
  [19750] = { "Trail of Fallen Oaths", { n=19751, s=19749 } },
  [19751] = { "Trail of Fallen Oaths", { e=19752, s=19750 } },
  [19752] = { "Trail of Fallen Oaths", { n=19753, w=19751 } },
  [19753] = { "Trail of Fallen Oaths", { e=19754, s=19752 } },
  [19754] = { "Trail of Fallen Oaths", { n=19755, w=19753 } },
  [19755] = { "Trail of Fallen Oaths", { e=19756, s=19754 } },
  [19756] = { "Trail of Fallen Oaths", { n=19757, w=19755 } },
  [19757] = { "Trail of Fallen Oaths", { n=19759, e=19758, s=19756 } },
  [19758] = { "Fallen Watch", { w=19757, d=19827 } },
  [19759] = { "Trail of Fallen Oaths", { s=19757, w=19760 } },
  [19760] = { "Trail of Fallen Oaths", { n=19761, e=19759 } },
  [19761] = { "Trail of Fallen Oaths", { s=19760, w=19762 } },
  [19762] = { "Trail of Fallen Oaths", { n=19763, e=19761 } },
  [19763] = { "Trail of Fallen Oaths", { s=19762, w=19764 } },
  [19764] = { "Trail of Fallen Oaths", { n=19765, e=19763 } },
  [19765] = { "Trail of Fallen Oaths", { s=19764, w=19701 } },
  [19766] = { "Poisoned Reeds", { e=19767, s=19773, u=19710 } },
  [19767] = { "Poisoned Reeds", { e=19768, s=19772, w=19766 } },
  [19768] = { "Poisoned Reeds", { e=19769, s=19771, w=19767 } },
  [19769] = { "Poisoned Reeds", { s=19770, w=19768 } },
  [19770] = { "Poisoned Reeds", { n=19769, s=19777, w=19771 } },
  [19771] = { "Poisoned Reeds", { n=19768, e=19770, s=19776, w=19772 } },
  [19772] = { "Poisoned Reeds", { n=19767, e=19771, s=19775, w=19773 } },
  [19773] = { "Poisoned Reeds", { n=19766, e=19772, s=19774 } },
  [19774] = { "Poisoned Reeds", { n=19773, e=19775, s=19781 } },
  [19775] = { "Poisoned Reeds", { n=19772, e=19776, s=19780, w=19774 } },
  [19776] = { "Poisoned Reeds", { n=19771, e=19777, s=19779, w=19775 } },
  [19777] = { "Poisoned Reeds", { n=19770, s=19778, w=19776 } },
  [19778] = { "Poisoned Reeds", { n=19777, w=19779 } },
  [19779] = { "Poisoned Reeds", { n=19776, e=19778, w=19780 } },
  [19780] = { "Poisoned Reeds", { n=19775, e=19779, w=19781 } },
  [19781] = { "Antechamber of Living Root", { n=19774, e=19780 } },
  [19782] = { "Sunken Grotto", { u=19710 } },
  [19783] = { "Mirebound Passage", { s=19784 } },
  [19784] = { "Mirebound Passage", { n=19783, e=19785 } },
  [19785] = { "Mirebound Passage", { e=19786, w=19784 } },
  [19786] = { "Mirebound Passage", { s=19787, w=19785 } },
  [19787] = { "Suffocating Fen", { n=19786, s=19788 } },
  [19788] = { "Suffocating Fen", { n=19787, e=19789 } },
  [19789] = { "Suffocating Fen", { s=19790, w=19788 } },
  [19790] = { "Suffocating Fen", { n=19789, s=19791 } },
  [19791] = { "Suffocating Fen", { n=19790, e=19792 } },
  [19792] = { "Suffocating Fen", { e=19793, w=19791 } },
  [19793] = { "Suffocating Fen", { n=19794, w=19792 } },
  [19794] = { "Suffocating Fen", { n=19795, s=19793 } },
  [19795] = { "Suffocating Fen", { e=19796, s=19794 } },
  [19796] = { "Heart of the Mire", { e=19798, w=19795 } },
  [19798] = { "Antechamber of Coiled Hunger", { w=19796 } },
  [19799] = { "Mireheart of Ssessh", { u=19725 } },
  [19800] = { "Path of Etched Runes", { w=19801, u=19734 } },
  [19801] = { "Path of Etched Runes", { e=19800, s=19802 } },
  [19802] = { "Path of Etched Runes", { n=19801, s=19803 } },
  [19803] = { "Path of Etched Runes", { n=19802, w=19804 } },
  [19804] = { "Path of Etched Runes", { e=19803, s=19805 } },
  [19805] = { "Path of Etched Runes", { n=19804, w=19806 } },
  [19806] = { "Path of Etched Runes", { e=19805, s=19807 } },
  [19807] = { "Path of Etched Runes", { n=19806, s=19808 } },
  [19808] = { "Path of Etched Runes", { n=19807, w=19809 } },
  [19809] = { "Hall of Sacred Scripts", { e=19808, w=19810 } },
  [19810] = { "Hall of Sacred Scripts", { n=19818, e=19809, s=19819, w=19811 } },
  [19811] = { "Hall of Sacred Scripts", { e=19810, w=19812 } },
  [19812] = { "Hall of Sacred Scripts", { n=19814, e=19811, s=19823, w=19813 } },
  [19813] = { "Antechamber of Sacred Script", { e=19812 } },
  [19814] = { "Hall of Sacred Scripts", { n=19815, s=19812 } },
  [19815] = { "Hall of Sacred Scripts", { e=19816, s=19814 } },
  [19816] = { "Hall of Sacred Scripts", { e=19817, w=19815 } },
  [19817] = { "Hall of Sacred Scripts", { s=19818, w=19816 } },
  [19818] = { "Hall of Sacred Scripts", { n=19817, s=19810 } },
  [19819] = { "Hall of Sacred Scripts", { n=19810, s=19820 } },
  [19820] = { "Hall of Sacred Scripts", { n=19819, w=19821 } },
  [19821] = { "Hall of Sacred Scripts", { e=19820, w=19822 } },
  [19822] = { "Hall of Sacred Scripts", { n=19823, e=19821 } },
  [19823] = { "Hall of Sacred Scripts", { n=19812, s=19822 } },
  [19824] = { "Ritual Crucible", { u=19734 } },
  [19825] = { "Antechamber of Foretold Paths", { u=19743 } },
  [19826] = { "Oracle Coil", { u=19743 } },
  [19827] = { "Broodwarden Path", { s=19828, u=19758 } },
  [19828] = { "Broodwarden Path", { n=19827, s=19829 } },
  [19829] = { "Broodwarden Path", { n=19828, e=19830, w=19848 } },
  [19830] = { "Broodwarden Path", { s=19831, w=19829 } },
  [19831] = { "Broodwarden Path", { n=19830, e=19832 } },
  [19832] = { "Coiled Broodway", { s=19833, w=19831 } },
  [19833] = { "Broodwarden Path", { n=19832, s=19834 } },
  [19834] = { "Broodwarden Path", { n=19833, s=19835 } },
  [19835] = { "Coiled Broodway", { n=19834, w=19836 } },
  [19836] = { "Coiled Broodway", { e=19835, s=19837 } },
  [19837] = { "Coiled Broodway", { n=19836, w=19838 } },
  [19838] = { "Broodwarden Path", { e=19837, s=19839, w=19841 } },
  [19839] = { "Broodwarden Path", { n=19838, s=19840 } },
  [19840] = { "Antechamber of Ancestral Oath", { n=19839 } },
  [19841] = { "Coiled Broodway", { n=19842, e=19838 } },
  [19842] = { "Coiled Broodway", { s=19841, w=19843 } },
  [19843] = { "Coiled Broodway", { n=19844, e=19842 } },
  [19844] = { "Broodwarden Path", { n=19845, s=19843 } },
  [19845] = { "Broodwarden Path", { n=19846, s=19844 } },
  [19846] = { "Coiled Broodway", { e=19847, s=19845 } },
  [19847] = { "Broodwarden Path", { n=19848, w=19846 } },
  [19848] = { "Broodwarden Path", { e=19829, s=19847 } },
  [19849] = { "Brood Warren", { u=19758 } },
  [19850] = { "Path of Lingering Echoes", { n=19720, e=19851, w=19722 } },
  [19851] = { "Path of Lingering Echoes", { e=19852, w=19850 } },
  [19852] = { "Path of Lingering Echoes", { e=19853, s=19860, w=19851 } },
  [19853] = { "Path of Lingering Echoes", { e=19854, w=19852 } },
  [19854] = { "Path of Lingering Echoes", { n=19747, e=19745, w=19853 } },
  [19855] = { "Path of Lingering Echoes", { e=19856, s=19729, w=19727 } },
  [19856] = { "Path of Lingering Echoes", { e=19857, w=19855 } },
  [19857] = { "Path of Lingering Echoes", { n=19860, e=19858, w=19856 } },
  [19858] = { "Path of Lingering Echoes", { e=19859, w=19857 } },
  [19859] = { "Path of Lingering Echoes", { e=19740, s=19738, w=19858 } },
  [19860] = { "Altar of Dragon Ascension", { n=19852, s=19857 } },
}
local ROOMS = N.ROOMS
local HAVEN, MIRE = 19700, 19797
local function inZone(v) return v ~= nil and v >= 19700 and v <= 19860 end
local function onNamek(v) return v ~= nil and v >= 48000 and v <= 51999 end
local function rname(v) return ROOMS[v] and ROOMS[v][1] or ("room " .. tostring(v)) end
N.inZone = inZone

-- The antechambers move you on to their boss once the seal is known: never walk through them.
local ANTE = { [19781] = true, [19798] = true, [19813] = true, [19825] = true, [19840] = true }
local LONG = { n = "north", s = "south", e = "east", w = "west", u = "up", d = "down" }
local BACK = { n = "s", s = "n", e = "w", w = "e", u = "d", d = "u" }

-- Shortest walk from `from` to `to`: a list of { dir, to }. The Path of Lingering Echoes and the
-- Altar are only walked when the altar is where we are going.
function N.path(from, to)
  if from == to then return {} end
  local altar = to == 19860
  local prev, queue, head = { [from] = false }, { from }, 1
  while head <= #queue do
    local n = queue[head]; head = head + 1
    if n == to then
      local p = {}
      while prev[n] do table.insert(p, 1, { prev[n][2], n }); n = prev[n][1] end
      return p
    end
    local r = ROOMS[n]
    for d, nx in pairs(r and r[2] or {}) do
      local ok = prev[nx] == nil and ROOMS[nx] and (not ANTE[nx] or nx == to)
        and (nx ~= 19860 or altar) and (altar or nx < 19850 or nx > 19859)
      if ok then prev[nx] = { n, d }; queue[#queue + 1] = nx end
    end
  end
end

-- ---------------------------------------------------------------- the people and the bosses
N.GUARDS = {
  pell  = { name = "Caretaker Pell",  room = 19710, outside = 19709, boss = "zaal" },
  kalo  = { name = "Watcher Kalo",    room = 19725, outside = 19724, boss = "mirelord" },
  torin = { name = "Archivist Torin", room = 19734, outside = 19733, boss = "kraxxis" },
  naava = { name = "Seer Naava",      room = 19743, outside = 19742, boss = "vesh" },
  rek   = { name = "Hunter Rek",      room = 19758, outside = 19757, boss = "brood" },
}
N.ORDER = { "pell", "kalo", "torin", "naava", "rek" }
N.BOSSES = {
  zaal     = { name = "Zaal'Thek", key = "zaal", from = 19774, dir = "s", ante = 19781, room = 19782,
               up = 19710, seal = "Seal of Living Root" },
  mirelord = { name = "Mirelord Ssessh", key = "mirelord", from = 19796, dir = "e", ante = 19798, room = 19799,
               up = 19725, seal = "Seal of Silent Vigil" },
  kraxxis  = { name = "High Ritualist Kraxxis", key = "kraxxis", from = 19812, dir = "w", ante = 19813, room = 19824,
               up = 19734, seal = "Seal of Sacred Spirit",
               guard = { name = "Naga Script Keeper", key = "keeper", room = 19812 } },
  vesh     = { name = "Vesh'kara the Coil Prophet", key = "vesh", from = 19743, dir = "d", ante = 19825, room = 19826,
               up = 19743, seal = "Seal of Foretold Paths" },
  brood    = { name = "Broodmother Xal'enthra", key = "broodmother", from = 19839, dir = "s", ante = 19840, room = 19849,
               up = 19758, seal = "Seal of Ancestral Oath",
               guard = { name = "Naga Coilstriker", key = "coilstriker", room = 19839 } },
}
N.SEALS = { "Seal of Living Root", "Seal of Silent Vigil", "Seal of Sacred Spirit", "Seal of Foretold Paths",
            "Seal of Ancestral Oath" }
local RELIC = "Dragon Ascension Relic"
local FOREHEAD = " touches your forehead and you suddenly feel a lot heavier. You can sense the seal"
local DEAD_ME = "You are dead!  You are sent to the Next Dimension."
-- Watcher Kalo through the maze, as walked on 3 July (and the only way through)
N.MAZE = { { "d", 19783 }, { "s", 19784 }, { "e", 19785 }, { "e", 19786 }, { "s", 19787 }, { "s", 19788 },
           { "e", 19789 }, { "s", 19790 }, { "s", 19791 }, { "e", 19792 }, { "e", 19793 }, { "n", 19794 },
           { "n", 19795 }, { "e", 19796 } }
local ESCORT = { "Mirebound Stalker", "Slitfang Ravager", "Fenblood Reaver" }
local ESCORT_KEY = { ["Mirebound Stalker"] = "stalker", ["Slitfang Ravager"] = "ravager", ["Fenblood Reaver"] = "reaver" }
-- The Poisoned Reeds, walked round and round for the 100 marshlings
N.REEDS = { 19766, 19767, 19768, 19769, 19770, 19777, 19778, 19779, 19780, 19775, 19776, 19771, 19772, 19773, 19774 }
-- The Hall of Sacred Scripts, where the Ritual Tablet lies somewhere
N.HALLS = { 19809, 19810, 19818, 19817, 19816, 19815, 19814, 19812, 19823, 19822, 19821, 19820, 19819, 19811 }

-- ---------------------------------------------------------------- waiting for lines
-- run.watch[key] = { pats = { { pattern, fn } }, timer }: every line goes past each one. A pattern
-- starting with ^ is a Lua pattern, anything else is plain text. fn returns "keep" to go on watching.
local run = { watch = {} }
N.run = function() return run end
N.held = N.held or {}
local function unwatch(key)
  local w = run.watch[key]
  if w and w.timer then killTimer(w.timer) end
  run.watch[key] = nil
end
local function clearAll()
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

function N.stop(quiet)
  local was = run.active
  clearAll()
  run = { watch = {} }
  if was and not quiet then info("yellow", "Stopped") end
end
local function fail(msg) N.stop(true); info("red", msg .. " - stopped (naga start carries on from where you are)") end
N.fail = fail
local function say(msg) info("cyan", msg) end

-- ---------------------------------------------------------------- walking
-- A step is done when MSDP says we are in the next room. A refused step is tried again; a fight in
-- the way ("No way!  You're fighting for your life!") waits until it is over.
-- enough(): optional, true once there is no need to get there any more
-- How many of the next moves can go out together (tools/shared/CKMudWalk.lua): a fight can refuse one of them
-- and let later ones through, so only as many as could never stray into the Mire, the maze or an antechamber.
local TOGETHER = 10
local danger
local function together(here, p)
  if not danger then
    danger = { [MIRE] = true }
    for r in pairs(ANTE) do danger[r] = true end
    for _, m in ipairs(N.MAZE) do danger[m[2]] = true end
  end
  local n = math.min(#p - 1, TOGETHER)               -- the last one alone: what waits there speaks as you come in
  for i = 1, n do if danger[p[i][2]] then n = i - 1; break end end
  while n > 1 do
    local safe, at = true, here
    for i = 1, n do                                  -- move i refused, and the game takes up again at move j
      for j = i + 1, n do
        local r = at
        for k = j, n do
          r = ROOMS[r] and ROOMS[r][2][p[k][1]] or r
          if danger[r] then safe = false; break end
        end
        if not safe then break end
      end
      if not safe then break end
      at = p[i][2]
    end
    if safe then return n end
    n = n - 1
  end
  return 1
end
N.together = together
local function walkTo(target, done, enough)
  local blocked, retries, recalls, silent = 0, 0, 0, 0
  local step
  -- Stuck where no walk leads out (the maze, past it, the Devouring Mire): recall and fly back in
  local function recover(why)
    recalls = recalls + 1
    if recalls > 2 then return fail(why) end
    say(why .. ": recalling and coming back in")
    run.onRoom = function(v)
      if not inZone(v) then run.onRoom = nil; after("recall", 2, function() N.travel(step) end) end
    end
    after("recall", 15, function()
      run.onRoom = nil
      if inZone(room()) then return fail(why .. " (recall didn't take you out)") end
      N.travel(step)
    end)
    send("recall")
  end
  step = function()
    if not run.active then return end
    local here = room()
    if here == target or (enough and enough()) then return done() end
    if here == MIRE then return recover("In the Devouring Mire") end
    if not inZone(here) then return fail("Not in the Naga Marsh (" .. tostring(here) .. ")") end
    local p = N.path(here, target)
    if not p or not p[1] then return recover("No way from " .. rname(here) .. " to " .. rname(target)) end
    local dir, to = p[1][1], p[1][2]
    local n = not enough and silent == 0 and together(here, p) or 1
    if n > 1 then
      local moves, last = {}, p[n][2]
      for i = 1, n do moves[i] = LONG[p[i][1]] end
      if run.walk then run.walk.stop() end
      run.walk = CKMudWalk({ moves = moves, tempTimer = tempTimer, killTimer = killTimer, send = function(c) send(c) end,
        onRoom = function(_, _, good) if good then blocked = 0 end end,
        done = function()                            -- MSDP's room number can come a moment after the room
          run.walk = nil
          local waits = 0
          local function check()
            waits = waits + 1
            if room() == last or waits > 6 then return step() end
            after("walk", 0.5, check)
          end
          check()
        end,
        again = function(why)
          if why == "shut" then
            blocked = blocked + 1
            if blocked > 3 then return fail("The way on from " .. rname(room()) .. " stays shut") end
          elseif why == "fight" then
            retries = retries + 1
            if retries > 40 then return fail("Stuck in a fight on the way to " .. rname(target)) end
          else silent = silent + 1 end               -- no room lines: one at a time, by MSDP
          after("walk", why == "fight" and 4 or 1, step)
        end })
      return
    end
    run.onRoom = function(v) if v ~= here then unwatch("step"); run.onRoom = nil; step() end end
    watch("step", {
      { "Alas, you cannot go that way...", function()
          run.onRoom = nil
          blocked = blocked + 1
          if blocked > 3 then return fail("The way " .. LONG[dir] .. " from " .. rname(here) .. " stays shut") end
          after("walk", 1, step)
        end },
      { "No way!  You're fighting for your life!", function()
          run.onRoom = nil
          retries = retries + 1
          if retries > 40 then return fail("Stuck in a fight on the way to " .. rname(target)) end
          after("walk", 4, step)
        end },
    }, 15, function()
      run.onRoom = nil
      if room() == to then return step() end
      fail("No room change from MSDP after " .. LONG[dir] .. " (is MSDP on in your client?)")
    end)
    send(LONG[dir])
  end
  step()
end
N.walkTo = walkTo

-- `look`, then what is standing here: counts[name] (a "[3] " in front counts 3)
local function scan(names, cb)
  run.looking = {}
  send("look")
  local waits = 0
  local function read()
    local lines = run.looking or {}
    -- the answer isn't here yet (a slow attack before it): an empty room and a late one are not the same
    local came = false
    for _, l in ipairs(lines) do came = came or l:find("^Obvious exits:") ~= nil end
    if not came and waits < 4 then waits = waits + 1; return after("scan", 1.5, read) end
    run.looking = nil
    local counts = {}
    for _, l in ipairs(lines) do
      local n, body = l:match("^%[(%d+)%]%s*(.*)$")
      n = tonumber(n) or 1
      body = body or l
      body = body:gsub("^%[%u+%]%s*", "")
      for _, name in ipairs(names) do
        if body:sub(1, #name + 1) == name .. " " and not has(body, " is dead!") and not has(body, " has arrived.") then
          counts[name] = (counts[name] or 0) + n
        end
      end
    end
    cb(counts, lines)
  end
  after("scan", 1.5, read)
end

-- One fight: `<attack> <keyword>` until one of `names` is dead. absent() when it isn't here.
local function fight(key, names, done, absent)
  local deaths = {}
  for _, n in ipairs(names) do deaths[#deaths + 1] = { n .. " is dead!", function() done() end } end
  local gone = function() if absent then absent() else done() end end
  deaths[#deaths + 1] = { "They aren't here.", gone }
  deaths[#deaths + 1] = { "They don't seem to be here.", gone }
  -- the target died just before the attack ("Death Beam who?")
  deaths[#deaths + 1] = { "^[%u][%a' %-]* who%?$", gone }
  deaths[#deaths + 1] = { "Cannot find the target of your technique!", gone }
  watch("fight", deaths, 900, function() fail("The fight with " .. names[1] .. " didn't end in 15 minutes") end)
  send(N.attack .. " " .. key)
end
N.fight = fight

-- Kill every `names` standing here, one at a time (or the area attack for the marshlings)
local function clearRoom(names, keys, done, opts)
  opts = opts or {}
  local rounds = 0
  local function again()
    rounds = rounds + 1
    if opts.enough and opts.enough() then return done() end
    if rounds > 40 then return fail("This room never cleared (" .. names[1] .. ")") end
    scan(names, function(counts)
      local total, first = 0, nil
      for _, n in ipairs(names) do
        total = total + (counts[n] or 0)
        if (counts[n] or 0) > 0 and not first then first = n end
      end
      if total == 0 then return done() end
      if opts.area and N.area and total >= 2 then
        watch("fight", { { first .. " is dead!", function() after("area", 2.5, again) end } }, 120,
          function() again() end)
        return send(N.area)
      end
      fight(keys[first], { first }, function() after("next", 0.5, again) end, function() after("next", 1, again) end)
    end)
  end
  again()
end

-- ---------------------------------------------------------------- getting there
-- The Zeno Button to Namek (as the ZenoButton package does), `survey` for the Naga Marsh's number,
-- `survey <n> fly`, and `enter` at "You can 'enter' the area here."
local function travel(done)
  local v = room()
  if inZone(v) then return done() end
  local function enter()
    say("Flying to the Naga Marsh")
    watch("survey", { { "^%s*(%d+)%. Naga Marsh, go", function(_, n)
      watch("fly", { { "You can 'enter' the area here.", function()
        run.onRoom = function(r) if r == HAVEN then run.onRoom = nil; unwatch("enter"); done() end end
        watch("enter", {}, 20, function() if room() == HAVEN then done() else fail("`enter` didn't take you into the Naga Marsh") end end)
        send("enter")
      end } }, 180, function() fail("Never reached the Naga Marsh on the Namek map") end)
      send("survey " .. n .. " fly")
    end } }, 15, function() fail("`survey` didn't list the Naga Marsh (are you on Namek?)") end)
    send("survey")
  end
  if onNamek(v) then return enter() end
  say("To Namek: recall, the Zeno Button, the Namek vortex")
  watch("portal", { { "You step through the portal.", function() after("portal", 1, enter) end } }, 90,
    function() fail("Didn't reach the Namek vortex") end)
  for _, c in ipairs({ "recall", "press button", "s", "w", "w", "enter vortex" }) do send(c) end
end
N.travel = travel

-- What you carry: the five seals, the relic, the tablet, the crest
local function inventory(done)
  -- every page of it (tools/shared/CKMudPager.lua)
  run.list = CKMudPager({ cmd = "inventory", tempTimer = tempTimer, killTimer = killTimer, done = function(lines)
    run.list = nil
    N.held = {}
    for _, l in ipairs(lines) do
      for _, s in ipairs(N.SEALS) do if has(l, s) then N.held[s] = true end end
      for _, s in ipairs({ RELIC, "Ritual Tablet", "Fallen Namekian Crest" }) do if has(l, s) then N.held[s] = true end end
    end
    done()
  end })
end

-- ---------------------------------------------------------------- the guardians
local nextStage, bossRun, relic

local function faith(g)
  local who = me()
  return function(l)
    return has(l, g.name .. " says, 'I have put my faith in you, ") and (not who or has(l, who))
  end
end
local function sealDone(key)
  mine()[key] = true
  save()
  say(N.GUARDS[key].name .. "'s seal is yours")
end

-- Walk to the room next door, then step in: the guardian talks as you arrive
local function visit(g, pats, secs, onTimeout)
  walkTo(g.outside, function()
    local p = N.path(g.outside, g.room)
    watch("guard", pats, secs, onTimeout)
    send(LONG[p[1][1]])
  end)
end

-- a guardian's lines: { test(line) or text, fn }
local function guardPats(key, extra)
  local g = N.GUARDS[key]
  local pats = { { faith(g), function() sealDone(key); nextStage() end },
                 { g.name .. FOREHEAD, function() sealDone(key); after("seal", 2, nextStage) end } }
  for _, p in ipairs(extra) do pats[#pats + 1] = p end
  return pats
end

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

-- Caretaker Pell: 100 Corrupted Naga Marshlings in the Poisoned Reeds, then back to him
local function farm()
  run.kills = run.kills or 0
  run.farmed = false
  local lap, killed, started = 1, false, os.time()
  local function backToPell()
    unwatch("farm")
    say("100 marshlings: back to Caretaker Pell")
    visit(N.GUARDS.pell, guardPats("pell", {}), 30, function() fail("Caretaker Pell didn't release his seal") end)
  end
  watch("farm", {
    { "^You have killed (%d+)/100 Corrupted Naga Marshlings", function(_, n)
        run.kills = tonumber(n)
        if run.kills >= 100 then run.farmed = true end
        return "keep"
      end },
    { "Go back to Caretaker Pell.", function() run.farmed = true; return "keep" end },
  })
  local i = 0
  local function nextRoom()
    if run.farmed then return backToPell() end
    i = i + 1
    if i > #N.REEDS then
      i, lap = 1, lap + 1
      if os.time() - started > 3600 then return fail("The marshlings never reached 100 in an hour (" .. run.kills .. " so far)") end
      if not killed then
        say("No marshlings left: they come back with the reset; waiting a minute")
        return after("respawn", 60, function() i = 0; nextRoom() end)
      end
      killed = false
    end
    walkTo(N.REEDS[i], function()
      clearRoom({ "Corrupted Naga Marshling" }, { ["Corrupted Naga Marshling"] = "marshling" }, function()
        if run.farmed then return backToPell() end
        nextRoom()
      end, { area = true, enough = function() return run.farmed end })
    end)
  end
  -- a kill anywhere counts as progress for the lap
  local w = run.watch.farm
  w.pats[#w.pats + 1] = { "Corrupted Naga Marshling is dead!", function() killed = true; return "keep" end }
  say("Caretaker Pell: 100 Corrupted Naga Marshlings in the Poisoned Reeds")
  nextRoom()
end

local function pell()
  visit(N.GUARDS.pell, guardPats("pell", {
    { "Go and kill 100 Naga Marshlings", function() after("task", 1, farm) end },
    { "^Caretaker Pell says, 'You have only killed (%d+) Naga Marshlings", function(_, n)
        run.kills = tonumber(n); after("task", 1, farm)
      end },
    { "Caretaker Pell flinches as you approach.", function() return "keep" end },
    { "Caretaker Pell examines the water samples.", function() return "keep" end },
  }), 40, function() fail("Caretaker Pell said nothing") end)
end

-- Watcher Kalo: through the maze to the Heart of the Mire, clearing his attackers in every room
local kalo
local function kaloFailed(why, wait)
  unwatch("escort")
  run.escorts = (run.escorts or 0) + 1
  if run.escorts > 3 then return fail("The escort failed three times (" .. why .. ")") end
  say(why .. ": recalling, then the escort again in " .. wait .. "s")
  send("recall")
  after("escort", wait, function() travel(kalo) end)
end
local function escort(from)
  run.kaloSeal, run.atHeart, run.kaloDone = false, false, false
  local function sealed()
    if run.kaloDone then return end
    run.kaloDone = true
    unwatch("escort"); unwatch("guard"); sealDone("kalo"); after("seal", 2, nextStage)
  end
  watch("escort", {
    { "Watcher Kalo" .. FOREHEAD, function()
        run.kaloSeal = true
        if run.atHeart then sealed() end
        return "keep"
      end },
    { "Watcher Kalo tells you, 'You've taken me the wrong way!'", function() kaloFailed("Kalo was led the wrong way", 30) end },
    { "You have lost my trust!", function() kaloFailed("Kalo lost you", 30) end },
    { "The seal dies with me.", function() kaloFailed("Kalo died (he's back with the five minute reset)", 300) end },
    { "Watcher Kalo is dead!", function() kaloFailed("Kalo died (he's back with the five minute reset)", 300) end },
  })
  local i = from or 0
  local function heart()
    run.atHeart = true
    if run.kaloSeal then return sealed() end
    say("The Heart of the Mire: waiting for Watcher Kalo's seal")
    after("heart", 25, function()
      if run.kaloSeal then return end
      -- on 3 July the seal came one room on, in the Antechamber of Coiled Hunger
      send("east")
      after("heart", 20, function() if not run.kaloSeal then kaloFailed("Kalo never released his seal", 30) end end)
    end)
  end
  local function move()
    i = i + 1
    if i > #N.MAZE then return heart() end
    local dir, to = N.MAZE[i][1], N.MAZE[i][2]
    local here, inRoom, kaloHere, tries = room(), false, false, 0
    local function arrived()
      if inRoom and kaloHere then unwatch("follow"); run.onRoom = nil; after("move", 0.5, function()
        clearRoom(ESCORT, ESCORT_KEY, move)
      end) end
    end
    local function go()
      inRoom, kaloHere = room() == to, false
      run.onRoom = function(v)
        if v == MIRE then run.onRoom = nil; return kaloFailed("Into the Devouring Mire", 30) end
        if v == to then inRoom = true; arrived() end
      end
      watch("follow", {
        { "Watcher Kalo has arrived.", function() kaloHere = true; arrived() end },
        -- something here is fighting us: clear the room, then the same step again
        { "No way!  You're fighting for your life!", function()
            run.onRoom = nil
            clearRoom(ESCORT, ESCORT_KEY, function() after("move", 1, go) end)
          end },
      }, 8, function()
        tries = tries + 1
        if tries > 2 or not inRoom then return kaloFailed("Kalo didn't follow", 30) end
        -- back and in again, so he catches up
        run.onRoom = function(v) if v == here then run.onRoom = nil; after("move", 1, go) end end
        send(LONG[BACK[dir]])
      end)
      send(LONG[dir])
    end
    go()
  end
  say("Escorting Watcher Kalo to the Heart of the Mire")
  if from then return clearRoom(ESCORT, ESCORT_KEY, move) end
  move()
end
kalo = function()
  -- already in the maze: with Kalo here, go on with the escort from this room
  local here = room()
  for i, m in ipairs(N.MAZE) do
    if m[2] == here then
      return scan({ "Watcher Kalo" }, function(counts)
        if (counts["Watcher Kalo"] or 0) == 0 then return walkTo(N.GUARDS.kalo.outside, kalo) end
        say("Watcher Kalo is with you: on with the escort from " .. rname(here))
        escort(i)
      end)
    end
  end
  visit(N.GUARDS.kalo, guardPats("kalo", {
    { "Watcher Kalo starts following you.", function() after("task", 1, escort) end },
    { "Watcher Kalo studies you carefully.", function() return "keep" end },
  }), 60, function() fail("Watcher Kalo didn't answer (is he at his post? he's back with the five minute reset)") end)
end

-- Archivist Torin: find the Ritual Tablet in the Hall of Sacred Scripts and bring it back
local function torin()
  local function handIn()
    visit(N.GUARDS.torin, guardPats("torin", {
      { "Archivist Torin takes the tablet off your hands.", function() return "keep" end },
    }), 30, function() fail("Archivist Torin didn't take the tablet") end)
  end
  local function search()
    local i = 0
    local function nextRoom()
      i = i + 1
      if i > #N.HALLS then return fail("The Ritual Tablet wasn't in the Hall of Sacred Scripts (someone else took it?)") end
      walkTo(N.HALLS[i], function()
        scan({ "Ritual Tablet" }, function(counts, lines)
          local seen = counts["Ritual Tablet"]
          for _, l in ipairs(lines) do if has(l, "Ritual Tablet was carelessly left here.") then seen = true end end
          if not seen then return nextRoom() end
          watch("get", { { "You get Ritual Tablet.", function() N.held["Ritual Tablet"] = true; handIn() end } }, 10,
            function() nextRoom() end)
          send("get tablet")
        end)
      end)
    end
    say("Archivist Torin: looking for the Ritual Tablet")
    nextRoom()
  end
  if N.held["Ritual Tablet"] then return handIn() end
  visit(N.GUARDS.torin, guardPats("torin", {
    { "Go and recover the Ritual Tablet.", function() after("task", 1, search) end },
    { "Archivist Torin takes the tablet off your hands.", function() return "keep" end },
  }), 40, function() fail("Archivist Torin said nothing") end)
end

-- Seer Naava: `sit` when she says "Sit with me." and send nothing until she lets go
local function naava()
  local function sitDown()
    say("Sitting with Seer Naava: don't move or type until she's done")
    watch("guard", {
      { "Seer Naava" .. FOREHEAD, function() send("stand"); sealDone("naava"); after("seal", 2, nextStage) end },
      { "Your spirit did not waver.", function() return "keep" end },
      { "You lack the will to carry the future.", function()
          send("stand")
          say("Seer Naava broke off the sit: again in a minute")
          after("sit", 60, naava)
        end },
    }, 180, function() send("stand"); fail("Seer Naava never let go") end)
    send("sit")
  end
  visit(N.GUARDS.naava, guardPats("naava", {
    { "Seer Naava says, 'Sit with me.'", function() sitDown() end },
    { "Seer Naava cups the crystal between her palms.", function() return "keep" end },
  }), 45, function() fail("Seer Naava said nothing (someone else may be sitting with her)") end)
end

-- Hunter Rek: the Fallen Namekian Crest from the Naga Coilstriker
local function rek()
  local function handIn()
    visit(N.GUARDS.rek, guardPats("rek", {
      { "has a sigh of relief as you hand over the crest to him.", function() return "keep" end },
    }), 30, function() fail("Hunter Rek didn't take the crest") end)
  end
  local function crest()
    say("Hunter Rek: the Fallen Namekian Crest from the Naga Coilstriker")
    walkTo(19839, function()
      scan({ "Naga Coilstriker", "Fallen Namekian Crest" }, function(counts, lines)
        local function pick()
          watch("get", { { "You get Fallen Namekian Crest.", function()
            N.held["Fallen Namekian Crest"] = true; unwatch("get"); handIn()
          end } }, 10, function() fail("No Fallen Namekian Crest to pick up (someone else took it?)") end)
          send("get all.crest")
        end
        if (counts["Naga Coilstriker"] or 0) > 0 then
          return fight("coilstriker", { "Naga Coilstriker" }, function() after("loot", 1.5, pick) end,
            function() fail("The Naga Coilstriker isn't here: it's back with the boss reset") end)
        end
        for _, l in ipairs(lines) do if has(l, "Fallen Namekian Crest") then return pick() end end
        fail("The Naga Coilstriker isn't up: it's back with the boss reset")
      end)
    end)
  end
  if N.held["Fallen Namekian Crest"] then return handIn() end
  visit(N.GUARDS.rek, guardPats("rek", {
    { "Retrieve their Fallen Namekian Crest", function() after("task", 1, crest) end },
    { "Hunter Rek stares at the Antechamber for a long time.", function() return "keep" end },
  }), 40, function() fail("Hunter Rek said nothing") end)
end
local TASKS = { pell = pell, kalo = kalo, torin = torin, naava = naava, rek = rek }

-- ---------------------------------------------------------------- the five bosses
-- Into the antechamber; with the seal you are moved on to the boss ("The seal weakens, allowing you
-- to find an opening into the passageway."). Kill it, `get seal`, `up` back to the guardian.
bossRun = function(key, done)
  local b = N.BOSSES[key]
  if N.held[b.seal] then return done() end
  local function leave(got)
    if not got then info("yellow", b.name .. " isn't up (back with the boss reset): no " .. b.seal .. " this time") end
    run.onRoom = function(v) if v ~= b.room then run.onRoom = nil; unwatch("up"); done() end end
    watch("up", {}, 15, function() if room() ~= b.room then done() else fail("Couldn't leave " .. rname(b.room)) end end)
    send("up")
  end
  local function getSeal()
    if N.held[b.seal] then return leave(true) end
    watch("get", { { "You get " .. b.seal, function() leave(true) end } }, 8, function()
      info("yellow", "No " .. b.seal .. " picked up: `get seal` by hand if it's on the floor")
      leave(true)
    end)
    send("get seal")
  end
  local function lair()
    if N.held[b.seal] then return leave(true) end
    scan({ b.name }, function(counts, lines)
      if N.held[b.seal] then return leave(true) end
      if (counts[b.name] or 0) == 0 then
        -- already dead, but its seal can still lie there (Vorricer, 31 December: all five)
        for _, l in ipairs(lines) do if has(l, b.seal .. " was carelessly left here.") then return getSeal() end end
        return leave(false)
      end
      say("Fighting " .. b.name)
      fight(b.key, { b.name }, function()
        after("loot", 1.5, getSeal)
      end, function() leave(false) end)
    end)
  end
  local fights = 0
  local gate
  gate = function()
    walkTo(b.from, function()
      if N.held[b.seal] then return done() end
      run.onRoom = function(v)
        if v == b.room then run.onRoom = nil; unwatch("gate"); after("lair", 1, lair) end
      end
      watch("gate", {
        -- others in the room attacked: wait until they're dead, then try again
        { "No way!  You're fighting for your life!", function()
            run.onRoom = nil
            fights = fights + 1
            if fights > 40 then return fail("Stuck in a fight at the gate to " .. b.name) end
            after("gate", 4, gate)
          end },
      }, 8, function()
        run.onRoom = nil
        if room() == b.room then return lair() end
        fail("The gate to " .. b.name .. " stayed shut: its guardian's seal is missing")
      end)
      send(LONG[b.dir])
    end, function() return N.held[b.seal] end)
  end
  if room() == b.room then return lair() end
  if not b.guard then return gate() end
  walkTo(b.guard.room, function()
    if N.held[b.seal] then return done() end
    scan({ b.guard.name }, function(counts)
      if N.held[b.seal] then return done() end
      if room() == b.room then return lair() end
      if (counts[b.guard.name] or 0) == 0 then return gate() end
      say("Fighting " .. b.guard.name .. " first")
      fight(b.guard.key, { b.guard.name }, function() after("guard", 1.5, gate) end, gate)
    end)
  end, function() return N.held[b.seal] end)
end

-- ---------------------------------------------------------------- the stages in order
-- Each guardian (if its seal isn't done yet), then its boss (if you don't carry that seal yet),
-- then the relic, the altar and Porunga.
local altar, porunga
nextStage = function()
  if not run.active then return end
  unwatch("guard")
  -- a relic in hand: straight to the altar (naga farm goes on for another one)
  if N.held[RELIC] and not run.farm then return altar() end
  local p = mine()
  for _, key in ipairs(N.ORDER) do
    if not p[key] then
      run.stage = key
      return TASKS[key]()
    end
    local b = N.BOSSES[N.GUARDS[key].boss]
    if not N.held[b.seal] and not run.skipped[b.name] then
      run.stage = key .. " boss"
      return bossRun(N.GUARDS[key].boss, function()
        if not N.held[b.seal] then run.skipped[b.name] = true end
        nextStage()
      end)
    end
  end
  local missing = {}
  for _, s in ipairs(N.SEALS) do if not N.held[s] then missing[#missing + 1] = s end end
  if N.held[RELIC] and not run.farm then return altar() end
  if #missing > 0 then
    return fail("Still missing " .. table.concat(missing, ", ") .. ": their bosses are back with the boss reset")
  end
  relic()
end

-- Once you've killed Ultimate Omega Porunga, Elder Moru greets you with "Namek breathes easier because of you."
-- and sends you to Elder Guru, but `say yes` still gets the relic (Vorricer, 31 December). Stay with him until
-- he hands it over: leaving after the yes lost the seals that same day.
local EASIER = "Elder Moru says, 'Namek breathes easier because of you.'"

-- Elder Moru turns the five seals into the Dragon Ascension Relic: `say yes`
relic = function()
  run.stage = "relic"
  say("The five seals: to Elder Moru for the Dragon Ascension Relic")
  local asked = false
  local function yes()
    if asked then return "keep" end
    asked = true
    after("yes", 1, function() send("say yes") end)
    return "keep"
  end
  visit({ name = "Elder Moru", room = HAVEN, outside = 19701 }, {
    { "Elder Moru asks, 'Have you gathered the five relics for the Ascension", yes },
    { "Elder Moru asks, 'Namek's savior, welcome!", yes },
    { "Elder Moru gives you Dragon Ascension Relic.", function()
        N.held[RELIC] = true
        for _, s in ipairs(N.SEALS) do N.held[s] = nil end
        if run.farm then
          local p = mine()
          p.relics = (p.relics or 0) + 1
          save()
          N.stop(true)
          return info("green", "Dragon Ascension Relic in hand (" .. p.relics .. " farmed), Porunga not summoned. naga farm for another one.")
        end
        after("altar", 2, altar)
      end },
    { "Elder Moru says, 'You do not seem to have the five relics.'", function()
        fail("Elder Moru doesn't see the five seals (carry them loose, not in a bag)")
      end },
    { EASIER, yes },
  }, 90, function() fail("Elder Moru didn't forge the relic") end)
end

-- The altar: Ascended Guardian Drakkorym (he turns into Corrupted Guardian Drakkorym), then the relic
-- into Omega Porunga's corpse
altar = function()
  run.stage = "altar"
  say("To the Altar of Dragon Ascension")
  local function raise()
    watch("raise", {
      { "Ultimate Omega Porunga rises slowly into the sky!", function() after("hunt", 5, porunga) end },
      { "You put Dragon Ascension Relic in Corpse of Omega Porunga.", function() N.held[RELIC] = nil; return "keep" end },
    }, 30, function() fail("`put relic porunga` didn't raise Ultimate Omega Porunga") end)
    send("put relic porunga")
  end
  watch("barrier", { { "An invisible barrier seems to be preventing you from entering the Altar.", function()
    fail("The altar barrier refused you: carry the Dragon Ascension Relic loose (not in a bag)")
  end } })
  walkTo(19860, function()
    unwatch("barrier")
    scan({ "Ascended Guardian Drakkorym", "Corrupted Guardian Drakkorym" }, function(counts)
      if (counts["Ascended Guardian Drakkorym"] or 0) + (counts["Corrupted Guardian Drakkorym"] or 0) == 0 then
        info("yellow", "Drakkorym isn't standing: trying the relic straight away")
        return raise()
      end
      say("Fighting Ascended Guardian Drakkorym")
      watch("transform", { { "Ascended Guardian Drakkorym convulses as emerald light tears through him", function()
        after("again", 2, function() send(N.attack .. " drakkorym") end)
      end } })
      -- killed quickly he dies as the Ascended one, without turning (Vorricer, 10 December)
      fight("drakkorym", { "Corrupted Guardian Drakkorym", "Ascended Guardian Drakkorym" }, function()
        unwatch("transform"); after("raise", 2, raise)
      end, function() unwatch("transform"); raise() end)
    end)
  end)
end

-- Ultimate Omega Porunga roams the Namek map: `pursue porunga` and fight him there. Three times he "spreads his wings and flies above the
-- clouds" to send Nagas into a village (Moori's, Kiromba's, Elder Guru's); then it waits for him to
-- come back ("Come, mortals.", or "flies off to terrorize the Namek Openworld!") and pursues again.
porunga = function()
  run.stage = "porunga"
  local tries = 0
  local hunt, waitForReturn
  local function caught()
    after("fight", 1, function()
      say("Fighting Ultimate Omega Porunga")
      watch("flown", { { "Ultimate Omega Porunga spreads his wings and flies above the clouds.", function()
        unwatch("fight")
        waitForReturn()
      end } })
      fight("porunga", { "Ultimate Omega Porunga" }, function()
        unwatch("flown")
        local p = mine()
        p.kills = (p.kills or 0) + 1
        save()
        after("loot", 2, function()
          send("get all")
          N.stop(true)
          info("green", "Ultimate Omega Porunga is dead (" .. p.kills .. " so far). naga start for another one.")
        end)
      end, function() unwatch("flown"); after("hunt", 5, hunt) end)
    end)
  end
  waitForReturn = function()
    tries = 0
    say("Ultimate Omega Porunga flew off to send the Nagas into a village: waiting for him to come back")
    watch("return", {
      { "[RAID: Ultimate Omega Porunga] Come, mortals.", function() after("hunt", 3, hunt) end },
      { "Ultimate Omega Porunga flies off to terrorize the Namek Openworld!", function() after("hunt", 3, hunt) end },
    }, 600, hunt)
  end
  local function later() after("hunt", 15, hunt) end
  hunt = function()
    tries = tries + 1
    if tries > 40 then return fail("Couldn't catch up with Ultimate Omega Porunga") end
    watch("pursue", {
      { "You have successfully tracked down Ultimate Omega Porunga!", caught },
      { "You're already in the same room!!", caught },
      { "You sense no ki.", later },
      { "You can't seem to quite sense their ki.", later },
      { "^You can't seem to sense .* ki from here", later },
      { "You can not concentrate while fighting.", function() after("hunt", 5, hunt) end },
    }, 180, hunt)
    send("pursue porunga")
  end
  say("Hunting Ultimate Omega Porunga")
  hunt()
end

-- ---------------------------------------------------------------- starting
local function begin(what)
  N.stop(true)
  run.active = true
  run.skipped = {}
  run.farm = what == "farm"
  if not room() then
    N.stop(true)
    return info("red", "No room number from MSDP: turn MSDP on in your client (in Mudlet, or install the MSDP package)")
  end
  inventory(function()
    if what == "porunga" then return porunga() end
    travel(function()
      if what == "relic" then return relic() end
      if what == "altar" then return altar() end
      -- Elder Moru first, the first time: `say I will` starts the seals
      local p = mine()
      if not (p.pell or p.kalo or p.torin or p.naava or p.rek) then
        run.stage = "moru"
        return visit({ name = "Elder Moru", room = HAVEN, outside = 19701 }, {
          { "Will you stop them? say 'I will'", function()
              watch("guard", { { "Elder Moru nods solemnly.", function() after("go", 2, nextStage) end } }, 15,
                function() nextStage() end)
              send("say I will")
            end },
          { "Elder Moru asks, 'Have you gathered the five relics", function() after("go", 1, nextStage) end },
          { "Elder Moru asks, 'Namek's savior, welcome!", function()
              local p = mine()
              for _, k in ipairs(N.ORDER) do p[k] = true end
              save()
              after("go", 1, nextStage)
            end },
          { "Elder Moru", function() return "keep" end },
        }, 40, function() nextStage() end)
      end
      nextStage()
    end)
  end)
end
N.begin = begin

-- every line from the game
function N.line(l)
  if not run.active then return end
  if run.looking then run.looking[#run.looking + 1] = l end
  if run.list then run.list.line(l) end
  if l == DEAD_ME then return fail("You died") end
  if run.walk then run.walk.line(l); if not run.active then return end end
  local get = l:match("^You get (Seal of [%a ]+)%.$")
  if get then N.held[get] = true end
  if l == "Elder Moru arranges the relics in a circle." then for _, s in ipairs(N.SEALS) do N.held[s] = nil end end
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

-- MSDP: a new room number
-- (from the MSDP package's MSDP.changed, or the raw msdp.ROOM_VNUM event: either can fire, or both)
local lastRoom
function N.onRoom(v)
  if v == nil or v == lastRoom then return end
  lastRoom = v
  if not run.active then return end
  if v == MIRE and run.stage ~= "kalo" then info("red", "In the Devouring Mire: recall") end
  if run.onRoom then run.onRoom(v) end
end
if type(registerAnonymousEventHandler) == "function" then
  if N.roomHandler and type(killAnonymousEventHandler) == "function" then killAnonymousEventHandler(N.roomHandler) end
  N.roomHandler = registerAnonymousEventHandler("MSDP.changed", function(_, kind, field, value)
    if kind == "Room" and field == "vnum" then N.onRoom(tonumber(value)) end
  end)
  if N.rawRoomHandler and type(killAnonymousEventHandler) == "function" then killAnonymousEventHandler(N.rawRoomHandler) end
  N.rawRoomHandler = registerAnonymousEventHandler("msdp.ROOM_VNUM", function()
    N.onRoom(room())
  end)
end

-- ---------------------------------------------------------------- commands
function N.status()
  local p = mine()
  local done = {}
  for _, k in ipairs(N.ORDER) do done[#done + 1] = N.GUARDS[k].name .. (p[k] and " done" or " not yet") end
  info("white", "Seals from the guardians: " .. table.concat(done, ", "))
  local held = {}
  for _, s in ipairs(N.SEALS) do if N.held[s] then held[#held + 1] = s end end
  info("white", "Seals carried (last checked): " .. (#held > 0 and table.concat(held, ", ") or "none")
    .. (N.held[RELIC] and "; the Dragon Ascension Relic" or ""))
  info("white", "Ultimate Omega Porunga kills: " .. (p.kills or 0) .. ", relics farmed: " .. (p.relics or 0) .. ". Attack: " .. N.attack
    .. (N.area and (", area attack for the marshlings: " .. N.area) or ""))
  if run.active then info("white", "Running: " .. tostring(run.stage)) end
end

N.HELP = {
  { "naga start",          "Everything from where you are: travel, the seals, the bosses, the relic, the altar, Porunga" },
  { "naga farm",           "The same, but stop once Elder Moru gives you the relic: no altar, no Porunga" },
  { "naga go",             "Only travel into the Naga Marsh (Zeno Button to Namek, survey, fly, enter)" },
  { "naga relic",          "Take the five seals to Elder Moru for the Dragon Ascension Relic, then the altar" },
  { "naga altar",          "Drakkorym on the altar, then raise and fight Ultimate Omega Porunga" },
  { "naga porunga",        "Hunt (pursue porunga) and fight Ultimate Omega Porunga, waiting while he raids the villages" },
  { "naga stop",           "Stop" },
  { "naga status",         "Which guardians' seals are done, which seals you carry, Porunga kills" },
  { "naga attack <cmd>",   "The command that starts each fight (now: `<cmd> <keyword>`)" },
  { "naga area <cmd|off>", "An area attack for the marshlings when two or more are in a room" },
  { "naga reset",          "Forget this character's guardian seals (they are asked again)" },
  { "naga update",         "Update this package" },
}
function N.help()
  info("cyan", "Naga Marsh and Ultimate Omega Porunga " .. N.VERSION .. " (needs MSDP: on in the CKMud clients, or the MSDP package in Mudlet):")
  for _, h in ipairs(N.HELP) do cecho(string.format("<white>  %-22s<grey>%s\n", h[1], h[2])) end
end

function N.command(c, arg)
  if c == nil or c == "help" then return N.help() end
  if c == "start" or c == "run" then return begin("start") end
  if c == "farm" then return begin("farm") end
  if c == "go" then
    N.stop(true); run.active = true; run.skipped = {}
    return travel(function() N.stop(true); info("green", "In the Naga Marsh") end)
  end
  if c == "relic" or c == "altar" or c == "porunga" then return begin(c) end
  if c == "stop" then return N.stop() end
  if c == "status" then return N.status() end
  if c == "attack" then
    if not arg then return info("white", "Attack: " .. N.attack) end
    N.attack = arg; save(); return info("white", "Attack: " .. arg)
  end
  if c == "area" then
    if not arg then return info("white", "Area attack: " .. (N.area or "none")) end
    N.area = (arg ~= "off") and arg or nil; save()
    return info("white", "Area attack: " .. (N.area or "none"))
  end
  if c == "reset" then N.progress[me() or "?"] = {}; save(); return info("white", "Forgot this character's guardian seals") end
  info("red", "Unknown command. Type `naga help`.")
end

-- Gumshoe's repeat waits while a run is going (tools/shared/CKMudBusy.lua)
if type(rawget(_G, "CKMudBusy")) == "table" then CKMudBusy.register("NagaMarsh", function() return run.active end) end
