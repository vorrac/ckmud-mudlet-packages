-- Every package that fights keeps its `attack` across a restart: set it, then load the package
-- into a fresh Lua state (a new Mudlet session) that reads the same saved files.
-- Run from the repo root: lua tests/AttackSaved_test.lua
local PACKAGES = {   -- package, global table, its attack command, the variable read back
  { "FriezaQuest", "fq", "attack", "attack" }, { "Gogeta", "gog", "attack", "attack" },
  { "Majerska", "maj", "attack", "attack" }, { "CryonFarm", "cryon", "attack", "attack" },
  { "MoroQuest", "moro", "attack", "attack" }, { "DataLords2", "dl2", "attack", "attack" },
  { "YamoshiSpawn", "ys", "attack", "attack" }, { "FusionQuest", "fus", "attack", "attack" },
  { "Cumber", "cumber", "attack", "attack" }, { "NagaMarsh", "naga", "attack", "attack" },
  { "BossHelpers", "bt", "attack", "sbAttack" },
}

local disk = {}   -- the profile folder: path -> saved table, shared by both "sessions"
local function copy(t) if type(t) ~= "table" then return t end local c = {} for k, v in pairs(t) do c[k] = copy(v) end return c end

-- A fresh Mudlet-like environment: the stubs the packages need, everything else a no-op function
local function session()
  local env = {}
  local noop = function() end
  -- Mudlet's API (camelCase, and a few lowercase ones) is a no-op; the packages' own globals
  -- (fq, gog, BossHelpers, MSDP, msdp, ...) start out absent
  local LOWER = { send = true, cecho = true, echo = true, decho = true, hecho = true, display = true, sendAll = true }
  local OWN = { BossHelpers = true, BossTimer = true }
  setmetatable(env, { __index = function(_, k)
    local g = _G[k]
    if g ~= nil then return g end
    if OWN[k] then return nil end
    if LOWER[k] or (type(k) == "string" and k:find("%l%u")) then return noop end
    return nil
  end })
  env._G = env
  env.getMudletHomeDir = function() return "/profile" end
  env.getEpoch = function() return 1000 end
  env.os = os; env.string = string; env.math = math; env.pairs = pairs; env.ipairs = ipairs
  env.table = setmetatable({
    save = function(path, t) disk[path] = copy(t) end,
    load = function(path, t) local d = disk[path]; if not d then error("no file") end; for k, v in pairs(copy(d)) do t[k] = v end end,
  }, { __index = table })
  env.io = { open = function(path) if disk[path] then return { close = noop, read = function() return "" end } end end,
             exists = function(path) return disk[path] ~= nil end }
  env.tempTimer = function() return 1 end
  env.registerAnonymousEventHandler = function() return 1 end
  env.registerNamedEventHandler = function() return true end
  env.getProfileName = function() return "CKMUD Tester" end
  return env
end
local function load(pkg, env)
  local f = assert(io.open("packages/" .. pkg .. "/src/" .. pkg .. ".lua")):read("a")
  local chunk = assert(_G.load(f, "=" .. pkg, "t", env))
  chunk()
end

local function ok(c, what) assert(c, what); print("OK  " .. what) end
for _, p in ipairs(PACKAGES) do
  local pkg, g, cmd, var = p[1], p[2], p[3], p[4]
  local a = session()
  load(pkg, a)
  local T = a[g] or a[pkg:lower()]
  if pkg == "BossHelpers" then T = rawget(a, "BossHelpers") end
  assert(type(T) == "table", pkg .. ": no global table")
  ok(T[var] == "kill", pkg .. ": the default attack is kill")
  T.command(cmd, "de")
  ok(T[var] == "de", pkg .. ": set to de")
  -- a restart: a fresh session reading the same profile folder
  local b = session()
  load(pkg, b)
  local U = b[g] or b[pkg:lower()]
  if pkg == "BossHelpers" then U = rawget(b, "BossHelpers") end
  ok(U[var] == "de", pkg .. ": still de after a restart")
end
print("attack saved: ALL PASSED")
