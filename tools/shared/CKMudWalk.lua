-- CKMudWalk: walks a known way without waiting for each room. The moves go out together (up to `window`
-- at a time) and the game works through them in order, giving exactly one answer to each: the next room,
-- or a refusal (a shut way, a fight). Checked on 1 January 2027: 400 moves sent in batches, up to 102
-- waiting at once, not one lost or out of turn.
-- So every answer belongs to the oldest move still waiting, and after a refusal it's known which of the
-- later moves went through all the same: those are walked back, and the way goes on from the refused move.
--
--   local w = CKMudWalk({ moves = { "n", "n", "e" }, done = function(room) ... end,
--                         again = function(why, info) return 3 end,
--                         tempTimer = tempTimer, killTimer = killTimer })
--   w.line(l)   every line from the game goes here
--   w.stop()    give up: nothing is called any more
--
-- again(why, info): the walk was broken and every answer is in. why = "fight", "shut", "silent" (no answer
-- for `secs`), "lost" (a room that isn't the one in `rooms`), or the word of one of your own `refusals`.
-- Return the seconds to wait before going on (one move first, to see if the way is free), or nothing when
-- you stop or plan a new way yourself. info.good = moves of the way done, info.strays = moves made after the refusal.
-- Optional: rooms = the name of the room after each move (false: any), onRoom(name, move, ok) for every
-- room (ok: which move of the way it was, false when it isn't on the way), refusals = { { "text", "why" }, ... }, window (20), secs (15),
-- from = the name of the room you start in, settle (0.2: the wait before done;
-- 0: on the last room's "Status:" line, for who listens to what comes after it), send = your own send, probe = true to try one move first.
-- Packages that need it list this file before their own script in package.json.
function CKMudWalk(o)
  local BACK = { n = "s", s = "n", e = "w", w = "e", u = "d", d = "u", north = "south", south = "north",
    east = "west", west = "east", up = "down", down = "up" }
  local REFUSALS = {
    { "Alas, you cannot go that way...", "shut" }, { "The door seems to be closed.", "shut" },
    { "The gate seems to be closed.", "shut" }, { "No way!  You're fighting for your life!", "fight" },
    { "Maybe you should get on your feet first?", "fight" },
  }
  local send = o.send or send
  local setT, killT = o.tempTimer or tempTimer, o.killTimer or killTimer
  local window, secs = o.window or 20, o.secs or 15
  local moves, rooms, single = o.moves, o.rooms or {}, o.probe and 1 or 0    -- single: the first moves to go one at a time
  local w = { room = o.from }
  local open, timer, prev = true, nil, nil
  local good, waiting, strays, why = 0, {}, {}, nil      -- waiting: moves sent and not answered yet, oldest first
  local nth, reached = {}, 0      -- nth[i]: which move of the way you gave moves[i] is (false: walking back)
  for i = 1, #moves do nth[i] = i end

  local function arm(s, fn)
    if timer then killT(timer) end
    timer = setT(s, function() timer = nil; if open then fn() end end)
  end
  function w.stop()
    open = false
    if timer then killT(timer); timer = nil end
  end
  function w.walking() return open end

  local fill
  local function broken()
    local reason = why
    local info = { good = reached, strays = strays }
    local s = o.again and o.again(reason, info)
    if not open then return end
    if not s then return w.stop() end
    -- what is left: back over the strays, then on from the refused move
    local m, r, t = {}, {}, {}
    for i = #strays, 1, -1 do
      local b = BACK[strays[i]]
      if not b then why = "lost"; strays = {}; return broken() end      -- no way back over that one
      m[#m + 1], r[#r + 1], t[#t + 1] = b, false, false
    end
    for i = good + 1, #moves do m[#m + 1], r[#r + 1], t[#t + 1] = moves[i], rooms[i] or false, nth[i] end
    single = #strays + 1                     -- one at a time until the refused move itself is through
    moves, rooms, nth, good, waiting, strays, why = m, r, t, 0, {}, {}, nil
    arm(s, fill)
  end
  local function settle()
    if #waiting > 0 then return end
    if why then return arm(0.2, broken) end
    if good < #moves then return end
    local function finish() w.stop(); o.done(w.room) end
    if o.settle == 0 and #moves > 0 then return finish() end
    arm(o.settle or 0.2, finish)
  end
  local function quiet() why, waiting = why or "silent", {}; broken() end
  fill = function()
    local most = good < single and 1 or window
    while open and not why and #waiting < most and good + #waiting < #moves do
      local m = moves[good + #waiting + 1]
      waiting[#waiting + 1] = m
      send(m)
    end
    if #waiting > 0 then arm(secs, quiet) else settle() end
  end

  local function arrived(name)
    local was = w.room
    w.room = name
    if #waiting == 0 then return end
    local want = rooms[good + 1]
    -- the room we are in shown again (a look): not an answer to a move
    if not why and want and name ~= want and name == was then return end
    local m = table.remove(waiting, 1)
    if not why and want and name ~= want then why = "lost" end
    if why then strays[#strays + 1] = m else good = good + 1; reached = nth[good] or reached end
    if o.onRoom then o.onRoom(name, m, not why and nth[good] or false); if not open then return end end
    fill()
  end
  local function refused(reason)
    if #waiting == 0 then return end
    table.remove(waiting, 1)
    why = why or reason
    fill()
  end

  function w.line(l)
    if not open then return end
    -- the room's name is the line above "Status:"
    if l:find("^Status:%s") and prev then
      local name = prev:gsub("^%s+", ""):gsub("%s+$", "")
      prev = l
      return arrived(name)
    end
    prev = l
    for _, list in ipairs({ o.refusals or {}, REFUSALS }) do
      for _, p in ipairs(list) do if l:find(p[1], 1, true) then return refused(p[2]) end end
    end
  end

  fill()
  return w
end
