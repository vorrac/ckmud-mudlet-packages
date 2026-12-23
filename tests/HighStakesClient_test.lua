-- High Stakes on the CKMud clients: a client stops every plugin when one call (a game line, a timer)
-- runs more than 200,000 Lua instructions, and the web client has no coroutines. The odds take
-- millions, so there they're worked out in timer steps (iPhone, 2026-12-23: "instruction budget exceeded").
-- Run from the repo root: lua tests/HighStakesClient_test.lua
local LIMIT = 200000
local SAFE = 120000          -- the clients' trigger engine and other packages share the call
math.randomseed(11)
local coro = coroutine
coroutine = nil              -- not in the web client
color_table = nil            -- a client: Mudlet has this
local sent, now, timers, nextId, worst = {}, 0, {}, 0, 0
LOG = ""
function send(c) sent[#sent + 1] = c end
function cecho(s) LOG = LOG .. s end
function tempTimer(s, f)
  assert(s > 0, "the clients ignore a timer of 0")
  nextId = nextId + 1; timers[nextId] = { at = now + s, f = f }; return nextId
end
function killTimer(i) local had = timers[i] ~= nil; timers[i] = nil; return had end
local function ok(cond, what) assert(cond, what); print("OK  " .. what) end

-- one call from the client, with its limit
local function call(f, ...)
  local n, args = 0, { ... }
  debug.sethook(function()
    n = n + 100
    if n >= LIMIT then error("instruction budget exceeded", 0) end
  end, "", 100)
  local good, err = pcall(function() return f((table.unpack or unpack)(args)) end)
  debug.sethook()
  worst = math.max(worst, n)
  assert(good, err)
end
local function advance(secs)
  local stop = now + secs
  while true do
    local best
    for i, t in pairs(timers) do if t.at <= stop and (not best or t.at < timers[best].at) then best = i end end
    if not best then break end
    local t = timers[best]; timers[best] = nil; now = t.at
    call(t.f)
  end
  now = stop
end
local function pending() return next(timers) ~= nil end

call(dofile, "packages/Casino/src/Core.lua")
call(dofile, "packages/Casino/src/HighStakes.lua")
hs.me = "Tester"

local function deal(hole, board, opponents)
  call(hs.newHand)
  hs.seats = { "Tester" }
  for i = 1, opponents do hs.seats[i + 1] = "Player" .. i end
  hs.bb, hs.early = 100e6, false
  call(hs.onHole, hole)
  if board then call(hs.onStreet, "flop", board) end
end
local CHECK = "ccheck, or cbet 50,000,000."
local function turn(text, tourney)
  call(hs.onYourTurn, text)
  call(hs.onTourneyTurn, tourney or "Check or bet. Pot 300M. Stack 9.5B. Level 1 (50M/100M). 30 seconds.")
end

-- The screenshots: checked to you after the flop, 300M pot
deal("[KS] [AC]", "[AD] [10H] [9H]", 3)
turn(CHECK)
ok(not hs.hand.turn.advice and pending(), "your turn: nothing heavy in the game line itself")
call(hs.command, "go"); ok(#sent == 0 and LOG:find("Still working out", 1, true), "hs go before the answer: says it's still working")
call(hs.onTourneyTurn, "Check or bet. Pot 300M. Stack 9.5B. Level 1 (50M/100M). 26 seconds.")
local count = 0; for _ in pairs(timers) do count = count + 1 end
ok(count == 1, "the repeated TOURNEY line doesn't start it again")
advance(8)
local a = hs.hand.turn.advice
ok(a and a.command:find("^cbet") and a.equity > 0.5, "the advice comes by itself: " .. (a and a.command .. " " .. a.why or "none"))
ok(not pending(), "and no timer is left running")
call(hs.command, "go"); ok(sent[1] == a.command, "hs go plays it")

-- The heaviest tables: many opponents who bet, called and raised, every street
local function heavy(board, n)
  deal("[9S] [8S]", "[AD] [10H] [9H]", n)
  for _, c in ipairs(board) do call(hs.onStreet, "turn", c) end
  for i = 1, n do
    local name = "Player" .. i
    call(hs.onPlay, name, "bets", " 50,000,000.")
    if i % 3 == 0 then call(hs.onPlay, name, "raises", " to 100,000,000.") end
    if i % 4 == 0 then hs.hand.aggr[name] = 3 end
  end
  local from = now
  turn("75,000,000 to call. ccall, craise to 150,000,000, or cfold.", "75M to call. Pot 1B. Stack 9.6B. Level 2 (75M/150M). 30 seconds.")
  while pending() do advance(0.05) end
  ok(hs.hand.turn.advice, string.format("%d opponents, %d board cards: advice after %.1f s of timers", n, 3 + #board, now - from))
  assert(now - from < 5, "in time for the ten seconds warning")
end
for _, n in ipairs({ 1, 3, 8 }) do heavy({}, n); heavy({ "[2C]" }, n); heavy({ "[2C]", "[JH]" }, n) end

-- Before the flop: an all in (first use of the starting hand ranges)
deal("[AS] [QD]", nil, 5)
call(hs.onPlay, "Player1", "raises", " to 9,000,000,000 and is all in!")
turn("9,000,000,000 to call. ccall or cfold.", "9B to call. Pot 9.3B. Stack 9.5B. Level 1 (50M/100M). 30 seconds.")
advance(8); ok(hs.hand.turn.advice and hs.hand.turn.advice.equity, "an all in before the flop: advice with the odds")

-- The turn ends while it's still working: nothing shown, nothing played
deal("[KS] [AC]", "[AD] [10H] [9H]", 3); turn(CHECK); advance(0.1)
LOG, sent = "", {}
call(hs.onPlay, "Tester", "checks", ".")
advance(8); ok(LOG == "" and #sent == 0 and not pending(), "you moved first: the rest of the sums is dropped")

-- A new turn while the old one is still being worked out
deal("[KS] [AC]", "[AD] [10H] [9H]", 3); turn(CHECK); advance(0.1)
turn("75,000,000 to call. ccall, craise to 150,000,000, or cfold."); advance(8)
ok(hs.hand.turn.advice and hs.hand.turn.advice.command ~= "ccheck" and not pending(), "a new turn replaces the old sums")

-- Ten seconds warning with the answer still to come: it plays once, when it's ready
hs.enabled = false
deal("[KS] [AC]", "[AD] [10H] [9H]", 3); turn(CHECK)
ok(not pending(), "hs off: no sums on your turn")
sent = {}; call(hs.onTenSeconds, "Tester"); ok(#sent == 0 and pending(), "ten seconds: works it out")
advance(8); ok(#sent == 1 and sent[1]:find("^cbet"), "and plays it as soon as it knows (" .. tostring(sent[1]) .. ")")
hs.enabled = true

-- Updated in the middle of a turn: the old copy's timer is gone and the new one can still advise
deal("[KS] [AC]", "[AD] [10H] [9H]", 3); turn(CHECK)
call(dofile, "packages/Casino/src/HighStakes.lua")
ok(not pending(), "a reinstall stops the old sums")
call(hs.onTourneyTurn, "Check or bet. Pot 300M. Stack 9.5B. Level 1 (50M/100M). 22 seconds.")
advance(8); ok(hs.hand.turn.advice, "and the next TOURNEY line starts them again")

ok(worst < SAFE, string.format("heaviest single call: %d instructions (the client stops at %d)", worst, LIMIT))
coroutine = coro
print("\nhs on the CKMud clients: ALL PASSED")
