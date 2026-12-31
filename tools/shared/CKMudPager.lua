-- CKMudPager: reads one of the game's lists (inventory, materials...) to its last page.
-- With `pager on` (or a very long list) the game stops after each page:
--   [ Return to continue, (q)uit, (r)efresh, (b)ack, or page number (1/3) ]
-- and refuses every other command until the last page is out.
--
--   local r = CKMudPager({ cmd = "inventory", done = function(lines, ok) ... end,
--                          tempTimer = tempTimer, killTimer = killTimer })
--   r.line(l)   every line from the game goes here
--   r.stop()    give up: done is never called
--
-- done gets every line that came (page prompts left out); ok is false when the list never ended.
-- Optional: last = patterns that end the list (default: the inventory lists' closing line; a heading
-- will do for a list without one), settle = seconds of peace after it, send = your own send,
-- tries = 3-second waits without the end before giving up (default 3; more for a game that's behind).
-- Packages that need it list this file first in package.json's "scripts".
function CKMudPager(o)
  local PROMPT = "%[ Return to continue, .*page number %((%d+)/(%d+)%) %](.*)"
  local REFUSED = "Valid commands while paging are"
  local SETTLE, WAIT, TRIES = o.settle or 0.5, 3, o.tries or 3
  local last = o.last or { "^To see additional inventory use:" }
  local send = o.send or send
  local setT, killT = o.tempTimer or tempTimer, o.killTimer or killTimer
  local r = { lines = {}, page = 0 }
  local open, ended, tries, skip, retried, timer = true, false, 0, 0, false, nil
  local blind, held = false, false   -- a Return went to a page we couldn't see; its prompt came after: they're held back

  local function arm(secs, fn)
    if timer then killT(timer) end
    timer = setT(secs, function() timer = nil; if open then fn() end end)
  end
  function r.stop()
    open = false
    if timer then killT(timer); timer = nil end
  end
  local function finish(ok) r.stop(); o.done(r.lines, ok) end
  local wait
  -- Quiet for a while: the CKMud phone apps don't show a prompt to the plugins until its line ends, so a
  -- Return turns the page we can't see (and does nothing when there isn't one). The prompt then comes with
  -- the next page, often with that page's first item on the same line
  local function quiet()
    if tries >= TRIES then return finish(false) end
    tries, r.page, blind = tries + 1, r.page + 1, true
    send("")
    wait()
  end
  -- a list's last line can come with a page still to go, so it ends after some peace
  wait = function()
    if ended then arm(SETTLE, function() finish(true) end) else arm(held and tries == 0 and 1 or WAIT, quiet) end
  end
  local function take(l)
    r.lines[#r.lines + 1] = l
    for _, p in ipairs(last) do
      if l:find(p) then ended = true; return wait() end
    end
  end

  function r.line(l)
    if not open then return end
    local page, pages, rest = l:match(PROMPT)
    if page then
      page, pages = tonumber(page), tonumber(pages)
      local function joined() if rest:find("%S") then take(rest) end end
      if skip > 0 then skip = skip - 1; return joined() end
      -- printed again after any chat or fight line: each page is answered once. (0/3): page 1 is on its way
      if page <= r.page then
        -- the one we turned unseen: the list is moving, however many pages it has
        if blind then blind, held, tries = false, true, 0; wait() end
        return joined()
      end
      r.page, tries, blind = page, 0, false
      if page < pages then send(tostring(page + 1)) end
      wait()
      return joined()
    end
    if l:find(REFUSED, 1, true) then
      -- another list was still open and took our command: close it (its prompt comes once more), ask again
      if r.page > 0 or retried then return end
      retried, skip = true, 1
      send("q")
      send(o.cmd)
      return wait()
    end
    take(l)
  end

  send(o.cmd)
  wait()
  return r
end
