-- tools/shared/CKMudWalk.lua: a made-up grid that answers each move in order, like the game
local now, id, timers, inbox, sent = 0, 0, {}, {}, {}
function tempTimer(d, f) id = id + 1; timers[id] = { at = now + d, f = f }; return id end
function killTimer(i) timers[i] = nil end
dofile("tools/shared/CKMudWalk.lua")
local function ok(c, what) assert(c, what); print("OK  " .. what) end
local W, w
local D = { n = { 0, 1 }, s = { 0, -1 }, e = { 1, 0 }, w = { -1, 0 } }
local function say(l) inbox[#inbox + 1] = l end
local function room() say("Room " .. W.x .. "," .. W.y); say("Status:  Normal"); say("Obvious exits:") end
-- W.queue: what the game still has to work through, one command every 0.25 seconds
local function game()
  local c = table.remove(W.queue, 1)
  if not c then return end
  W.n = W.n + 1
  if W.at and W.at[W.n] then W.at[W.n]() end
  if W.mute then return end
  if W.fight then return say("No way!  You're fighting for your life!") end
  local d = D[c]
  local k = d and ((W.x + d[1]) .. "," .. (W.y + d[2]))
  if not d then return room() end
  if W.shut and W.shut == k then return say("Alas, you cannot go that way...") end
  W.x, W.y = W.x + d[1], W.y + d[2]
  room()
end
local function run(secs)
  for _ = 1, secs * 4 do
    now = now + 0.25
    game()
    while #inbox > 0 do w.line(table.remove(inbox, 1)) end
    local due = {}
    for i, t in pairs(timers) do if t.at <= now then due[#due + 1] = i end end
    table.sort(due)
    for _, i in ipairs(due) do local t = timers[i]; if t then timers[i] = nil; t.f() end end
  end
end
local result, whys
local function start(moves, o)
  o = o or {}
  timers, sent, result, whys = {}, {}, nil, {}
  W = { x = 0, y = 0, n = 0, queue = {}, at = o.at, shut = o.shut }
  local m = {}
  for c in moves:gmatch("%a") do m[#m + 1] = c end
  w = CKMudWalk({ moves = m, rooms = o.rooms, window = o.window, refusals = o.refusals, onRoom = o.onRoom,
    send = function(c) sent[#sent + 1] = c; W.queue[#W.queue + 1] = c end,
    done = function(r) result = r or "done" end,
    again = function(why, info)
      whys[#whys + 1] = why
      if o.again then return o.again(why, info) end
      return 1
    end })
end

start("nneeen")
ok(#sent == 6, "six moves, all sent before the first answer"); run(5)
ok(result == "Room 3,3" and #whys == 0 and #sent == 6, "and it ends where it should")
start(("n"):rep(50))
ok(#sent == 20, "a long way: twenty at a time"); run(1.5)
ok(#sent == 26, "the next goes out with each answer"); run(30)
ok(result == "Room 0,50" and #sent == 50, "fifty rooms")

-- a fight that ends while moves are still waiting: some are refused, the later ones go through
start("nneennee", { at = { [3] = function() W.fight = true end, [5] = function() W.fight = false end } })
run(40)
ok(result == "Room 4,4", "a fight in the middle: the strays are walked back, and it still arrives (" .. table.concat(sent, "") .. ")")
ok(whys[1] == "fight" and #whys == 1, "one fight, one wait")
start("nnee", { at = { [2] = function() W.fight = true end } })
run(6)
local n = #sent
ok(n <= 10 and not result, "a fight that goes on: one move at a time, not the whole way again (" .. n .. ")")
W.fight = false; run(10)
ok(result == "Room 2,2", "and on once it's over")
-- a shut way that opens later
start("nneen", { shut = "1,2" })
run(4); ok(whys[1] == "shut" and not result, "a shut way"); W.shut = nil; run(20)
ok(result == "Room 2,3", "opens: back from wherever the other moves went, then on")
start("nneen", { shut = "1,2", again = function(why, info)
  if #whys == 3 then result = why .. info.good; return end
  return 1
end })
run(60); n = #sent; run(20)
ok(result == "shut2" and #sent == n and not w.walking(), "the package gives up: nothing more is sent")
-- no answer at all
start("nne", { at = { [2] = function() W.mute = true end, [4] = function() W.mute = false end } })
run(60)
ok(whys[1] == "silent" and result == "Room 1,2", "silence: tried again after a while")
-- the names of the rooms
start("nne", { rooms = { "Room 0,1", "Room 0,2", "Room 1,2" } })
say("Room 0,1"); say("Status:  Normal"); run(10)
ok(result == "Room 1,2", "with names, all as they should be")
start("nne", { rooms = { "Room 0,1", "Room 0,2", "Room 1,2" } })
run(0.25); say("Room 0,1"); say("Status:  Normal"); run(10)
ok(result == "Room 1,2" and #whys == 0, "the same room shown again isn't taken for the next one")
start("nne", { rooms = { "Room 0,1", "Elsewhere", "Room 1,2" }, again = function() end })
run(10)
ok(whys[1] == "lost" and not result and not w.walking(), "another room than expected: lost, and it's up to the package")
-- a command that can't be walked back
start("nnpn", { shut = "0,2", again = function(why) if why == "lost" then result = "lost"; return end return 1 end })
run(10); ok(result == "lost", "a stray that can't be undone: lost")
-- your own refusals, the rooms as they come, stop
local seen = {}
start("nn", { refusals = { { "You are not on the list.", "list" } }, at = { [2] = function() W.mute = true; say("You are not on the list.") end },
  onRoom = function(r, m, good) seen[#seen + 1] = r .. m .. tostring(good) end, again = function() end })
run(5)
ok(whys[1] == "list" and seen[1] == "Room 0,1n1" and #seen == 1, "your own refusals, and every room as it comes")
start(("n"):rep(30)); run(1); w.stop(); n = #sent; run(30)
ok(#sent == n and not result, "stop")
start(""); run(1); ok(result == "done" and not w.walking() and #sent == 0, "nowhere to go: done at once")
print("All CKMudWalk tests passed")
