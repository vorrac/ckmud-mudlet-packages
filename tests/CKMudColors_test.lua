-- tools/shared/CKMudColors.lua: cecho/decho tags as ANSI on the CKMud clients, nothing in Mudlet.
-- Then the same under the iOS client's real Mudlet shim, when the client repo is next to this one.
-- Run from the repo root: lua tests/CKMudColors_test.lua
local function ok(cond, what) assert(cond, what); print("OK  " .. what) end
local E = "\27["
local function fresh()
  CKMudColors, color_table = nil, nil
  local out = {}
  echo = function(t) out[#out + 1] = t end
  cecho = function() error("the client's own cecho should not be called") end
  decho = cecho
  return out
end

-- ---------------------------------------------------------------- a client (no color_table)
local out = fresh()
dofile("tools/shared/CKMudColors.lua")
cecho("<grey>hi\n")
ok(out[1] == E .. "38;2;190;190;190mhi" .. E .. "0m\n", "cecho <grey>: ANSI grey, reset before the newline")
cecho("<white>  gom attack <cmd>  <dim_gray>x")
ok(out[2] == E .. "38;2;255;255;255m  gom attack <cmd>  " .. E .. "38;2;105;105;105mx" .. E .. "0m", "placeholders like <cmd> stay")
cecho("<red:white>a<reset>b")
ok(out[3] == E .. "38;2;255;0;0m" .. E .. "48;2;255;255;255ma" .. E .. "0mb" .. E .. "0m", "fg:bg and <reset>")
cecho("<#FF8800>a")
ok(out[4] == E .. "38;2;255;136;0ma" .. E .. "0m", "<#RRGGBB>")
decho("<128,0,0:0,0,0>a<r>b")
ok(out[5] == E .. "38;2;128;0;0m" .. E .. "48;2;0;0;0ma" .. E .. "0mb" .. E .. "0m", "decho <r,g,b:r,g,b> and <r>")
decho("<255,215,0,255:0,0,0,0>gold")
ok(out[6]:find("38;2;255;215;0m", 1, true), "decho with alpha (what copy2decho gives)")
cecho("plain <job> text")
ok(out[7] == "plain <job> text", "no colour tags: as it was")
cecho("main", "<sky_blue>w")
ok(out[8] == E .. "38;2;135;206;235mw" .. E .. "0m", "cecho(window, text): the text")
-- a second package loads its copy: still one layer, not ANSI wrapped twice
dofile("tools/shared/CKMudColors.lua")
cecho("<green>g")
ok(out[9] == E .. "38;2;0;255;0mg" .. E .. "0m", "loaded twice: converted once")

-- ---------------------------------------------------------------- Mudlet (color_table): left alone
fresh()
color_table = { white = { 255, 255, 255 } }
local mine = function() end
cecho = mine
dofile("tools/shared/CKMudColors.lua")
ok(cecho == mine and CKMudColors == nil, "Mudlet: cecho untouched")

-- ---------------------------------------------------------------- every package gets it
for _, f in ipairs({ "dist/Score.mpackage", "dist/BossHelpers.mpackage" }) do
  local h = io.open(f) and io.popen("unzip -p '" .. f .. "' '*.xml' 2>/dev/null")
  if h then
    local x = h:read("a"); h:close()
    assert(#x > 0, f .. ": nothing in the package")
    ok(x:find("<name>CKMud colours</name>", 1, true) and x:find("<name>CKMud colours</name>", 1, true) < x:find("<name>CKMud update</name>", 1, true),
      f .. ": the colours script, first")
  end
end

-- ---------------------------------------------------------------- the real iOS shim
local SHIM = (os.getenv("HOME") or "") ..
  "/Workspaces/Personal/CKMud-2D-iPhone-handoff/ios/CKMudCore/Sources/CKMudCore/Plugins/Resources/mudlet-shim.lua"
local h = io.open(SHIM)
if not h then print("CKMudColors on the client shim: SKIPPED (no shim at " .. SHIM .. ")"); return end
local shimSrc = h:read("a"); h:close()
local mine = assert(io.open("tools/shared/CKMudColors.lua")):read("a")
if _VERSION ~= "Lua 5.4" then   -- the clients run 5.4; one loop there assigns to its own variable
  shimSrc = shimSrc:gsub('for l in s:gmatch%("%[%^\\n%]%+"%) do\n(%s+)l = l:gsub', 'for l0 in s:gmatch("[^\\n]+") do\n%1local l = l0:gsub')
end
CKMudColors, color_table, echo, cecho, decho = nil, nil, nil, nil, nil
local notes = {}
mud = setmetatable({}, { __index = function(_, k) if type(k) == "string" and k:sub(1, 1) == "_" then return function() end end end })
function mud._note(s) notes[#notes + 1] = tostring(s) end
function mud._stripMudletColorTags(s) return (s:gsub("<[^<>]+>", "")) end
local realPrint = print
assert(load(shimSrc, "=Lua54MudletShim"))()
print = realPrint
assert(color_table == nil, "the shim has no color_table")
assert(load(mine, "=CKMud colours"))()
cecho("<grey>[gom] help\n")
ok(notes[#notes] == E .. "38;2;190;190;190m[gom] help" .. E .. "0m\n", "iOS shim: cecho reaches the screen as ANSI")
print("CKMudColors: ALL PASSED")
