-- tools/shared/CKMudPager.lua: lists read to their last page. Run from the repo root: lua tests/CKMudPager_test.lua
-- The prompt and the refusal are the game's (Vorricer's log, 20 December 2026).
local function ok(c, what) assert(c, what); print("OK  " .. what) end
local now, id, timers, sent = 0, 0, {}, {}
function tempTimer(d, f) id = id + 1; timers[id] = { at = now + d, f = f }; return id end
function killTimer(i) timers[i] = nil end
function send(c) sent[#sent + 1] = c end
local function wait(s)
  local to = now + s
  while true do
    local best, bi
    for i, t in pairs(timers) do if t.at <= to and (not best or t.at < best.at) then best, bi = t, i end end
    if not best then break end
    timers[bi] = nil; now = best.at; best.f()
  end
  now = to
end
local function took() local s = table.concat(sent, "|"); sent = {}; return s end
local function page(a, b) return "[ Return to continue, (q)uit, (r)efresh, (b)ack, or page number (" .. a .. "/" .. b .. ") ]" end
local END = "To see additional inventory use:"
dofile("tools/shared/CKMudPager.lua")
local got, good, calls
local function read(o)
  got, good, calls = nil, nil, 0
  o = o or {}
  o.cmd = o.cmd or "inventory"
  o.done = function(l, k) got, good, calls = table.concat(l, ","), k, calls + 1 end
  return CKMudPager(o)
end

local r = read(); r.line("a"); r.line(END); ok(took() == "inventory" and not got, "asks, waits for more after the last line")
wait(0.5); ok(got == "a," .. END and good and calls == 1, "no pager: done half a second later")
r.line("b"); wait(20); ok(calls == 1 and took() == "", "then it's over")

r = read(); took(); r.line(page(0, 3)); r.line("a"); ok(took() == "", "(0/3): page 1 comes by itself")
r.line(page(1, 3)); ok(took() == "2", "turns to page 2")
r.line("[OOC: Tester] hi"); r.line(page(1, 3)); ok(took() == "", "the same prompt after chat: not twice")
r.line("b"); r.line(page(2, 3)); ok(took() == "3", "and 3")
wait(2); r.line("c"); r.line(END); wait(0.5); ok(got:find("^a,.*b,c,To see") and not got:find("Return to"), "every page, prompts left out")

r = read(); took(); r.line("a"); r.line(END); r.line(page(1, 2)); ok(took() == "2", "the last line with a page to go: turned too")
wait(0.5); ok(good, "then done")

r = read(); took(); r.line("Valid commands while paging are RETURN, Q, R, B, or a numeric value."); r.line(page(1, 4))
ok(took() == "q|inventory", "another list open: closed, asked again")
r.line("a"); r.line(page(1, 2)); ok(took() == "2", "then its own pages"); r.line(END); wait(1); ok(good, "done")

r = read(); took(); r.line("a"); wait(3); ok(#sent == 1 and took() == "", "prompt not seen: a Return")
r.line(page(1, 2)); ok(#sent == 0, "that prompt late: already turned"); r.line("b"); r.line(END); wait(1); ok(good and got:find("b"), "done")

r = read(); took(); r.line("a"); wait(30); ok(got == "a" and good == false and calls == 1, "never ends: gives what came")
r = read({ tries = 10 }); r.line("a"); wait(25); ok(calls == 0, "tries: waits longer for a game that's behind")
r.line("b"); r.line(END); wait(1); ok(good and got:find("b"), "  and takes the late list")
r = read(); r.line("a"); r.stop(); r.line(END); wait(30); ok(calls == 0, "stopped: silence")
r = read({ cmd = "equipment", last = { "^You are using:" }, settle = 1 }); r.line("You are using:"); r.line("x"); wait(1)
ok(good and got == "You are using:,x", "a list with only a heading")
-- The phone apps hold a prompt back until its line ends: it comes with the next page's first line
local function phone(pages, joined)
  local at, shown = 0, 0
  local r = read(); took()
  local function page_(n)
    if n > 1 then if joined then r.line(page(n - 1, pages) .. "item" .. n) else r.line(page(n - 1, pages)); r.line("item" .. n) end
    else r.line("item1") end
    if n == pages then r.line(END) end
  end
  page_(1); at = 1
  while not got and shown < 200 do
    shown = shown + 1; wait(0.5)
    for _, c in ipairs(sent) do if at < pages then at = at + 1; page_(at) end end
    sent = {}
  end
  return at
end
for _, joined in ipairs({ false, true }) do
  local at = phone(30, joined)
  local all = good == true
  for n = 1, 30 do all = all and (got .. ","):find("item" .. n .. ",", 1, true) ~= nil end
  ok(at == 30 and all, "phone app, 30 pages, prompts held back" .. (joined and " and joined to the next item" or "") .. ": every item")
end
ok(now > 0 and calls == 1, "  and done once")
r = read(); took(); r.line("a"); for _ = 1, 40 do wait(1); r.line("[OOC: Tester] hi") end
ok(calls == 1 and good == false, "chat alone doesn't keep it waiting for a list that never ends")
print("CKMudPager: ALL PASSED")
