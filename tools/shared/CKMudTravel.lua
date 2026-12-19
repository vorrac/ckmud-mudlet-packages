-- CKMudTravel: Kaio-shin and Demons have portal (focus 'portal' <target>, 10% max ki), the better
-- teleport: for them a package's instant transmission (focus 'instant' <target>, or it <target>)
-- goes out as portal instead. The race comes from the MSDP package (from `score`), the server's
-- RACE if it ever sends it again, or the "Race: Kaio-shin" line of `score`, remembered per profile.
-- Unknown race: instant transmission as before.
--   CKMudTravel.cmd("focus 'instant' bulma") -> "focus 'portal' bulma" for a Kaio-shin or Demon
--   CKMudTravel.arrived(line) / CKMudTravel.failed(line): the lines either teleport gives
-- tools/build.py adds this file to every package; the newest copy to load does it for all of them.
local function CKMudTravelInstall()
  local VERSION = 1
  local prev = rawget(_G, "CKMudTravel")
  if type(prev) == "table" and (prev.version or 0) >= VERSION then return end
  local T = { version = VERSION, race = type(prev) == "table" and prev.race or nil }
  local FILE = type(getMudletHomeDir) == "function" and (getMudletHomeDir() .. "/ckmud_race.lua") or nil

  local function there(path)
    if not path or type(io) ~= "table" then return false end
    if type(io.exists) == "function" then local ok, x = pcall(io.exists, path); if ok and x then return true end end
    if type(io.open) == "function" then
      local ok, h = pcall(io.open, path)
      if ok and h then if type(h) == "userdata" or type(h) == "table" then pcall(function() h:close() end) end; return true end
    end
    return false
  end
  if not T.race and FILE and type(table.load) == "function" and there(FILE) then
    local t = {}
    pcall(table.load, FILE, t)
    if type(t.race) == "string" and t.race ~= "" then T.race = t.race end
  end

  -- the race, best source first
  function T.raceName()
    local m = rawget(_G, "MSDP")
    local r = type(m) == "table" and type(m.Player) == "table" and m.Player.race or nil
    if type(r) ~= "string" or r == "" then
      local raw = rawget(_G, "msdp")
      if raw ~= nil then local ok, v = pcall(function() return raw.RACE end); if ok and type(v) == "string" and v ~= "" then r = v end end
    end
    if type(r) ~= "string" or r == "" then r = T.race end
    return r
  end
  function T.hasPortal()
    local r = (T.raceName() or ""):lower()
    return r:find("kaio", 1, true) ~= nil or r:find("demon", 1, true) ~= nil
  end
  -- one command: instant transmission becomes portal for those who have it
  function T.cmd(c)
    if type(c) ~= "string" then return c end
    local target = c:match("^%s*focus%s+'instant'%s+(.-)%s*$") or c:match("^%s*focus%s+instant%s+(.-)%s*$")
      or c:match("^%s*it%s+(.-)%s*$")
    if target and target ~= "" and T.hasPortal() then return "focus 'portal' " .. target end
    return c
  end
  -- "You touch two fingers to your forehead and disappear suddenly." / "You step through the portal."
  function T.arrived(l)
    return l:find("You touch two fingers to your forehead and disappear suddenly.", 1, true) ~= nil
      or l == "You step through the portal."
  end
  -- "You failed." (instant transmission) / "You lost your concentration!" (portal)
  function T.failed(l) return l == "You failed." or l == "You lost your concentration!" end

  -- "Race: Kaio-shin" from score: kept for the next login
  function T.sawRace(r)
    if type(r) ~= "string" or r == "" or r == T.race then return end
    T.race = r
    if FILE and type(table.save) == "function" then pcall(table.save, FILE, { race = r }) end
  end
  if type(prev) == "table" and prev.trigger and type(killTrigger) == "function" then pcall(killTrigger, prev.trigger) end
  -- a plain "^Race:" pattern, read from `line`: every client's trigger engine handles it (the
  -- Windows/web client runs Lua 5.1, iOS/Android a Java regex); tempTrigger if there's no regex one
  local function onRace()
    local l = type(line) == "string" and line or (type(matches) == "table" and matches[1]) or ""
    local cur = rawget(_G, "CKMudTravel")
    if cur and cur.sawRace then cur.sawRace(l:match("^%s*Race:%s*([%a][%a'%-]*)")) end
  end
  local ok, id = false, nil
  if type(tempRegexTrigger) == "function" then ok, id = pcall(tempRegexTrigger, "^Race:", onRace) end
  if (not ok or not id) and type(tempTrigger) == "function" then ok, id = pcall(tempTrigger, "Race:", onRace) end
  if ok then T.trigger = id end
  CKMudTravel = T
end
CKMudTravelInstall()
