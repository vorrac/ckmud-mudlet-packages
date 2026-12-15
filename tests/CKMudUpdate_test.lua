-- tools/shared/CKMudUpdate.lua: download first, swap only when the download worked
local fails = 0
local function check(c, m) if c then print("ok   " .. m) else fails = fails + 1; print("FAIL " .. m) end end

local handlers, calls, timers, installed, downloads
local function reset(pkgs)
  handlers, calls, timers, downloads = {}, {}, {}, {}
  installed = pkgs
end
local hid = 0
function registerAnonymousEventHandler(ev, fn) hid = hid + 1; handlers[hid] = { ev = ev, fn = fn }; return hid end
function killAnonymousEventHandler(id) handlers[id] = nil end
local function raise(ev, ...) for id, h in pairs(handlers) do if h.ev == ev then h.fn(ev, ...) end end end
function tempTimer(_, fn) timers[#timers + 1] = fn end
local function runTimers() local t = timers; timers = {}; for _, fn in ipairs(t) do fn() end end
function getMudletHomeDir() return "/profile" end
function getPackages() return installed end
function getPackageInfo() return "9.9.9" end
local stuck = {}   -- packages Mudlet won't let go of
function uninstallPackage(n)
  calls[#calls + 1] = "uninstall " .. n
  if stuck[n] then return false end
  for i, p in ipairs(installed) do if p == n then table.remove(installed, i); break end end
end
local said = ""
function cecho(s) said = said .. s end
function installPackage(p) calls[#calls + 1] = "install " .. p end
function downloadFile(file, url) downloads[#downloads + 1] = { file = file, url = url } end
os.remove = function() end

dofile("tools/shared/CKMudUpdate.lua")

reset({ "Majerska", "Chores" })
CKMudUpdate("Majerska")
check(#downloads == 1 and downloads[1].url:match("/releases/latest/download/Majerska%.mpackage$"), "downloads the latest release asset")
check(#calls == 0, "nothing removed before the download finishes")
raise("sysDownloadDone", "/profile/other.mpackage")
check(#calls == 0, "ignores other downloads")
raise("sysDownloadDone", downloads[1].file); runTimers()
check(calls[1] == "uninstall Majerska" and calls[2] == "install " .. downloads[1].file, "then uninstalls and installs the download")
check(next(handlers) == nil, "handlers cleaned up")

reset({ "Majerska" })
CKMudUpdate("Majerska")
raise("sysDownloadError", "404 Not Found", downloads[1].file); runTimers()
check(#calls == 0, "a failed download leaves the installed copy alone")
check(next(handlers) == nil, "handlers cleaned up after a failure")

reset({ "dl2" })
CKMudUpdate("DataLords2")
raise("sysDownloadDone", downloads[1].file); runTimers()
check(calls[1] == "uninstall dl2" and calls[2]:match("^install "), "removes the old dl2 copy, skips the absent DataLords2")

-- an .xml download older than the installed copy is not installed
local fileText
io.open = function() if fileText then return { read = function() return fileText end, close = function() end } end end
reset({ "gumshoe" })
CKMudUpdate("Gumshoe", "gumshoe.xml")   -- installed: 9.9.9 (getPackageInfo)
fileText = "G.VERSION = '1.14.5'"
raise("sysDownloadDone", downloads[1].file); runTimers()
check(#calls == 0, "an older release is not installed over a newer copy")
check(next(handlers) == nil, "handlers cleaned up after refusing a downgrade")
reset({ "gumshoe" })
CKMudUpdate("Gumshoe", "gumshoe.xml")
fileText = "G.VERSION = '9.10.0'"
raise("sysDownloadDone", downloads[1].file); runTimers()
check(calls[1] == "uninstall gumshoe" and calls[2]:match("^install "), "a newer release is installed")
reset({ "gumshoe" })
CKMudUpdate("Gumshoe", "gumshoe.xml")
fileText = "G.VERSION = '9.9.9'"
raise("sysDownloadDone", downloads[1].file); runTimers()
check(calls[2] and calls[2]:match("^install "), "the same version is installed again")
fileText = nil

-- the old copy won't uninstall: tried twice, then nothing installed, and it says so
stuck.CryonFarm = true
reset({ "CryonFarm" }); said = ""
CKMudUpdate("CryonFarm")
raise("sysDownloadDone", downloads[1].file); runTimers(); runTimers(); runTimers()
local installs = 0
for _, c in ipairs(calls) do if c:match("^install ") then installs = installs + 1 end end
check(installs == 0 and calls[1] == "uninstall CryonFarm" and calls[2] == "uninstall CryonFarm", "a stuck old copy: removed twice, not installed over")
check(said:find("Couldn't remove the old CryonFarm", 1, true) and not said:find("already the latest", 1, true), "says it couldn't, not 'already the latest'")
-- it lets go on the second try: then installs
stuck.CryonFarm = nil
local tries = 0
local realUninstall = uninstallPackage
uninstallPackage = function(n) tries = tries + 1; if tries == 1 then calls[#calls + 1] = "uninstall " .. n; return false end; return realUninstall(n) end
reset({ "CryonFarm" })
CKMudUpdate("CryonFarm")
raise("sysDownloadDone", downloads[1].file); runTimers(); runTimers()
check(calls[#calls]:match("^install "), "lets go on the second try: installed")
uninstallPackage = realUninstall

downloadFile = nil
reset({})
CKMudUpdate("Gumshoe")
check(#calls == 0, "no downloadFile (CKMud client): just a message")

if fails > 0 then os.exit(1) end
