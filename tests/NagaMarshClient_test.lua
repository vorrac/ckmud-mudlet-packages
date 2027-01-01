-- NagaMarsh on the CKMud clients: no MSDP package (no MSDP table, no MSDP.changed), only the client's
-- `msdp` proxy (msdp.ROOM_VNUM) and its "msdp.ROOM_VNUM" event; the name from the profile, since the
-- server no longer sends CHARACTER_NAME. Runs the whole NagaMarsh test that way.
-- Run from the repo root: lua tests/NagaMarshClient_test.lua
local src = assert(io.open("tests/NagaMarsh_test.lua")):read("a")
local function swap(a, b)
  local i, j = src:find(a, 1, true)
  assert(i, "not in NagaMarsh_test.lua: " .. a)
  src = src:sub(1, i - 1) .. b .. src:sub(j + 1)
end
swap('MSDP = { Room = {}, Player = { name = "Tester" } }', [[
local vnum
msdp = setmetatable({}, { __index = function(_, k) if k == "ROOM_VNUM" then return vnum end end })
function getProfileName() return "CKMUD Tester" end
-- the test's own view of the room (a local: the package must see no MSDP global)
local MSDP = setmetatable({}, { __index = function(_, k) if k == "Room" then return { vnum = vnum } end end })
CLIENT = true]])
swap([[  MSDP.Room.vnum = v
  inbox[#inbox + 1] = function() handlers["MSDP.changed"](nil, "Room", "vnum", v) end]], [[  vnum = v
  assert(handlers["msdp.ROOM_VNUM"], "no msdp.ROOM_VNUM handler")
  inbox[#inbox + 1] = function() handlers["msdp.ROOM_VNUM"]("msdp.ROOM_VNUM") end]])
src = src:gsub('print%("ALL PASSED"%)', 'assert(rawget(_G, "MSDP") == nil, "an MSDP package table leaked in"); assert(N.progress.Tester, "name not from the profile")\nprint("ALL PASSED")', 1)
src = src:gsub('print%("ALL PASSED"%)', 'print("NagaMarsh on the CKMud clients (raw msdp, no MSDP package): ALL PASSED")')
assert(load(src, "=NagaMarsh_test (client)"))()
