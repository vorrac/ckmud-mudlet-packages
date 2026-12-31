-- BossHelpers: counts down to CKMud's boss respawn. Type `boss help` for commands.
--
-- With the MSDP package installed, the server reports the next respawn itself
-- (BOSS_RESPAWN_AT), so the countdown is exact and nothing is sent. Without it, `uptime`
-- prints "Boss Respawn: 16 min 35 sec remaining": the package asks it quietly after each
-- respawn (and after you log in) and turns that into the countdown. Either way it warns
-- before the respawn.
BossHelpers = BossHelpers or BossTimer or {}
BossTimer = BossHelpers                    -- the package used to be called BossTimer: old scripts keep working
local BT = BossHelpers
-- reinstalled or updated mid-run: the old copy's timers and triggers would still fire into this one
-- (2026-12-20: an old timer stopped a new xmas run). Each copy keeps the ones it makes and the next
-- copy to load kills them, so an update stops a run in progress (start it again).
if type(BT._kill) == "function" then pcall(BT._kill) end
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
  BT._kill = function()
    for id in pairs(timers) do pcall(MUD.killTimer, id) end
    for id in pairs(trigs) do pcall(MUD.killTrigger, id) end
    timers, trigs = {}, {}
  end
end

-- ---------------------------------------------------------------- settings
BT.warnings   = BT.warnings or { 300, 60 }  -- seconds before the respawn to warn at
BT.cycle      = 1200                        -- bosses respawn about every 20 minutes (assumed until uptime says)
BT.recheck    = 60                          -- seconds after a respawn to ask `uptime` again
BT.afterLogin = 10                          -- seconds after connecting to ask `uptime`
BT.afterCopyover = 5                        -- seconds after a copyover to ask `uptime`
BT.unknownRetry = 300                       -- while the respawn time is unknown, ask `uptime` this often
BT.answerWait = 15                          -- an automatic check not answered by then is given up
BT.flash      = (BT.flash == nil) and true or BT.flash   -- flash Mudlet's taskbar icon at respawn

-- ---------------------------------------------------------------- state
BT.respawnAt = BT.respawnAt or nil          -- epoch of the next respawn
BT._timers   = BT._timers or {}

local function info(color, msg) cecho("\n<" .. color .. ">[Boss] " .. msg .. "\n") end

function BT.fmt(secs)
  secs = math.max(0, math.floor(secs + 0.5))
  local h, m, s = math.floor(secs / 3600), math.floor(secs % 3600 / 60), secs % 60
  if h > 0 then return string.format("%dh %02dm %02ds", h, m, s) end
  return string.format("%dm %02ds", m, s)
end

function BT.remaining()
  return BT.respawnAt and (BT.respawnAt - getEpoch()) or nil
end

-- "16 min 35 sec", "1 hour 2 min", "45 sec", "2 hours" ... -> seconds
function BT.parse(text)
  local total, found = 0, false
  for n, unit in text:lower():gmatch("(%d+)%s*(%a+)") do
    local mult = unit:match("^h") and 3600 or unit:match("^m") and 60 or unit:match("^s") and 1
    if mult then
      total, found = total + tonumber(n) * mult, true
    end
  end
  return found and total or nil
end

local function clearTimers()
  for _, id in ipairs(BT._timers) do killTimer(id) end
  BT._timers = {}
end

local function at(secsFromNow, fn)
  if secsFromNow >= 0 then BT._timers[#BT._timers + 1] = tempTimer(secsFromNow, fn) end
end

-- ---------------------------------------------------------------- the countdown
-- Count down `secs` to the next respawn, with warnings. estimated = assumed (20 minutes
-- after a respawn or copyover) rather than read from `uptime`; it's shown with a "~".
function BT.startCountdown(secs, estimated)
  BT.respawnAt = getEpoch() + secs
  BT.estimated = estimated or false
  clearTimers()
  for _, w in ipairs(BT.warnings) do
    if secs > w then
      at(secs - w, function() info("yellow", "Bosses respawn in " .. BT.fmt(w) .. "!") end)
    end
  end
  at(secs, BT.respawned)
  BT.refresh()
end

-- Called by the trigger on "Boss Respawn: <time> remaining": the exact time
function BT.onRespawnLine(text)
  local secs = BT.parse(text)
  if not secs then return end
  BT.checkingAt, BT.viaMSDP = nil, false
  BT.startCountdown(secs, false)
end

function BT.respawned()
  info("green", "Bosses have respawned!")
  if BT.flash then alert(10) end
  BT.startCountdown(BT.cycle, true)              -- the next one is about 20 minutes away...
  at(BT.recheck, function() BT.check(true) end)  -- ...uptime will say exactly
end

-- ---------------------------------------------------------------- MSDP
-- The next respawn (epoch seconds) as the server reports it, when it's still ahead: Mudlet's
-- own msdp table (filled once the MSDP package subscribes), else the MSDP package's copy
function BT.msdpRespawn()
  local raw = type(rawget(_G, "msdp")) == "table" and rawget(_G, "msdp").BOSS_RESPAWN_AT
  local P = rawget(_G, "MSDP")
  local v = tonumber(raw) or (type(P) == "table" and tonumber(P.boss_respawn_at)) or nil
  if v and v > getEpoch() then return v end
end

-- Count down to what MSDP says; true if it said anything
function BT.onMSDP()
  local v = BT.msdpRespawn()
  if not v then return false end
  BT.viaMSDP = true
  if not (BT.respawnAt and not BT.estimated and math.abs(BT.respawnAt - v) < 2) then
    BT.checkingAt = nil
    BT.startCountdown(v - getEpoch(), false)
  end
  return true
end

registerNamedEventHandler("BossHelpers", "msdp", "msdp.BOSS_RESPAWN_AT", function() BT.onMSDP() end)

-- ---------------------------------------------------------------- asking `uptime`
-- quiet = hide the uptime block on screen (automatic checks). Automatic checks use MSDP
-- instead when it knows the respawn.
function BT.check(quiet)
  if quiet and BT.onMSDP() then return end
  BT.quiet = quiet or false
  BT.checkingAt = getEpoch()
  send("uptime", false)
  -- If it's never answered (lag, a disconnect), stop waiting: otherwise the next
  -- uptime you type yourself would be hidden
  if BT._answerTimer then killTimer(BT._answerTimer) end
  BT._answerTimer = tempTimer(BT.answerWait, function()
    BT._answerTimer = nil
    if not BT._gag then BT.quiet = false end
    BT.checkingAt = nil
  end)
end

local function connected()
  local ok, _, _, isConnected = pcall(getConnectionInfo)
  if ok and isConnected ~= nil then return isConnected end
  return true                                -- older Mudlet without getConnectionInfo
end

-- Ask quietly whenever the respawn time is unknown or only estimated: after installing
-- or reloading the package, after a check that went unanswered, ... (not while one is pending)
function BT.ensureKnown()
  if (BT.respawnAt and not BT.estimated) or BT.checkingAt or not connected() then return end
  BT.check(true)
end

-- The uptime block runs from "CKMud System Information:" to its second border line.
-- When the check was automatic, hide every line of it (the triggers still read them).
function BT.blockStart()
  if not BT.quiet then return end
  if BT._answerTimer then killTimer(BT._answerTimer); BT._answerTimer = nil end
  deleteLine()
  local borders = 0
  if BT._gag then killTrigger(BT._gag) end
  BT._gag = tempRegexTrigger("^", function()
    deleteLine()
    if line:match("^o%-+o$") then
      borders = borders + 1
      if borders == 2 then
        killTrigger(BT._gag)
        BT._gag, BT.quiet = nil, false
      end
    end
  end)
end

-- "Copyover recovery complete.": the server restarted, so uptime and the respawn timer
-- started over. Drop the old countdown and read the new one.
function BT.onCopyover()
  info("white", "Server restarted (copyover) - boss respawn in about 20 minutes, checking uptime")
  BT.startCountdown(BT.cycle, true)
  at(BT.afterCopyover, function() BT.check(true) end)
end

registerNamedEventHandler("BossHelpers", "login", "sysConnectionEvent", function()
  at(BT.afterLogin, function() BT.check(true) end)
end)

registerNamedTimer("BossHelpers", "unknown", BT.unknownRetry, BT.ensureKnown, true)
tempTimer(5, BT.ensureKnown)                -- just installed or reloaded mid-session

-- ---------------------------------------------------------------- window
function BT.showWindow(show)
  -- the CKMud client has no windows (no Geyser): the countdown stays in boss status there
  if show and not (rawget(_G, "Adjustable") and rawget(_G, "Geyser")) then
    return info("yellow", "The respawn window needs Mudlet; use boss status here")
  end
  if show and not BT.container then
    BT.container = Adjustable.Container:new({
      name = "Boss Respawn", x = "70%", y = "40%", width = "230px", height = "60px",
      titleText = "Boss Respawn",
    })
    BT.label = Geyser.Label:new({ name = "BossHelpersLabel", x = 0, y = 0, width = "100%", height = "100%" },
      BT.container.Inside)
    BT.label:setStyleSheet("background-color: #0a0a0a; qproperty-alignment: 'AlignCenter';")
  end
  if BT.container then
    if show then BT.container:show() else BT.container:hide() end
  end
  BT.windowOn = show
  if show then
    registerNamedTimer("BossHelpers", "window", 1, BT.refresh, true)
  else
    deleteNamedTimer("BossHelpers", "window")
  end
  BT.refresh()
end

function BT.refresh()
  if not (BT.windowOn and BT.label) then return end
  local left = BT.remaining()
  local text, color
  if not left then
    text, color = "unknown - type uptime", "grey"
  else
    text = (BT.estimated and "~" or "") .. BT.fmt(left)
    color = left <= 60 and "red" or left <= 300 and "orange" or "lime"
  end
  BT.label:echo("<center><font size=5 color='" .. color .. "'>" .. text .. "</font></center>")
end

-- ---------------------------------------------------------------- auto vitamin
-- `boss vitamin on`: in a fight, when your powerlevel drops below `vitAt`% it swallows a
-- senzu (always first, unless it's on cooldown), else a vitamin. The keywords in `vitItems` are tried in order ("swallow <keyword>"); one you
-- don't have ("You don't seem to have a vitamin.") is skipped until the fight ends. It
-- waits for "You feel healthier after eating ..." (or 3 seconds) before swallowing again.
-- The powerlevel comes from MSDP (POWERLEVEL / POWERLEVEL_MAX), else from the prompt's
-- "[Pl: 1,234 56% |". With MSDP it only swallows while you have an opponent.
BT.vitAuto  = BT.vitAuto or false
BT.vitAt    = BT.vitAt or 40
BT.vitItems = BT.vitItems or { "vitamin" }
BT.vitWait  = 3                           -- seconds to wait for an answer before trying again
BT._vitOut  = BT._vitOut or {}            -- keyword -> true: none left this fight

-- Senzu: a cooldown of minutes ("You can not swallow a senzu bean again for 3 minutes.", then
-- "You can now swallow senzu beans again."). Tracked even with auto vitamin off, so beans
-- swallowed by hand count too.
BT.senzuCooldown = 300                    -- seconds to leave it alone if the game never says it's ready
BT.senzuUntil = BT.senzuUntil or 0

local function msdpTable() local m = rawget(_G, "msdp"); return type(m) == "table" and m or nil end

function BT.vitFighting()
  local m = msdpTable()
  if not (m and m.OPPONENT_LEVEL ~= nil) then return true end   -- no MSDP: trust the threshold
  return (tonumber(m.OPPONENT_LEVEL) or 0) ~= 0
end

function BT.vitPick()
  if not BT._vitOut.senzu and getEpoch() >= BT.senzuUntil then return "senzu" end
  for _, kw in ipairs(BT.vitItems) do
    if kw ~= "senzu" and not BT._vitOut[kw] then return kw end
  end
end

function BT.vitCheck(pct)
  if pct then BT.vitPct = pct end
  pct = BT.vitPct
  if not (BT.vitAuto and pct and pct < BT.vitAt) or BT._vitPending or getEpoch() < (BT._vitHold or 0)
    or not BT.vitFighting() then return end
  local kw = BT.vitPick()
  if not kw then
    if not BT._vitWarned then
      BT._vitWarned = true
      info("yellow", "Powerlevel " .. pct .. "%, no senzu ready and no vitamins left (" .. table.concat(BT.vitItems, ", ") .. ")")
    end
    return
  end
  BT._vitPending = kw
  BT._vitTimer = tempTimer(BT.vitWait, function()
    BT._vitTimer, BT._vitPending = nil, nil
    if kw == "senzu" then BT.senzuUntil = getEpoch() + 30 end   -- no answer: a vitamin now, a senzu again later
    BT.vitCheck()
  end)
  send("swallow " .. kw, false)
end

-- Heal nothing for this many seconds and forget the last reading. Other packages call it too
-- (GomahQuest once the King is dead), so all the healing stays here.
function BT.vitPause(secs)
  BT._vitHold = math.max(BT._vitHold or 0, getEpoch() + (tonumber(secs) or 0))
  BT.vitPct = nil
end

local function vitDone()
  if BT._vitTimer then killTimer(BT._vitTimer); BT._vitTimer = nil end
  BT._vitPending = nil
end

-- What the game says about senzus, whoever swallowed one (auto vitamin or you)
local function senzuLine(l)
  local mine = BT._vitPending == "senzu"
  if l:find("^You can now swallow senzu beans again") then
    BT.senzuUntil = 0
  elseif l:find("^You pluck the bean from .* and swallow it") or l:find("^You swallow .*Senzu Bean") then
    BT.senzuUntil = getEpoch() + BT.senzuCooldown
    -- it heals fully, but the next prompt can still show the old %: wait for a fresh one
    BT.vitPause(2)
    if mine then vitDone() end
  elseif l:find("^You can not swallow a senzu bean again") then
    BT.senzuUntil = getEpoch() + (tonumber(l:match("for (%d+) minute")) or 1) * 60
    if mine then vitDone(); BT.vitCheck() end   -- straight on to a vitamin
  end
end

-- Lines that answer a swallow, and the prompt's powerlevel when there's no MSDP
function BT.vitLine(l)
  senzuLine(l)
  if not BT.vitAuto then return end
  if BT._vitPending then
    if l:find("^You feel healthier after eating") then
      vitDone()
      BT.vitPause(3)                       -- the old % is still reported for a moment: a second one would be wasted
    elseif l:find("^You don't seem to have") or l:find("^You can only swallow senzu beans") then
      local kw = BT._vitPending
      BT._vitOut[kw] = true
      vitDone()
      if l:find("^You can only") then info("yellow", "'" .. kw .. "' isn't a vitamin you can swallow; skipping it") end
      BT.vitCheck()
    end
  end
  if not (msdpTable() and msdpTable().POWERLEVEL_MAX) then
    local pct = l:match("^%[Pl: [%d,]+ (%d+)%%")
    if pct then BT.vitCheck(tonumber(pct)) end
  end
end

function BT.vitMSDP()
  local m = msdpTable()
  local c, x = tonumber(m and m.POWERLEVEL), tonumber(m and m.POWERLEVEL_MAX)
  if c and x and x > 0 then BT.vitCheck(math.floor(c / x * 100)) end
end

-- The fight is over: vitamins you ran out of may be back (bought, picked up) next time
function BT.vitFightOver()
  local m = msdpTable()
  if m and (tonumber(m.OPPONENT_LEVEL) or 0) == 0 then BT._vitOut, BT._vitWarned = {}, nil end
end

if type(registerNamedEventHandler) == "function" then
  registerNamedEventHandler("BossHelpers", "vit pl", "msdp.POWERLEVEL", function() BT.vitMSDP() end)
  registerNamedEventHandler("BossHelpers", "vit plmax", "msdp.POWERLEVEL_MAX", function() BT.vitMSDP() end)
  registerNamedEventHandler("BossHelpers", "vit opp", "msdp.OPPONENT_LEVEL", function() BT.vitFightOver() end)
end

function BT.vitCommand(arg)
  local sub, rest = (arg or ""):match("^(%S*)%s*(.-)%s*$")
  if sub == "on" or sub == "off" then
    BT.vitAuto = sub == "on"
    if not BT.vitAuto then vitDone() end
  elseif sub == "at" then
    local n = tonumber((rest:gsub("%%", "")))
    if not (n and n > 0 and n < 100) then return info("yellow", "Use a percentage: boss vitamin at 40") end
    BT.vitAt = n
  elseif sub == "use" then
    local list = {}
    for piece in rest:gmatch("[^,]+") do
      local kw = piece:match("^%s*(.-)%s*$")
      if kw ~= "" then list[#list + 1] = kw end
    end
    if #list == 0 then return info("yellow", "Name what to swallow, best first: boss vitamin use rum, lotus, vitamin") end
    BT.vitItems, BT._vitOut, BT._vitWarned = list, {}, nil
  elseif sub ~= "" then
    return info("yellow", "Use: boss vitamin on|off, boss vitamin at <percent>, boss vitamin use <keyword, ...>")
  end
  if sub ~= "" then BT.save() end
  info("white", "Auto vitamin " .. (BT.vitAuto and "on" or "off") .. ": below " .. BT.vitAt
    .. "% powerlevel in a fight it swallows a senzu if it's ready, else " .. table.concat(BT.vitItems, ", then ")
    .. (rawget(_G, "msdp") and "" or " (no MSDP: reads the prompt's Pl %)"))
end

-- ---------------------------------------------------------------- saved settings
-- The window, the warnings and the flash survive restarts (the window's place and size
-- are saved by Mudlet's Adjustable.Container itself).
BT.SAVE_FILE = getMudletHomeDir() .. "/BossHelpers.lua"

function BT.save()
  pcall(table.save, BT.SAVE_FILE, { window = BT.windowOn or false, warnings = BT.warnings, flash = BT.flash,
    vitAuto = BT.vitAuto, vitAt = BT.vitAt, vitItems = BT.vitItems, sbAttack = BT.sbAttack, sbLoot = BT.sbLoot, sbSpace = BT.sbSpace })
end

function BT.load()
  local saved, file = {}, BT.SAVE_FILE
  if not io.exists(file) then file = getMudletHomeDir() .. "/BossTimer.lua" end   -- settings from before the rename
  if not (io.exists(file) and pcall(table.load, file, saved)) then return end
  if type(saved.warnings) == "table" then BT.warnings = saved.warnings end
  if saved.flash ~= nil then BT.flash = saved.flash end
  if saved.vitAuto ~= nil then BT.vitAuto = saved.vitAuto end
  if tonumber(saved.vitAt) then BT.vitAt = tonumber(saved.vitAt) end
  if type(saved.vitItems) == "table" and #saved.vitItems > 0 then BT.vitItems = saved.vitItems end
  if type(saved.sbAttack) == "string" and saved.sbAttack ~= "" then BT.sbAttack = saved.sbAttack end
  if type(saved.sbLoot) == "table" then BT.sbLoot = saved.sbLoot end
  if type(saved.sbSpace) == "string" and saved.sbSpace ~= "" then BT.sbSpace = saved.sbSpace end
  if saved.window then BT.showWindow(true) end
end

-- ---------------------------------------------------------------- finding a boss on the map
-- `boss find`: walk to the nearest 👹 on the world map (for bosses `pursue` can't reach).
-- The room map is drawn between two "o----o" lines with you as 🧍. Each map cell is two
-- columns wide (an emoji, or two plain characters like "▒░" / "~ "), so the boss's offset
-- is (column difference / 2, row difference). Far away it dashes (10 rooms), close it walks.
BT.dashCmd   = BT.dashCmd or "dash %s"   -- how to dash in a direction
BT.dashFrom  = BT.dashFrom or 10         -- dash when the boss is at least this many rooms away
BT.findSteps = BT.findSteps or 40        -- give up after this many moves towards a boss
BT.searchDashes = BT.searchDashes or 150 -- give up searching after this many dashes
BT.ME, BT.BOSS = "🧍", "👹"

local WIDE = { [0x2757] = true, [0x2753] = true, [0x2754] = true, [0x2755] = true, [0x2B50] = true,
  [0x2B55] = true, [0x26A1] = true, [0x26D4] = true, [0x26EA] = true, [0x26F2] = true, [0x26F3] = true,
  [0x26F5] = true, [0x26FA] = true, [0x26FD] = true, [0x2705] = true, [0x274C] = true, [0x2728] = true,
  [0x231A] = true, [0x231B] = true, [0x23F0] = true, [0x23F3] = true, [0x2614] = true, [0x2615] = true }

-- The screen column each character starts at: { {col, char}, ... }
function BT.cells(line)
  local out, col, i = {}, 0, 1
  while i <= #line do
    local b = line:byte(i)
    local len = b >= 0xF0 and 4 or b >= 0xE0 and 3 or b >= 0xC0 and 2 or 1
    local ch = line:sub(i, i + len - 1)
    local cp = b
    if len == 2 then cp = (b % 32) * 64 + line:byte(i + 1) % 64
    elseif len == 3 then cp = (b % 16) * 4096 + (line:byte(i + 1) % 64) * 64 + line:byte(i + 2) % 64
    elseif len == 4 then cp = (b % 8) * 262144 + (line:byte(i + 1) % 64) * 4096 + (line:byte(i + 2) % 64) * 64 + line:byte(i + 3) % 64 end
    local w = (cp == 0xFE0F or cp == 0x200D) and 0 or (cp >= 0x1F000 or WIDE[cp]) and 2 or 1
    out[#out + 1] = { col, ch }
    col = col + w
    i = i + len
  end
  return out
end

-- Where 🧍 and every 👹 are in a map (a list of rows): me = {x, y}, bosses = { {dx, dy}, ... }
function BT.readMap(rows)
  local me, found = nil, {}
  for y, row in ipairs(rows) do
    for _, c in ipairs(BT.cells(row)) do
      if c[2] == BT.ME then me = { c[1], y }
      elseif c[2] == BT.BOSS then found[#found + 1] = { c[1], y } end
    end
  end
  if not me then return nil end
  local bosses = {}
  for _, b in ipairs(found) do
    bosses[#bosses + 1] = { math.floor((b[1] - me[1]) / 2 + 0.5), b[2] - me[2] }
  end
  table.sort(bosses, function(a, b)
    return math.abs(a[1]) + math.abs(a[2]) < math.abs(b[1]) + math.abs(b[2])
  end)
  return bosses
end

-- Map capture: every line is offered; "o---o" borders open and close a map.
local mapRows
function BT.line(l)
  BT.vitLine(l)
  BT.sbLine(l)
  if l:match("^%s*o%-%-%-%-%-%-%-%-%-%-+o%s*$") then
    if mapRows and #mapRows > 0 then
      local bosses = BT.readMap(mapRows)
      if bosses then mapRows = nil; return BT.onMap(bosses) end
    end
    mapRows = {}                       -- (a border with no 🧍 inside starts again)
  elseif mapRows then
    mapRows[#mapRows + 1] = l
    if #mapRows > 25 then mapRows = nil end
  end
  local h = BT.hunt
  -- How a dash ends (from the log):
  --   all 10 rooms:        ... "You fly quickly through the area!"
  --   edge after a few:    ... "Alas, you cannot go that way..." / "Your dash is halted by an obstacle."
  --                            / "You fly quickly through the area!"
  --   edge right away:     "Alas, ..." / "Your dash is halted ..." / "You can't dash in that direction."
  -- So only "fly quickly" and "can't dash" end it; "Alas" / "halted" just mark it as stopped short.
  if h and h.dashing then
    if l:find("Alas, you cannot go that way", 1, true) or l:find("Your dash is halted by an obstacle", 1, true) then
      h.blocked = true
    elseif l:find("quickly through the area", 1, true) then BT.dashDone(not h.blocked, true)
    elseif l:find("You can't dash in that direction", 1, true) then BT.dashDone(false, false) end
  elseif h and h.walking and l:find("Alas, you cannot go that way", 1, true) then
    BT.stopHunt("yellow", "Something's in the way, couldn't walk on")
  end
end

local function dist(b) return math.max(math.abs(b[1]), math.abs(b[2])) end

function BT.stopHunt(color, msg)
  local h = BT.hunt
  if h and h.timer then killTimer(h.timer) end
  BT.hunt = nil
  if msg then info(color, msg) end
  -- `boss spawn` waiting on the map: found it (green) or not
  if h and h.onEnd then h.onEnd(color == "green") end
end

local function huntTimeout()
  local h = BT.hunt
  if h.timer then killTimer(h.timer) end
  h.timer = tempTimer(15, function()
    if BT.hunt == h then BT.stopHunt("yellow", "Stopped looking: no answer to the last move") end
  end)
end

local function dash(dir)
  local h = BT.hunt
  h.dashing, h.walking, h.blocked, h.moves = true, false, false, h.moves + 1
  send(BT.dashCmd:format(dir))
  huntTimeout()
end

-- Searching, when no 👹 is in sight: dash north to the edge, then west (the north-west corner),
-- then sweep: east to the edge, 10 rooms south, west to the edge, 10 south... The map shows 5 rows
-- above and below you, so 10-room strips miss nothing. Any 👹 seen on the way ends the search.
local OPP = { e = "w", w = "e" }
function BT.searchNext(ok, moved)
  local h = BT.hunt
  if h.moves >= BT.searchDashes then return BT.stopHunt("yellow", "Searched " .. h.moves .. " dashes without finding a boss") end
  local st = h.stage
  if st == "north" then
    if ok then return dash("n") end
    h.stage = "west"; return dash("w")
  elseif st == "west" then
    if ok then return dash("w") end
    h.stage, h.dir = "sweep", "e"; info("white", "In the corner: sweeping the map"); return dash("e")
  elseif st == "sweep" then
    if ok then return dash(h.dir) end
    if h.lastRow then return BT.stopHunt("yellow", "Swept the whole map: no " .. BT.BOSS .. " anywhere") end
    h.stage = "down"; return dash("s")
  elseif st == "down" then
    -- couldn't go south at all: that was the bottom row. Went part of the way: sweep this last row too
    if not moved then return BT.stopHunt("yellow", "Swept the whole map: no " .. BT.BOSS .. " anywhere") end
    h.lastRow = not ok
    h.stage, h.dir = "sweep", OPP[h.dir]; return dash(h.dir)
  end
end

-- A dash finished: on (ok) or stopped at an edge / obstacle
function BT.dashDone(ok, moved)
  local h = BT.hunt
  h.dashing = false
  if h.mode == "search" and not h.spotted then return BT.searchNext(ok, moved) end
  -- approaching, or a 👹 went by during the search: look where we are now
  h.mode, h.spotted = "approach", false
  send("look")
  huntTimeout()
end

function BT.onMap(bosses)
  local h = BT.hunt
  if not h then return end
  if h.dashing then
    if h.mode == "search" and bosses[1] and not h.spotted then h.spotted = true; info("green", BT.BOSS .. " spotted!") end
    return
  end
  local b = bosses[1]
  if not b then
    if h.last and dist(h.last) <= 1 then return BT.stopHunt("green", "You're on the boss: it's in this room") end
    if h.mode == "search" or h.searched then
      return BT.stopHunt("yellow", "Lost sight of the boss")
    end
    -- nothing in sight: search the map
    info("white", "No " .. BT.BOSS .. " in sight: heading for the north-west corner, then sweeping the map")
    h.mode, h.stage, h.searched = "search", "north", true
    return dash("n")
  end
  if h.steps >= BT.findSteps then return BT.stopHunt("yellow", "Gave up after " .. h.steps .. " moves") end
  local dx, dy = b[1], b[2]
  if h.steps == 0 then
    info("white", BT.BOSS .. " " .. math.abs(dy) .. (dy < 0 and " north" or " south") .. ", " ..
      math.abs(dx) .. (dx < 0 and " west" or " east") .. ": on the way")
  end
  local dir, n
  if math.abs(dx) >= math.abs(dy) then dir, n = dx > 0 and "e" or "w", math.abs(dx)
  else dir, n = dy > 0 and "s" or "n", math.abs(dy) end
  h.last, h.steps = b, h.steps + 1
  if n >= BT.dashFrom then return dash(dir) end
  h.walking = true
  send(dir)
  huntTimeout()
end

function BT.find(onEnd)
  BT.stopHunt()
  BT.hunt = { mode = "approach", moves = 0, steps = 0, onEnd = onEnd }
  send("look")
  huntTimeout()
end

-- ---------------------------------------------------------------- `boss` alias
-- ---------------------------------------------------------------- space bosses
-- `boss spawn <name>`: `request boss` lists the space bosses (the numbers move as bosses are
-- added, so the boss is found by name), `request boss <n>` summons it ("You successfully summon
-- Golden Cell in Space for 5,000 tokens!"), then: pursue it, kill it, and kill whatever it
-- brings, in the room or by pursuit, until nothing new turns up. `boss farm` does it again and
-- again. From the logs (July-December 2026):
--   Tapion           Tapion, then Hirudegarn ("[Quest: Hirudegarn] RaaaarRrGGggGg!", pursue him), or
--                    Fused Zamasu right there ("[Quest: Fused Zamasu] You thought you could seal me
--                    forever!"), now and then Goku Black after him
--   Bio-Marquis      Bio-Oozaru Marquis Glacius, now and then the Ginyu Force after it (they drop into
--                    the room: "[RAID] Guldo stands at the back of the formation ...")
--   The Gamma Brothers  Gamma-2 and Gamma-1, now and then Cell Max's Exposed Cranium, Cell Max (with
--                    Cell Max Juniors, and Orange Piccolo joins in)
--   Dabura           Demon King Dabura, now and then Innocent Buu ("[Quest: Innocent Buu] ..."), Ultimate Buu,
--                    or Majin Vegeta ("[Quest: Majin Vegeta] Come face me if you dare!")
--   Vegito           Vegito, then SSJ, SSJ2, SSJ3, SSJG and SSJB Vegito, one after the other in place
--   Dark Prince Magus  Magus the Dark Prince, then Shadow Lord Draza (pursue draza) and (Super) Shadow
--                    Lord Draza (pursue 2.draza)
--   Beerus           Beerus, now and then Awakened Beerus with Whis, Hit, Frost and Cabba
--   Golden Cell      now and then Hell Fighter 17 and Android 17, who merge into Super 17 (Dr. Gero, Dr. Myuu)
-- `[RAID: <name>]` and `[Quest: <name>]` are channels: they show other players' raids too, so only
-- names known for this boss, or bosses really in the room, are chased.
BT.sbAttack = BT.sbAttack or "kill"        -- starts each fight: `<attack> <keyword>`
BT.sbLoot   = BT.sbLoot or { "all" }       -- `get <keyword>` each in the room after every kill (default: get all)
BT.sbSpace  = BT.sbSpace or "crecall;leave" -- gets you into space, where summoned bosses appear (`boss space`)
BT.sbRivalHit  = 15                        -- seconds between attacks on a rival (a nemesis takes a while)
BT.sbRivalWait = 600                       -- a rival not dead by then is left alone
BT.sbQuiet  = 8                            -- seconds with nothing new after a kill: the chain is done
BT.sbWaitSpawned = 60                      -- "Already Spawned": look at the list again this often
BT.sbWaitTries = 15                        -- ... this many times

-- list name -> pursue keyword, the names it goes by in the game, and what may come after it
-- (key: pursue/kill keyword; seek: pursue it after the room is clear even unannounced)
BT.SPACE = {
  ["Hercule the Champion"] = { key = "hercule" },
  ["Dabura"]  = { key = "dabura", names = { "Demon King Dabura" },
                  after = { { "Innocent Buu", key = "buu" }, { "Ultimate Buu", key = "buu" },
                            -- "[Quest: Majin Vegeta] Come face me if you dare!" (`p majin`, `p vegeta` both found him)
                            { "Majin Vegeta", key = "majin" } } },
  ["Broly"]   = { key = "broly" },
  ["Tapion"]  = { key = "tapion",
                  after = { { "Hirudegarn", key = "hirud" }, { "Fused Zamasu", key = "zamasu" },
                            { "Goku Black", key = "black" } } },
  ["Bio-Marquis"] = { key = "bio", names = { "Bio-Oozaru Marquis Glacius" },
                  after = { { "Guldo", key = "guldo" }, { "Jeice", key = "jeice" }, { "Burter", key = "burter" },
                            { "Recoome", key = "recoome" }, { "Captain Ginyu", key = "ginyu" } } },
  ["Raifujin"] = { key = "raif", names = { "Raifujin, the Skybreaker" } },
  ["Super Saiyan Fasha"] = { key = "fasha" },
  ["Dark Prince Magus"] = { key = "magus", names = { "Magus the Dark Prince" },
                  after = { { "Shadow Lord Draza", key = "draza", seek = true },
                            { "(Super) Shadow Lord Draza", key = "draza", seekKey = "2.draza", seek = true } } },
  ["Myu'jin"] = { key = "myu" },
  -- 2026-12-15: after Golden Cell, "[RAID] Hell Fighter 17 stands here ..." and "[RAID] Android 17 stands
  -- here ...": "Something rattles loose onto the ground as the merge takes him." and they're Super 17
  -- (Dr. Gero and Dr. Myuu in it too: "If I go, I am taking this whole room with me!")
  ["Golden Cell"] = { key = "golden",
                  after = { { "Hell Fighter 17", key = "17" }, { "Android 17", key = "17" }, { "Super 17", key = "17" },
                            { "Dr. Gero", key = "gero" }, { "Dr. Myuu", key = "myuu" } } },
  ["SSJ Gogeta"] = { key = "gogeta", names = { "SSJ4 Gogeta" } },
  ["UI Temporalis"] = { key = "temporalis" },
  ["UE Exarion"] = { key = "exarion" },
  ["Yamoshi"] = { key = "yamoshi" },
  ["Gojira"] = { key = "gojira" },
  ["Sir Hareington"] = { key = "hareington" },
  ["Cornacopia"] = { key = "cornacopia" },
  ["Nutcracker Titan"] = { key = "nutcracker" },
  ["Metal King Slime"] = { key = "slime" },
  ["Beerus"]  = { key = "beerus", names = { "Beerus the God of Destruction" },
                  after = { { "Awakened Beerus", key = "beerus" }, { "Attendant Whis", key = "whis" },
                            { "Hit", key = "hit" }, { "Frost", key = "frost" }, { "Cabba", key = "cabba" } } },
  ["Whis"] = { key = "whis" },
  -- "Lavos the Dream Devourer - The dark expanse of space" on `where`, but `p lavos`: "You sense
  -- no ki." (2026-12-15): found on the space map instead, like boss find
  ["Dream Devourer"] = { key = "lavos", names = { "Lavos the Dream Devourer" }, map = true },
  ["Hit"] = { key = "hit" },
  ["AE Paragus"] = { key = "paragus" },
  ["Blaze Ukolo"] = { key = "ukolo" },
  ["The Gamma Brothers"] = { key = "gamma", names = { "Gamma-1", "Gamma-2" },
                  after = { { "Cell Max's Exposed Cranium", key = "cranium" }, { "Cell Max", key = "cell" },
                            { "Cell Max Junior", key = "junior" }, { "Orange Piccolo", key = "piccolo" } } },
  ["King and Queen Cold"] = { key = "cold" },
  ["Ascendant Bayse"] = { key = "bayse" },
  ["Enraged Garmyr"] = { key = "garmyr" },
  ["The Great Pumpkin"] = { key = "pumpkin" },
  ["The Wicker Lord"] = { key = "wicker" },
  ["Vegito"]  = { key = "vegito",
                  after = { { "SSJ Vegito", key = "vegito" }, { "SSJ2 Vegito", key = "vegito" }, { "SSJ3 Vegito", key = "vegito" },
                            { "SSJG Vegito", key = "vegito" }, { "SSJB Vegito", key = "vegito" } } },
}

local sb                                   -- the run: nil when idle
local function lower(s) return (s or ""):lower() end
local function has(l, s) return l:find(s, 1, true) ~= nil end

local function sbClear()
  if not sb then return end
  for _, id in pairs(sb.timers) do killTimer(id) end
  sb.timers, sb.watch = {}, {}
end
-- watch lines: { { plain text or ^pattern, fn(line, caps...) }, ... }; secs: give up -> onTimeout
local function sbOn(key, list, secs, onTimeout)
  if not sb then return end
  sb.watch[key] = list
  if sb.timers[key] then killTimer(sb.timers[key]); sb.timers[key] = nil end
  if secs then
    sb.timers[key] = tempTimer(secs, function()
      if not sb then return end
      sb.timers[key], sb.watch[key] = nil, nil
      if onTimeout then onTimeout() end
    end)
  end
end
local function sbOff(key)
  if not sb then return end
  sb.watch[key] = nil
  if sb.timers[key] then killTimer(sb.timers[key]); sb.timers[key] = nil end
end
local function sbAfter(key, secs, fn)
  if not sb then return end
  if sb.timers[key] then killTimer(sb.timers[key]) end
  sb.timers[key] = tempTimer(secs, function() if sb then sb.timers[key] = nil; fn() end end)
end

-- What the run picked up: "You get Perfect Energy Core (Legendary)." Each name as the game says it,
-- so the Legendary and Celestial versions are their own lines; "a"/"an" in front doesn't count.
-- Who dropped it: "Golden Cell drops Perfect Energy Core (Legendary)." right after "Golden Cell is
-- dead!" (only then: "Super 17 drops his weight onto his back foot" is a move, not loot).
function BT.sbLootItem(l)
  local item = l:match("^You get (.-)%.$")
  if not item or item == "" then return nil end
  return (item:gsub("^[Aa]n? ", "")), item
end
local function noArticle(s) return (s:gsub("^[Aa]n? ", "")) end
-- the item with the game's colours, as decho tags (Mudlet only: copy2decho reads the current line)
local function itemColors(raw)
  if type(copy2decho) ~= "function" or type(rawget(_G, "color_table")) ~= "table" then return nil end
  local okc, d = pcall(copy2decho, raw)
  if type(deselect) == "function" then pcall(deselect) end
  if okc and type(d) == "string" and d ~= "" then return (d:gsub("^(<[^<>]*>)[Aa]n? ", "%1"):gsub("^[Aa]n? ", "")) end
end
function BT.sbLootLine(run, l)
  local loot = run.loot
  if not loot then return end
  local who = l:match("^(.-) is dead!  R%.I%.P%.")
  if who then run.lastDead = noArticle(who); return end
  local boss, dropped = l:match("^(.-) drops (.-)%.$")
  if boss and run.lastDead and noArticle(boss) == run.lastDead then
    local item = noArticle(dropped)
    run.drops = run.drops or {}
    run.drops[item] = run.drops[item] or {}
    table.insert(run.drops[item], run.lastDead)
    return
  end
  local item, raw = BT.sbLootItem(l)
  if not item then return end
  local from = run.drops and run.drops[item] and table.remove(run.drops[item], 1) or "Other"
  if not loot[from] then loot[from] = {}; loot.order = loot.order or {}; table.insert(loot.order, from) end
  local e = loot[from][item]
  if not e then e = { n = 0 }; loot[from][item] = e end
  e.n = e.n + 1
  e.color = e.color or itemColors(raw)
end
local function decho_(s) if type(decho) == "function" then decho(s) else cecho((s:gsub("<[%d,:]*>", ""):gsub("<r>", ""))) end end
function BT.sbLootSummary(loot, runs)
  if not loot or not loot.order or #loot.order == 0 then return end
  local total = 0
  for _, from in ipairs(loot.order) do for _, e in pairs(loot[from]) do total = total + e.n end end
  info("cyan", "Loot from " .. ((runs or 0) > 1 and (runs .. " runs") or "this run") .. " (" .. total .. " item" .. (total == 1 and "" or "s") .. "):")
  for _, from in ipairs(loot.order) do
    decho_("<0,255,255>  " .. from .. ":<r>\n")
    local names = {}
    for name in pairs(loot[from]) do names[#names + 1] = name end
    table.sort(names, function(a, b) local la, lb = lower(a), lower(b); if la ~= lb then return la < lb end return a < b end)
    for _, n in ipairs(names) do
      local e = loot[from][n]
      decho_(("<255,255,255>    %3dx <r>%s<r>\n"):format(e.n, e.color or ("<190,190,190>" .. n)))
    end
  end
end
-- Gumshoe's repeat waits while a boss run is going: when it's about to open a case it raises
-- gumshoe.repeat.starting, and gum.hold keeps it waiting until gum.release (when the run ends)
BT.GUM_HOLD = 6 * 3600
function BT.onGumshoeStarting()
  local g = rawget(_G, "gum")
  if not (sb and type(g) == "table" and type(g.hold) == "function") then return end
  pcall(g.hold, "BossHelpers", BT.GUM_HOLD)
  BT.gumHeld = true
end
local function releaseGum()
  if not BT.gumHeld then return end
  BT.gumHeld = false
  local g = rawget(_G, "gum")
  if type(g) == "table" and type(g.release) == "function" then pcall(g.release, "BossHelpers") end
end
if type(registerNamedEventHandler) == "function" then
  registerNamedEventHandler("BossHelpers", "BH:GumshoeStarting", "gumshoe.repeat.starting", function() BT.onGumshoeStarting() end)
end
-- Uninstalled or updated mid-run (boss update, Package Manager): the run is lost with the old copy,
-- so say where it got to and list the loot so far first (Mudlet raises this before it removes us)
function BT.onUninstall(_, name)
  if name ~= "BossHelpers" or not sb then return end
  local where = sb.times and (" at " .. sb.done .. "/" .. sb.times) or (sb.done > 0 and (" after " .. sb.done .. " runs") or "")
  BT.sbStop("yellow", "BossHelpers is being updated or removed: the run stopped" .. where
    .. (sb.farm and ". Start it again with boss farm once it's back" or ""))
end
if type(registerNamedEventHandler) == "function" then
  registerNamedEventHandler("BossHelpers", "BH:Uninstall", "sysUninstallPackage", function(...) BT.onUninstall(...) end)
end
function BT.sbStop(color, msg)
  if not sb then return end
  sbClear()
  local run = sb
  sb = nil
  releaseGum()
  if BT.hunt and BT.hunt.sb == run then BT.hunt.onEnd = nil; BT.stopHunt() end
  if msg then info(color or "yellow", msg) end
  BT.sbLootSummary(run.loot, run.done)
end
local function fail(msg) BT.sbStop("red", msg .. " - stopped") end

-- The `request boss` list: { { n = 3, name = "Broly", cost = 1500, status = "Available" }, ... }, tokens
function BT.sbParseRow(l)
  -- (a 20-letter name touches the cost: " [ 1] Hercule the Champion 750      Available")
  local n, name, cost, status = l:match("^%s*%[%s*(%d+)%]%s+(.-)%s+([%d,]+)%s%s+(%S.-)%s*$")
  if not n then return nil end
  return { n = tonumber(n), name = name, cost = tonumber((cost:gsub(",", ""))), status = status }
end
-- `boss spawn 3`, `boss spawn golden cell`, `boss spawn gamma`: number, whole name, start, or part
function BT.sbPick(rows, want)
  local n = tonumber(want)
  if n then for _, r in ipairs(rows) do if r.n == n then return r end end return nil end
  local w = lower(want)
  for _, r in ipairs(rows) do if lower(r.name) == w then return r end end
  local found
  for _, r in ipairs(rows) do
    if lower(r.name):sub(1, #w) == w then if found then return nil, "more than one" end found = r end
  end
  if found then return found end
  for _, r in ipairs(rows) do
    if lower(r.name):find(w, 1, true) then if found then return nil, "more than one" end found = r end
  end
  return found
end

-- Everyone the run kills: the boss under all its names, then what comes after it
local function chainNames(spec, listName)
  local list, keys, seek = {}, {}, {}
  local function add(name, key, s)
    list[#list + 1] = name; keys[name] = key
    if s then seek[#seek + 1] = s end
  end
  local main = spec.key or lower(listName:match("(%S+)$"))
  add(listName, main)
  for _, n in ipairs(spec.names or {}) do add(n, main) end
  for _, a in ipairs(spec.after or {}) do add(a[1], a.key, a.seek and { name = a[1], key = a.seekKey or a.key }) end
  return list, keys, seek
end

-- A boss in the room, from `look`: "[RAID] Guldo stands at the back ...", "[BOSS] Tapion is playing ...",
-- "[RAID] [3] a Cell Max Junior is here, fighting YOU!". Known names first (longest), else the
-- capitalised words before the first lower-case one.
function BT.sbRoomBoss(l, known)
  local rest = l:match("^%[RAID%] (.*)$") or l:match("^%[BOSS%] (.*)$")
  if not rest then return nil end
  rest = rest:gsub("^%[%d+%]%s*", ""):gsub("^[Aa]n? ", "")
  local best
  for _, n in ipairs(known or {}) do
    if rest:sub(1, #n) == n and (not best or #n > #best) then best = n end
  end
  if best then return best, rest:find("fighting YOU", 1, true) ~= nil end
  local words = {}
  for w in rest:gmatch("%S+") do
    if w:match("^[%u%d%(]") then words[#words + 1] = w else break end
  end
  if #words == 0 then return nil end
  return (table.concat(words, " "):gsub(",$", "")), rest:find("fighting YOU", 1, true) ~= nil
end
local function keyFor(name)
  if sb and sb.keys[name] then return sb.keys[name] end
  return lower((name:gsub("[%(%)]", "")):match("([%w%-']+)$") or name)
end

local sbChain, sbScan, sbFight, sbHunt, sbNext

-- Something fought us in the last few seconds (prompt or round summary) though the look missed it
-- (2026-12-16: the look came back after its 2 s in a crowded fight, "done" with Super 17 still
-- hitting us and his drops left behind): fight it. True when it did.
BT.sbFoeFresh = 8
function BT.sbStillFighting()
  local foe = sb and sb.foe
  if not foe or getEpoch() - (sb.foeAt or 0) > BT.sbFoeFresh or (sb.misses[foe] or 0) >= 3 then return false end
  sb.quietSince = nil
  info("white", foe .. " is still fighting you: on it")
  sbFight(foe)
  return true
end

-- look, and fight what's in the room (whoever is fighting you first, then the chain's order)
sbScan = function()
  -- a boss died here: pick up what it dropped before anything moves us on (Tapion's garden,
  -- then off after Hirudegarn)
  if sb.lootHere then
    sb.lootHere = false
    for _, kw in ipairs(BT.sbLoot) do send("get " .. kw, false) end
  end
  local seen = {}
  sbOn("look", { { "^%[RAID%] ", function(l) seen[#seen + 1] = l end }, { "^%[BOSS%] ", function(l) seen[#seen + 1] = l end } })
  sbAfter("looked", 2, function()
    sbOff("look")
    local pick, rank
    for _, l in ipairs(seen) do
      local name, onMe = BT.sbRoomBoss(l, sb.names)
      if name and (sb.misses[name] or 0) < 3 then
        local r = onMe and 0 or (sb.order[name] or 100)
        if not pick or r < rank then pick, rank = name, r end
      end
    end
    if pick then return sbFight(pick) end
    if BT.sbStillFighting() then return end
    sbNext()
  end)
  send("look", false)
end

-- One fight: `<attack> <key>` until "<name> is dead!"
sbFight = function(name)
  sb.fighting = name
  local key = keyFor(name)
  -- the keyword didn't find it ("<key> who?"): three times and it's left alone
  local function gone()
    sb.misses[name] = (sb.misses[name] or 0) + 1
    sb.fighting = nil; sbOff("fight"); sbOff("fightcheck"); sbOff("fightlooked"); sbAfter("rescan", 1, sbScan)
  end
  -- every 45 s: still here? (Hell Fighter 17 merges into Super 17 and never "dies")
  local function check()
    local here = false
    sbOn("fightlook", {
      { "^%[RAID%] ", function(l) if BT.sbRoomBoss(l, sb.names) == name then here = true end end },
      { "^%[BOSS%] ", function(l) if BT.sbRoomBoss(l, sb.names) == name then here = true end end },
    })
    sbAfter("fightlooked", 2, function()
      sbOff("fightlook")
      if sb.fighting ~= name then return end
      if here then return sbAfter("fightcheck", 45, check) end
      info("white", name .. " isn't here any more: on to whoever is")
      sb.fighting = nil
      sbOff("fight"); sbOff("fightcheck")
      sbScan()
    end)
    send("look", false)
  end
  sbAfter("fightcheck", 45, check)
  sbOn("fight", {
    -- the Gamma Brothers share a keyword: whichever of the chain dies ends this fight
    { "^(.-) is dead!  R%.I%.P%.", function(_, who)
        who = who:gsub("^[Aa]n? ", "")
        if who ~= name and not sb.keys[who] then return end
        sb.fighting = nil
        sbOff("fight"); sbOff("fightcheck"); sbOff("fightlooked")
        sbAfter("rescan", 2, sbScan)
      end },
    { "They aren't here.", gone }, { "They don't seem to be here.", gone },
    { "^[%u][%w' %-]* who%?$", gone }, { "Cannot find the target of your technique!", gone },
  }, 900, function() fail("The fight with " .. name .. " didn't end in 15 minutes") end)
  send(BT.sbAttack .. " " .. key)
end

-- pursue: "You have successfully tracked down X!" / "You're already in the same room!!"
sbHunt = function(key, label, done, missing)
  local tries = 0
  sb.hunting = { name = label, key = key }
  local function try()
    tries = tries + 1
    if tries > 4 then return missing() end
    sbOn("pursue", {
      { "You have successfully tracked down", function() sbOff("pursue"); sb.hunting = nil; sbAfter("there", 1, done) end },
      { "You're already in the same room!!", function() sbOff("pursue"); sb.hunting = nil; sbAfter("there", 0.5, done) end },
      { "^You lose .*trail", function() sbAfter("pursue", 3, try) end },
      { "You sense no ki.", function() sbOff("pursue"); missing() end },
      { "^You can't seem to sense", function() sbOff("pursue"); missing() end },
      -- something is fighting us: deal with it, then pursue again
      { "You can not concentrate while fighting.", function() sbOff("pursue"); table.insert(sb.pending, 1, { name = label, key = key }); sbScan() end },
      { "You are attacked and lose the trail!", function() sbOff("pursue"); table.insert(sb.pending, 1, { name = label, key = key }); sbScan() end },
    }, 180, try)
    send("pursue " .. key)
  end
  info("cyan", "After " .. label)
  try()
end

-- The room is clear: anyone announced (or known to wait elsewhere) left to pursue? else wait a
-- little for the next one to show up, then the chain is done
sbNext = function()
  for i, p in ipairs(sb.pending) do
    if not sb.dead[p.name] then
      table.remove(sb.pending, i)
      return sbHunt(p.key, p.name, sbScan, function() sbNext() end)
    end
  end
  if sb.quietSince == nil then
    sb.quietSince = true
    return sbAfter("quiet", BT.sbQuiet, function() sbScan() end)
  end
  sb.quietSince = nil
  -- before calling it done, look for the ones that wait elsewhere unannounced (Draza)
  for _, s in ipairs(sb.seek) do
    if not sb.dead[s.name] and not sb.sought[s.name] then
      sb.sought[s.name] = true
      -- (Super) Shadow Lord Draza: `pursue 2.draza` while the first Draza still stands, else `draza`
      return sbHunt(s.key, s.name, sbScan, function()
        if s.key:find("^%d+%.") then return sbHunt(s.key:gsub("^%d+%.", ""), s.name, sbScan, function() sbNext() end) end
        sbNext()
      end)
    end
  end
  if BT.sbStillFighting() then return end
  sbChain()
end

-- The chain is over: loot, then again (farm) or stop
sbChain = function()
  sb.done = sb.done + 1
  info("green", sb.row.name .. " and its followers done: " .. sb.kills .. " kills (" .. sb.done
    .. (sb.times and ("/" .. sb.times) or "") .. ")")
  if not sb.farm or (sb.times and sb.done >= sb.times) then
    return BT.sbStop("green", "Done")
  end
  sbAfter("again", 2, function() BT.sbRequest() end)
end

-- A name said on a channel: chase it if it belongs to this boss
local function announced(name)
  if not sb or not sb.started or sb.dead[name] then return end
  if not sb.keys[name] then return end
  for _, p in ipairs(sb.pending) do if p.name == name then return end end
  if sb.fighting == name then return end
  sb.pending[#sb.pending + 1] = { name = name, key = sb.keys[name] }
  sb.quietSince = nil
end

-- Summoned bosses appear in space: be there first. `look`: space rooms (Galactic Federation
-- HeadQuarters too) say "Gravity: Vacuum"; anywhere else, `crecall;leave` until "You can 'land' here."
-- / "You fly up into the air." (the lines MoroQuest and Cumber wait for)
function BT.sbToSpace(done)
  local vacuum = false
  sbOn("space", { { "^Gravity:%s+Vacuum", function() vacuum = true end } })
  sbAfter("spacelook", 2, function()
    sbOff("space")
    if vacuum then return done() end
    info("white", "Off to space first: " .. BT.sbSpace)
    sbOn("space", {
      { "You can 'land' here.", function() sbOff("space"); sbAfter("inspace", 1, done) end },
      { "You fly up into the air.", function() sbOff("space"); sbAfter("inspace", 1, done) end },
      { "^Gravity:%s+Vacuum", function() sbOff("space"); sbAfter("inspace", 1, done) end },
    }, 30, function() fail("Couldn't get to space (" .. BT.sbSpace .. "; change it with boss space <commands>)") end)
    for piece in BT.sbSpace:gmatch("[^;]+") do
      local c = piece:match("^%s*(.-)%s*$")
      if c ~= "" then send(c) end
    end
  end)
  send("look", false)
end

-- `request boss`, pick the row, summon it
function BT.sbRequest()
  local rows, tokens = {}, nil
  sb.started, sb.dead, sb.misses, sb.pending, sb.sought, sb.kills, sb.quietSince = false, {}, {}, {}, {}, 0, nil
  sb.foe, sb.foeAt = nil, nil
  sbOn("list", {
    { "^%s*%[%s*%d+%]", function(l) local r = BT.sbParseRow(l); if r then rows[#rows + 1] = r end end },
    { "^You have (%d+) tokens available", function(_, t) tokens = tonumber(t) end },
    -- the list ends "Syntax: request boss <number>" / "Request failed. Your tokens are not consumed.":
    -- let that last line go by before asking for the boss
    { "Syntax: request boss", function() sbAfter("pick", 1, function()
        sbOff("list")
        local row, why = BT.sbPick(rows, sb.want)
        if not row then
          return fail(why and ("'" .. sb.want .. "' matches more than one boss: be more exact")
            or ("No space boss called '" .. sb.want .. "' (boss spawn list shows them)"))
        end
        sb.row = row
        if row.status:find("Required") then return fail(row.name .. ": " .. row.status) end
        if tokens and tokens < row.cost then return fail(("Not enough tokens for %s (%s, you have %s)"):format(row.name, row.cost, tokens)) end
        if row.status:find("Already Spawned") then
          sb.waits = (sb.waits or 0) + 1
          if sb.waits > BT.sbWaitTries then return fail(row.name .. " stayed spawned (someone else's?)") end
          info("yellow", row.name .. " is already spawned: looking again in " .. BT.sbWaitSpawned .. " s (boss stop to stop)")
          return sbAfter("again", BT.sbWaitSpawned, function() BT.sbRequest() end)
        end
        sb.waits = 0
        BT.sbToSpace(function() BT.sbSummon(row) end)
      end) end },
  }, 15, function() fail("No boss list from request boss") end)
  send("request boss", false)
end

function BT.sbSummon(row)
  local spec = BT.SPACE[row.name] or {}
  sb.names, sb.keys, sb.seek = chainNames(spec, row.name)
  sb.mainCount = 1 + #(spec.names or {})
  sb.order = {}
  for i, n in ipairs(sb.names) do sb.order[n] = i end
  sbOn("summon", {
    { "^You successfully summon (.-) in Space", function()
        sbOff("summon")
        sb.started = true
        info("green", "Summoned " .. row.name .. " (" .. row.cost .. " tokens): after it")
        sbAfter("go", 2, function()
          if spec.map then return BT.sbMap(row.name) end
          sbHunt(sb.keys[row.name], row.name, sbScan, function()
            -- the list name isn't what pursue knows: try its other names, then the map
            local tried = { [sb.keys[row.name]] = true }
            for _, n in ipairs(spec.names or {}) do
              local k = lower(n:match("(%S+)$"))
              if not tried[k] then return sbHunt(k, n, sbScan, function() BT.sbMap(row.name) end) end
            end
            BT.sbMap(row.name)
          end)
        end)
      end },
    { "is already spawned in the game", function()
        sbOff("summon")
        info("yellow", row.name .. " is already spawned: looking again in " .. BT.sbWaitSpawned .. " s")
        sbAfter("again", BT.sbWaitSpawned, function() BT.sbRequest() end)
      end },
    { "Request failed.", function() sbOff("summon"); fail("Request failed for " .. row.name) end },
  }, 15, function() fail("No answer to request boss " .. row.n) end)
  send("request boss " .. row.n)
end

-- Rivals jump you anywhere (the lines Gogeta and MoroQuest know):
--   "The sky splits open as Xyran the Saiba crashes down upon you, wreathed in a blazing aura!"
--   "Zhilo the Konatsu flies out of nowhere and attacks you!"
--   "The air falls deathly still. A crushing killing intent washes over you as X descends, eyes locked on you alone!"
-- Drop everything, hit it every 15 s until "<rival> is dead!" (sense it on "<attack> who?"), then
-- look around (the boss is usually still there) and pursue again whatever was being pursued.
function BT.sbRivalName(l)
  return l:match("^The sky splits open as (.-) crashes down upon you, wreathed in a blazing aura!")
    or l:match("^(.-) flies out of nowhere and attacks you!$")
    or l:match("^The air falls deathly still%. A crushing killing intent washes over you as (.-) descends")
end
function BT.sbRival(name)
  if not sb or sb.rival then return end
  local key = (name:match("^(%S+)") or name):lower()
  -- what was going on: a pursuit to redo (the boss in the room is found by the look afterwards)
  if sb.hunting and not sb.dead[sb.hunting.name] then
    local h = sb.hunting
    local queued = false
    for _, p in ipairs(sb.pending) do if p.name == h.name then queued = true end end
    if not queued then table.insert(sb.pending, 1, { name = h.name, key = h.key }) end
  end
  sb.hunting, sb.fighting = nil, nil
  local keep = {}
  for k in pairs(sb.watch) do keep[k] = true end
  for k in pairs(keep) do sbOff(k) end
  for k, id in pairs(sb.timers) do killTimer(id); sb.timers[k] = nil end
  if BT.hunt and BT.hunt.sb == sb then BT.hunt.onEnd = nil; BT.stopHunt() end
  sb.rival = name
  info("red", "Rival " .. name .. ": fighting it first")
  local function hit()
    if not sb or sb.rival ~= name then return end
    send(BT.sbAttack .. " " .. key)
    sbAfter("rivalhit", BT.sbRivalHit, hit)
  end
  local function over(msg)
    sb.rival = nil
    sbOff("rival"); sbOff("rivalhit")
    info(msg and "yellow" or "green", msg or ("Rival " .. name .. " is dead: back to the bosses"))
    sbAfter("rescan", 2, sbScan)
  end
  sbOn("rival", {
    { "^(.-) is dead!  R%.I%.P%.", function(_, who) if who == name then over() end end },
    { "^[%u][%w' %-]* who%?$", function() send("sense " .. key) end },
  }, BT.sbRivalWait, function() over("Rival " .. name .. " not dead in " .. BT.sbRivalWait / 60 .. " min: back to the bosses") end)
  hit()
end

-- Pursue can't sense it (Lavos the Dream Devourer): walk the map to the 👹 like `boss find`
function BT.sbMap(name)
  local run = sb
  info("white", name .. ": pursue can't sense it, looking for it on the map (boss find)")
  BT.find(function(found)
    if sb ~= run then return end
    if found then return sbScan() end
    fail("Couldn't find " .. name .. " on the map")
  end)
  BT.hunt.sb = run
end

-- every line (from BT.line)
function BT.sbLine(l)
  if not sb then return end
  -- channel names: "[Quest: Hirudegarn] RaaaarRrGGggGg!", "[RAID: Gamma-2] Gamma-2 ready for action!"
  local rival = BT.sbRivalName(l)
  if rival and sb.started then return BT.sbRival(rival) end
  local who = l:match("^%[Quest: (.-)%s*%]") or l:match("^%[RAID: (.-)%]")
  if who then announced(who) end
  local dead = sb.started and l:match("^(.-) is dead!  R%.I%.P%.")
  if dead then
    dead = dead:gsub("^[Aa]n? ", "")
    if sb.keys[dead] then
      sb.dead[dead] = true
      sb.lootHere = true
      if sb.keys[dead] == sb.keys[sb.row.name] and sb.order[dead] and sb.order[dead] <= sb.mainCount then sb.dead[sb.row.name] = true end
      sb.kills = sb.kills + 1
      info("green", dead .. " is dead (" .. sb.kills .. " this run)")
    end
  end
  BT.sbLootLine(sb, l)
  -- who is fighting us right now, from the prompt ("[Target: Super 17] [Rage: 48%]") and the round
  -- summary (" Super 17 -> You: 9 hits"): a look in a busy fight can come back too late to count
  if sb.started then
    local foe = l:match("^%[Target: (.-)%]") or l:match("^ (.-) %-> You: ")
    if foe then
      foe = foe:gsub("^[Aa]n? ", "")
      if not sb.dead[foe] then sb.foe, sb.foeAt = foe, getEpoch() end
    end
    if dead and sb.foe == dead then sb.foe = nil end
  end
  local lists = {}
  for _, list in pairs(sb.watch) do lists[#lists + 1] = list end
  for _, list in ipairs(lists) do
    for _, w in ipairs(list) do
      local p = w[1]
      if p:sub(1, 1) == "^" then
        local caps = { l:match(p) }
        if caps[1] then w[2](l, (table.unpack or unpack)(caps)) end
      elseif has(l, p) then
        w[2](l)
      end
      if not sb then return end
    end
  end
end

function BT.sbCommand(cmd, arg)
  if cmd == "attack" then
    if arg then BT.sbAttack = arg; BT.save() end
    return info("white", "Fights start with: " .. BT.sbAttack .. " <boss>")
  end
  if cmd == "space" then
    if arg then BT.sbSpace = arg; BT.save() end
    return info("white", "To space before each summon (when not there already): " .. BT.sbSpace)
  end
  if cmd == "loot" then
    if arg == "off" or arg == "none" then BT.sbLoot = {}; BT.save()
    elseif arg then
      local list = {}
      for piece in arg:gmatch("[^,]+") do local kw = piece:match("^%s*(.-)%s*$"); if kw ~= "" then list[#list + 1] = kw end end
      BT.sbLoot = list; BT.save()
    end
    return info("white", "After each kill: " .. (#BT.sbLoot > 0 and ("get " .. table.concat(BT.sbLoot, ", get ")) or "no looting"))
  end
  if cmd == "stop" then
    local was = sb ~= nil
    BT.sbStop("white", was and "Stopped" or nil)
    if BT.hunt then BT.stopHunt("white", "Stopped looking") end
    if not was and not BT.hunt then info("white", "Nothing running") end
    return
  end
  -- spawn / farm
  if not arg or arg == "list" then return send("request boss") end
  -- a number at the end is how many runs: `boss spawn golden cell 5`, `boss spawn 10 5` (boss #10,
  -- five times), `boss farm golden cell 5`; `boss spawn 10` alone is boss #10 once
  local times
  local name, n = arg:match("^(.-)%s+(%d+)$")
  if name and name ~= "" then arg, times = name, tonumber(n) end
  local farm = cmd == "farm" or (times and times > 1)
  BT.sbStop()
  sb = { timers = {}, watch = {}, want = arg, farm = farm, times = times, done = 0, loot = {} }
  info("cyan", (farm and "Farming " or "Spawning ") .. arg .. (times and (" " .. times .. " times") or "")
    .. " (boss stop to stop)")
  BT.sbRequest()
end
function BT.sbRunning() return sb end

BT.HELP = {
  { "boss",                 "Time left until the bosses respawn" },
  { "boss check",           "Ask `uptime` now (shown on screen)" },
  { "boss window on|off",   "A small window with a live countdown" },
  { "boss warn <min,...>",  "When to warn before the respawn, in minutes (5,1,0.5) or seconds (30s); default 5,1" },
  { "boss flash on|off",    "Flash Mudlet's taskbar icon at the respawn" },
  { "boss find",            "Walk to the nearest boss (👹) on the world map; none in sight: sweep the map with dash" },
  { "boss find stop",       "Stop walking" },
  { "boss vitamin on|off",  "In a fight, swallow a senzu (else a vitamin) when your powerlevel drops low" },
  { "boss vitamin at <%>",  "How low, in percent of your max powerlevel (default 40)" },
  { "boss vitamin use <kw,...>", "What to swallow when no senzu is ready, best first (default: vitamin); ones you're out of are skipped" },
  { "boss spawn <name|#> [runs]", "Summon a space boss (request boss), kill it and everything it brings; runs: that many times" },
  { "boss farm <name> [runs]", "The same again and again: that many runs, or until your tokens run out" },
  { "boss spawn list",      "The space boss list (request boss)" },
  { "boss attack <cmd>",    "How fights start: <cmd> <boss> (default kill)" },
  { "boss space <cmds>",    "How to get to space before a summon, ;-separated (default crecall;leave)" },
  { "boss loot <kw,...>|off", "What to pick up after every kill (default all: get all)" },
  { "boss stop",            "Stop spawning, farming or walking" },
  { "boss help",            "Show this list" },
  { "boss update",          "Update BossHelpers to the latest release" },
}

-- "5,1,0.5" or "10 2 30s" -> seconds, largest first, without duplicates or zero.
-- Plain numbers are minutes (decimals use a dot); a trailing s means seconds.
-- Returns nil plus the offending piece if something isn't a number.
function BT.parseWarnings(text)
  local list, seen = {}, {}
  for piece in text:gmatch("[^,%s]+") do
    local num, unit = piece:lower():match("^(%d*%.?%d+)([ms]?)$")
    if not num then return nil, piece end
    local secs = math.floor(tonumber(num) * (unit == "s" and 1 or 60) + 0.5)
    if secs > 0 and not seen[secs] then
      seen[secs] = true
      list[#list + 1] = secs
    end
  end
  table.sort(list, function(a, b) return a > b end)
  return list
end

function BT.command(cmd, arg)
  if cmd == nil then
    local left = BT.remaining()
    if left then
      info("white", "Bosses respawn in " .. (BT.estimated and ("~" .. BT.fmt(left) .. " (estimated, uptime not checked yet)")
        or (BT.fmt(left) .. (BT.viaMSDP and " (from MSDP)" or ""))))
    else
      info("white", "Respawn time unknown - type uptime (or boss check)")
    end
  elseif cmd == "help" then
    cecho("\n<cyan>Boss respawn timer (boss) commands:\n")
    for _, row in ipairs(BT.HELP) do cecho(string.format("  <yellow>%-27s<white>%s\n", row[1], row[2])) end
  elseif cmd == "spawn" or cmd == "farm" or cmd == "attack" or cmd == "loot" or cmd == "space" or cmd == "stop" then
    BT.sbCommand(cmd, arg)
  elseif cmd == "find" then
    if arg == "stop" then
      return BT.stopHunt("white", "Stopped looking")
    end
    BT.find()
  elseif cmd == "vitamin" or cmd == "vit" then
    BT.vitCommand(arg)
  elseif cmd == "check" then
    BT.check(false)
  elseif cmd == "window" and (arg == "on" or arg == "off") then
    BT.showWindow(arg == "on")
    BT.save()
  elseif cmd == "flash" and (arg == "on" or arg == "off") then
    BT.flash = arg == "on"
    BT.save()
    info("white", "Flash " .. arg)
  elseif cmd == "warn" and arg then
    local list, bad = BT.parseWarnings(arg)
    if bad then return info("yellow", "Didn't understand '" .. bad .. "'. Use minutes like 5,1,0.5 or seconds like 30s") end
    BT.warnings = list
    BT.save()
    local shown = {}
    for _, w in ipairs(list) do shown[#shown + 1] = BT.fmt(w) end
    info("white", #list > 0 and ("Warning at " .. table.concat(shown, ", ") .. " before the respawn")
                             or "No warnings (the respawn itself is still announced)")
    local left = BT.remaining()
    if left then BT.onRespawnLine(math.floor(left) .. " sec") end   -- re-arm with the new warnings
  else
    info("yellow", "Unknown command. Type boss help")
  end
end

BT.load()
