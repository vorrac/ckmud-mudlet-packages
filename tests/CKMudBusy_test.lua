-- tools/shared/CKMudBusy.lua: Gumshoe's repeat waits while a quest package is running.
-- Run from the repo root: lua tests/CKMudBusy_test.lua
local function ok(cond, what) assert(cond, what); print("OK  " .. what) end
local now, id, timers, handlers = 0, 0, {}, {}
function tempTimer(d, f) id = id + 1; timers[id] = { at = now + d, f = f }; return id end
function killTimer(i) if i then timers[i] = nil end end
function registerNamedEventHandler(_, name, ev, fn) handlers[ev] = handlers[ev] or {}; handlers[ev][name] = fn end
local function raise(ev) for _, fn in pairs(handlers[ev] or {}) do fn() end end
local function run(secs)
  for _ = 1, secs do
    now = now + 1
    local due = {}
    for i, t in pairs(timers) do if t.at <= now then due[#due + 1] = i end end
    table.sort(due)
    for _, i in ipairs(due) do local t = timers[i]; if t then timers[i] = nil; t.f() end end
  end
end
-- Gumshoe's side: holds by name, released by name
local holds, released = {}, {}
gum = { hold = function(n, s) holds[n] = s end, release = function(n) holds[n] = nil; released[#released + 1] = n end }
function cecho() end
function send() end

dofile("tools/shared/CKMudBusy.lua")
local B = CKMudBusy
ok(B and handlers["gumshoe.repeat.starting"], "installs and listens for gumshoe.repeat.starting")

local questOn, farmOn = false, false
B.register("Quest", function() return questOn end)
B.register("Farm", function() return farmOn end)
raise("gumshoe.repeat.starting")
ok(next(holds) == nil, "nothing running: no hold")

questOn = true
raise("gumshoe.repeat.starting")
ok(holds.Quest == B.HOLD and holds.Farm == nil, "a quest running: Gumshoe held for it (6 hours at most)")
run(20)
ok(holds.Quest, "still running after 20 s: still held")
questOn = false
run(20)
ok(holds.Quest == nil and released[#released] == "Quest", "the quest ends: released within 15 s")
ok(next(timers) == nil, "nothing left ticking")

questOn, farmOn = true, true
raise("gumshoe.repeat.starting")
questOn = false; run(16)
ok(holds.Quest == nil and holds.Farm, "two running: each released when it ends")
farmOn = false; run(16)
ok(next(holds) == nil, "  and the second one too")

B.register("Broken", function() error("oops") end)
raise("gumshoe.repeat.starting")
ok(holds.Broken == nil, "a check that errors counts as not busy")

-- loaded twice (every package carries it): installed once, registrations kept
dofile("tools/shared/CKMudBusy.lua")
ok(CKMudBusy == B, "loaded twice: the first copy stays")
CKMudBusy.version = 0
dofile("tools/shared/CKMudBusy.lua")
ok(CKMudBusy ~= B and CKMudBusy.checks.Quest, "a newer copy takes over and keeps the registered packages")

-- a real package: Cumber registers itself and is held while its run is going
dofile("packages/Cumber/src/Cumber.lua")
ok(CKMudBusy.checks.Cumber, "Cumber registers")
cumber.start()
raise("gumshoe.repeat.starting")
ok(holds.Cumber, "cumber start: Gumshoe waits for it")
cumber.stop(true); run(16)
ok(holds.Cumber == nil, "cumber stop: Gumshoe goes")

-- no Gumshoe installed: nothing breaks
gum = nil
cumber.start()
raise("gumshoe.repeat.starting")
cumber.stop(true)
print("CKMudBusy: ALL PASSED")
