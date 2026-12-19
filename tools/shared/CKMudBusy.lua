-- CKMudBusy: Gumshoe's repeat waits while one of our quest packages is running. A package registers
-- a check once: CKMudBusy.register("Cumber", function() return run.active end). When Gumshoe is about
-- to open a case (event gumshoe.repeat.starting), every busy package holds it with gum.hold(name);
-- a 15-second check lets each go (gum.release) once its run has ended, however it ended.
-- tools/build.py adds this file to every package; the newest copy to load does it for all of them.
local function CKMudBusyInstall()
  local VERSION = 1
  local prev = rawget(_G, "CKMudBusy")
  if type(prev) == "table" and (prev.version or 0) >= VERSION then return end
  local B = { version = VERSION, checks = type(prev) == "table" and prev.checks or {}, held = {} }
  B.HOLD = 6 * 3600   -- the longest a run may keep Gumshoe waiting
  B.EVERY = 15

  function B.register(name, isBusy)
    if type(name) == "string" and type(isBusy) == "function" then B.checks[name] = isBusy end
  end
  function B.busy(name)
    local f = B.checks[name]
    if not f then return false end
    local ok, r = pcall(f)
    return ok and r and true or false
  end
  local function gum() local g = rawget(_G, "gum"); if type(g) == "table" then return g end end

  local function watch()
    B.timer = nil
    local any = false
    for name in pairs(B.held) do
      if B.busy(name) then any = true
      else
        B.held[name] = nil
        local g = gum()
        if g and type(g.release) == "function" then pcall(g.release, name) end
      end
    end
    if any and type(tempTimer) == "function" then B.timer = tempTimer(B.EVERY, function() local cur = rawget(_G, "CKMudBusy"); if cur then cur.watch() end end) end
  end
  B.watch = watch

  -- gumshoe.repeat.starting: hold for every package that is busy now
  function B.onStarting()
    local g = gum()
    if not (g and type(g.hold) == "function") then return end
    local any = false
    for name in pairs(B.checks) do
      if B.busy(name) then
        pcall(g.hold, name, B.HOLD)
        B.held[name] = true
        any = true
      end
    end
    if any and not B.timer and type(tempTimer) == "function" then
      B.timer = tempTimer(B.EVERY, function() local cur = rawget(_G, "CKMudBusy"); if cur then cur.watch() end end)
    end
  end

  if type(prev) == "table" and prev.timer and type(killTimer) == "function" then pcall(killTimer, prev.timer) end
  if type(prev) == "table" and type(prev.held) == "table" then for k in pairs(prev.held) do B.held[k] = true end end
  if type(registerNamedEventHandler) == "function" then
    pcall(registerNamedEventHandler, "CKMudBusy", "CKMudBusy:GumshoeStarting", "gumshoe.repeat.starting",
      function() local cur = rawget(_G, "CKMudBusy"); if cur then cur.onStarting() end end)
  end
  CKMudBusy = B
  if next(B.held) then watch() end
end
CKMudBusyInstall()
