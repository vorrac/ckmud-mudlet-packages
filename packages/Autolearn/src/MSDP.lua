-- Stats come straight from the shared MSDP package (it subscribes, converts and shares the values
-- for every CKMud package): AL.Player, AL.Room and AL.Target read through to MSDP.Player,
-- MSDP.Room and MSDP.Target, so the rest of Autolearn keeps reading Player.MaxPl, Room.Gravity,
-- Target.name, ... while holding only its own data (skills, prompt status, name, race).
local ck = AL.ck
local Player = ck:get_table("Player")
local Room = ck:get_table("Room")
local Target = ck:get_table("Target")
local MSDP = ck:get_table("API.MSDP")

local function shared() local M = rawget(_G, "MSDP"); return type(M) == "table" and M or nil end

-- Without the MSDP package (the CKMud clients can't run it; they have MSDP built in): read the
-- client's raw `msdp` table, converted the way the package does (numbers without commas).
local RAW = {
    Player = { Pl = "POWERLEVEL", MaxPl = "POWERLEVEL_MAX", BasePl = "BASE_PL", Level = "LEVEL",
        Ki = "KI", MaxKi = "KI_MAX", GK = "GODKI", MaxGK = "GODKI_MAX", Fatigue = "FATIGUE",
        MaxFatigue = "FATIGUE_MAX", Zenni = "ZENNI", Hitroll = "HITROLL", Damroll = "DAMROLL",
        Armor = "ARMOR", MaxGravity = "MAX_GRAVITY", UBS = "UBS", LBS = "LBS", Rage = "RAGE" },
    Room = { Gravity = "ROOM_GRAVITY", vnum = "ROOM_VNUM" },
    Target = { name = "OPPONENT_NAME", level = "OPPONENT_LEVEL", Health = "OPPONENT_HEALTH",
        MaxHealth = "OPPONENT_HEALTH_MAX" },
}
local STRINGS = { name = true }
local function raw(name)
    local m = rawget(_G, "msdp")
    if type(m) ~= "table" then return nil end
    local ok, v = pcall(function() return m[name] end)
    if ok then return v end
end
local function rawValue(kind, k)
    if kind == "Player" and (k == "Stats" or k == "BaseStats") then
        local t, any = {}, false
        for _, stat in ipairs({ "STR", "INT", "WIS", "SPD", "CON" }) do
            local v = tonumber((tostring(raw(stat .. (k == "BaseStats" and "_BASE" or "")) or ""):gsub(",", "")))
            if v then t[stat] = v; any = true end
        end
        return any and t or nil
    end
    local name = RAW[kind] and RAW[kind][k]
    if not name then return nil end
    local v = raw(name)
    if v == nil then return nil end
    if STRINGS[k] then return v end
    return tonumber((tostring(v):gsub(",", "")))
end
AL.rawMsdpValue = rawValue   -- (tests)

local function through(t, kind)
    setmetatable(t, { __index = function(_, k)
        local M = shared()
        if M then
            local src = M[kind]
            if src then return src[k] end
            return nil
        end
        return rawValue(kind, k)
    end })
end

-- Autolearn 4.0.0-4.0.2 copied the values in: drop those copies (a reinstall keeps AL), or they'd
-- hide the live ones. Its own fields stay.
local OWN = { name = true, race = true, Status = true, Rage = true, Skills = true, Attacks = true,
    Target = true, Target_Full = true }
do
    local M = shared()
    for k, v in pairs(Player) do
        if not OWN[k] and type(v) ~= "function" and (k == "Stats" or k == "BaseStats" or (M and M.Player[k] ~= nil)) then
            Player[k] = nil
        end
    end
    for _, t in ipairs({ Room, Target }) do
        for k in pairs(t) do if not k:find("^__") then t[k] = nil end end
    end
    AL.cmd_stack = nil
end
through(Player, "Player")
through(Room, "Room")
through(Target, "Target")

function AL.API:cmd_stack()
    local M = shared()
    if M then return M.cmd_stack end
    return tonumber(raw("CMD_STACK"))
end
function AL.API:cmd_stack_empty() return self:cmd_stack() == 0 end

-- No MSDP package and no raw msdp either: then there's nothing to read the stats from
local warned = false
local function needShared()
    if shared() or warned then return end
    if raw("POWERLEVEL") ~= nil or raw("UPDATE_EPOCH") ~= nil then return end
    warned = true
    cecho("\n<red>[ Autolearn ] no MSDP stats: turn MSDP on, or in Mudlet install MSDP.mpackage from the " ..
              "ckmud-mudlet-packages release, then reconnect.\n")
end

function MSDP:last_update()
    local M = shared()
    if M then return M:last_update() end
    return getEpoch() - tonumber((msdp and msdp.UPDATE_EPOCH) or 0)
end

-- the variables to ask for without the package
local WANT = { "UPDATE_EPOCH", "CMD_STACK", "STR", "INT", "WIS", "SPD", "CON",
    "STR_BASE", "INT_BASE", "WIS_BASE", "SPD_BASE", "CON_BASE" }
for _, kind in pairs(RAW) do for _, name in pairs(kind) do WANT[#WANT + 1] = name end end
table.sort(WANT)

function MSDP:report_names()
    local M = shared()
    if M then return M:report() end
    if type(sendMSDP) == "function" then pcall(sendMSDP, "REPORT", (table.unpack or unpack)(WANT)) end
    needShared()
end

-- AL.tick on every server update, for anything that hooks into it
registerNamedEventHandler("Autolearn", "MSDP tick", "MSDP.tick", function() raiseEvent("AL.tick") end)
-- without the package, the server's own tick (the package turns this one into MSDP.tick)
registerNamedEventHandler("Autolearn", "msdp tick", "msdp.UPDATE_EPOCH", function()
    if not shared() then raiseEvent("AL.tick") end
end)
registerNamedEventHandler("Autolearn", "MSDP REPORT", "sysConnectionEvent", function()
    tempTimer(2, function() if not shared() then MSDP:report_names() else needShared() end end)
end)
registerNamedEventHandler("Autolearn", "MSDP Player Reload", "AL.onPlayerReload", function() MSDP:report_names() end)
tempTimer(5, needShared)
