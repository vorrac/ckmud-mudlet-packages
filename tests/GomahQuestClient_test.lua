-- GomahQuest on the CKMud clients: the whole GomahQuest test again, but every Mudlet call goes
-- through the iOS client's real Mudlet shim (mudlet-shim.lua, the same Lua the Android and Windows
-- clients run): its send, cecho, tempTimer/killTimer, trigger engine, table.save/table.load (yajl)
-- and io (io.exists only, no io.open). Under it a fake host stands in for the app: a clock, a store,
-- the output. No MSDP package and no name from the server: the name comes from the profile.
-- Run from the repo root: lua tests/GomahQuestClient_test.lua [path to mudlet-shim.lua]
-- Skipped when the client repo isn't next to this one.
local SHIM = arg and arg[1] or ((os.getenv("HOME") or "") ..
  "/Workspaces/Personal/CKMud-2D-iPhone-handoff/ios/CKMudCore/Sources/CKMudCore/Plugins/Resources/mudlet-shim.lua")
local function read(path) local h = io.open(path); if not h then return nil end local s = h:read("a"); h:close(); return s end
local shimSrc = read(SHIM)
if not shimSrc then print("GomahQuest on the client: SKIPPED (no shim at " .. SHIM .. ")"); return end
-- read everything before the shim replaces io
local testSrc = assert(read("tests/GomahQuest_test.lua"))
local pkgSrc = assert(read("packages/GomahQuest/src/GomahQuest.lua"))
local manifest = assert(read("packages/GomahQuest/package.json"))
local triggerScript = assert(manifest:match('"name": "gom Every line".-"script": "(.-)"\n'), "no trigger script")
triggerScript = triggerScript:gsub('\\"', '"')

-- The clients run Lua 5.4, which lets a loop assign to its own variable; 5.5 doesn't. Same code, a
-- local copy instead, so the shim loads here too.
if _VERSION ~= "Lua 5.4" then
  shimSrc = shimSrc:gsub('for l in s:gmatch%("%[%^\\n%]%+"%) do\n(%s+)l = l:gsub',
    'for l0 in s:gmatch("[^\\n]+") do\n%1local l = l0:gsub')
end

-- ---------------------------------------------------------------- the host (what Swift/Kotlin give the shim)
local H = { now = 0, timers = {}, nextId = 1000, store = {} }
SHIMHOST = H
mud = setmetatable({}, { __index = function(_, k)
  if type(k) == "string" and k:sub(1, 1) == "_" then return function() end end
end })
function mud._note(s) LOG = (LOG or "") .. tostring(s) .. "\n" end
function mud._stripMudletColorTags(s) return (s:gsub("<[%w_,:#]+>", "")) end
function mud._send(c) if HOSTSEND then HOSTSEND(c) end return true end
function mud._scheduleTimer(secs, repeating)
  H.nextId = H.nextId + 1
  H.timers[H.nextId] = { at = H.now + secs, every = repeating and secs or nil }
  return H.nextId
end
function mud._cancelTimer(id) H.timers[id] = nil; return true end
function mud._saveTable(path, data) H.store[path] = data; return true end
function mud._loadTable(path) return H.store[path] end
function mud._msdp() return nil end
function mud._gmcpLookup() return nil end
function mud._gmcpIsPrefix() return false end
-- every timer due by `t`, in order, run through the shim (mud._runTimer)
function H.advance(t)
  H.now = t
  while true do
    local best
    for id, x in pairs(H.timers) do
      if x.at <= t and (not best or x.at < H.timers[best].at or (x.at == H.timers[best].at and id < best)) then best = id end
    end
    if not best then return end
    local x = H.timers[best]
    if x.every then x.at = x.at + x.every else H.timers[best] = nil end
    mud._runTimer(best, x.every == nil)
  end
end
_G._mudletProfileName = "CKMUD Tester"
local realPrint = print
assert(load(shimSrc, "=Lua54MudletShim"))()
print = realPrint   -- the shim sends print to the client's window; the test reports here
assert(io.open == nil and type(io.exists) == "function", "the shim's io has io.exists only")

-- ---------------------------------------------------------------- the GomahQuest test on top
local function swap(a, b)
  local i, j = testSrc:find(a, 1, true)
  assert(i, "not in GomahQuest_test.lua: " .. a)
  testSrc = testSrc:sub(1, i - 1) .. b .. testSrc:sub(j + 1)
end
-- the game model keeps answering what's sent; the shim's send reaches it through the host
swap('function send(c)', 'function HOSTSEND(c)')
swap('function cecho(s) LOG = (LOG or "") .. s end\n', '')
swap('function tempTimer(d, f) id = id + 1; timers[id] = { at = now + d, f = f }; return id end\n', '')
swap('function killTimer(i) if i then timers[i] = nil end end\n', '')
swap('function registerAnonymousEventHandler(ev, fn) handlers[ev] = fn; return 1 end\n', '')
swap('MSDP = { Player = { name = "Tester" } }\n', '')
-- lines arrive through the shim's trigger engine and the package's own trigger script
swap('local function pump() while #inbox > 0 do gomah.line(table.remove(inbox, 1)) end end',
     'local function pump() while #inbox > 0 do mud._runTriggers(table.remove(inbox, 1)) end end')
-- time: the host's clock runs the shim's timers
swap([[    local due = {}
    for i, t in pairs(timers) do if t.at <= now then due[#due + 1] = i end end
    table.sort(due)
    for _, i in ipairs(due) do local t = timers[i]; if t then timers[i] = nil; t.f(); pump() end end]],
     [[    SHIMHOST.advance(now); pump()]])
swap('dofile("packages/GomahQuest/src/GomahQuest.lua")', [[
assert(load(GOMAH_SRC, "=GomahQuest"))()
local trig = assert(load(GOMAH_TRIGGER, "=gom Every line"))
mud.trigger("^.*$", function() trig() end)]])
-- the colour checks there fake Mudlet and a client by hand; here the client is real (checked below)
do
  local i = testSrc:find("-- ---------------------------------------------------------------- colours on the CKMud clients", 1, true)
  local j = testSrc:find('print("All GomahQuest tests passed")', 1, true)
  assert(i and j, "colour block not found")
  testSrc = testSrc:sub(1, i - 1) .. testSrc:sub(j)
end
GOMAH_SRC, GOMAH_TRIGGER = pkgSrc, triggerScript
testSrc = testSrc:gsub('print%("All GomahQuest tests passed"%)',
  'print("GomahQuest on the CKMud client shim (no io.open, no MSDP package, name from the profile): ALL PASSED")')
assert(load(testSrc, "=GomahQuest_test (client shim)"))()
assert(not (LOG or ""):find("TIMER-ERR", 1, true), "timer errors in the shim's log")
-- what the client shows for `gom help`: ANSI colours, placeholders kept, no Mudlet tags left
LOG = ""
gomah.command("help")
local E = "\27["
assert(LOG:find(E .. "38;2;0;255;255m[gom] Glorio's quest", 1, true), "help title in ANSI cyan: " .. LOG:sub(1, 120))
assert(LOG:find("gom attack <cmd>", 1, true) and LOG:find(E .. "38;2;190;190;190m", 1, true), "placeholders kept, grey in ANSI")
assert(not LOG:find("<grey>", 1, true) and not LOG:find("<white>", 1, true) and not LOG:find("<cyan>", 1, true), "no Mudlet colour tags reach the client")
print("gom help on the client: ANSI colours, <cmd> kept, no Mudlet tags")
