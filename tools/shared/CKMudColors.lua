-- CKMudColors: colour on the CKMud clients (iOS, Android, Windows, web/desktop). Mudlet's cecho and
-- decho tags (<grey>, <red:white>, <#ff8800>, <128,128,128>, <reset>, <r>) mean nothing there: the iOS
-- app drops them, the web/desktop client knows seven names and prints the rest. Both draw ANSI colour
-- codes, so on a client cecho and decho become echo with ANSI (Mudlet's own RGB values), the colour
-- reset at the end of each message. Anything else in <...> (help placeholders like <cmd>) stays as it
-- is. Mudlet has color_table and is left alone. tools/build.py adds this file to every package; the
-- packages share one Lua state, so the newest copy to load does it for all of them.
-- (all inside a function: the client may run a package's scripts as one chunk, where a bare
-- return would stop the rest of the package)
local function CKMudColorsInstall()
local VERSION = 1
if type(rawget(_G, "color_table")) == "table" or type(echo) ~= "function" then return end
local prev = rawget(_G, "CKMudColors")
if type(prev) == "table" and (prev.version or 0) >= VERSION then return end

local M = { version = VERSION, rawEcho = (type(prev) == "table" and prev.rawEcho) or echo }
M.COLORS = {}
for name, r, g, b in ([[
AliceBlue=240,248,255 AntiqueWhite=250,235,215 BlanchedAlmond=255,235,205 BlueViolet=138,43,226
CadetBlue=95,158,160 CornflowerBlue=100,149,237 DarkGoldenrod=184,134,11 DarkGreen=0,100,0
DarkKhaki=189,183,107 DarkOliveGreen=85,107,47 DarkOrange=255,140,0 DarkOrchid=153,50,204
DarkSalmon=233,150,122 DarkSeaGreen=143,188,143 DarkSlateBlue=72,61,139 DarkSlateGray=47,79,79
DarkSlateGrey=47,79,79 DarkTurquoise=0,206,209 DarkViolet=148,0,211 DeepPink=255,20,147
DeepSkyBlue=0,191,255 DimGray=105,105,105 DimGrey=105,105,105 DodgerBlue=30,144,255
FloralWhite=255,250,240 ForestGreen=34,139,34 GhostWhite=248,248,255 GreenYellow=173,255,47
HotPink=255,105,180 IndianRed=205,92,92 LavenderBlush=255,240,245 LawnGreen=124,252,0
LemonChiffon=255,250,205 LightBlue=173,216,230 LightCoral=240,128,128 LightCyan=224,255,255
LightGoldenrod=238,221,130 LightGoldenrodYellow=250,250,210 LightGray=211,211,211
LightGrey=211,211,211 LightPink=255,182,193 LightSalmon=255,160,122 LightSeaGreen=32,178,170
LightSkyBlue=135,206,250 LightSlateBlue=132,112,255 LightSlateGray=119,136,153
LightSlateGrey=119,136,153 LightSteelBlue=176,196,222 LightYellow=255,255,224 LimeGreen=50,205,50
MediumAquamarine=102,205,170 MediumBlue=0,0,205 MediumOrchid=186,85,211 MediumPurple=147,112,219
MediumSeaGreen=60,179,113 MediumSlateBlue=123,104,238 MediumSpringGreen=0,250,154
MediumTurquoise=72,209,204 MediumVioletRed=199,21,133 MidnightBlue=25,25,112 MintCream=245,255,250
MistyRose=255,228,225 NavajoWhite=255,222,173 NavyBlue=0,0,128 OldLace=253,245,230
OliveDrab=107,142,35 OrangeRed=255,69,0 PaleGoldenrod=238,232,170 PaleGreen=152,251,152
PaleTurquoise=175,238,238 PaleVioletRed=219,112,147 PapayaWhip=255,239,213 PeachPuff=255,218,185
PowderBlue=176,224,230 RosyBrown=188,143,143 RoyalBlue=65,105,225 SaddleBrown=139,69,19
SandyBrown=244,164,96 SeaGreen=46,139,87 SkyBlue=135,206,235 SlateBlue=106,90,205
SlateGray=112,128,144 SlateGrey=112,128,144 SpringGreen=0,255,127 SteelBlue=70,130,180
VioletRed=208,32,144 WhiteSmoke=245,245,245 YellowGreen=154,205,50 alice_blue=240,248,255
antique_white=250,235,215 aquamarine=127,255,212 azure=240,255,255 background=0,0,0
beige=245,245,220 bisque=255,228,196 black=0,0,0 blanched_almond=255,235,205 blue=0,0,255
blue_violet=138,43,226 brown=165,42,42 burlywood=222,184,135 cadet_blue=95,158,160
chartreuse=127,255,0 chocolate=210,105,30 coral=255,127,80 cornflower_blue=100,149,237
cornsilk=255,248,220 cyan=0,255,255 dark_goldenrod=184,134,11 dark_green=0,100,0
dark_khaki=189,183,107 dark_olive_green=85,107,47 dark_orange=255,140,0 dark_orchid=153,50,204
dark_salmon=233,150,122 dark_sea_green=143,188,143 dark_slate_blue=72,61,139
dark_slate_gray=47,79,79 dark_slate_grey=47,79,79 dark_turquoise=0,206,209 dark_violet=148,0,211
deep_pink=255,20,147 deep_sky_blue=0,191,255 dim_gray=105,105,105 dim_grey=105,105,105
dodger_blue=30,144,255 firebrick=178,34,34 floral_white=255,250,240 foreground=255,255,255
forest_green=34,139,34 gainsboro=220,220,220 ghost_white=248,248,255 gold=255,215,0
goldenrod=218,165,32 gray=190,190,190 green=0,255,0 green_yellow=173,255,47 grey=190,190,190
honeydew=240,255,240 hot_pink=255,105,180 indian_red=205,92,92 ivory=255,255,240 khaki=240,230,140
lavender=230,230,250 lavender_blush=255,240,245 lawn_green=124,252,0 lemon_chiffon=255,250,205
light_blue=173,216,230 light_coral=240,128,128 light_cyan=224,255,255 light_goldenrod=238,221,130
light_goldenrod_yellow=250,250,210 light_gray=211,211,211 light_grey=211,211,211
light_pink=255,182,193 light_salmon=255,160,122 light_sea_green=32,178,170
light_sky_blue=135,206,250 light_slate_blue=132,112,255 light_slate_gray=119,136,153
light_slate_grey=119,136,153 light_steel_blue=176,196,222 light_yellow=255,255,224
lime_green=50,205,50 linen=250,240,230 magenta=255,0,255 maroon=176,48,96
medium_aquamarine=102,205,170 medium_blue=0,0,205 medium_orchid=186,85,211
medium_purple=147,112,219 medium_sea_green=60,179,113 medium_slate_blue=123,104,238
medium_spring_green=0,250,154 medium_turquoise=72,209,204 medium_violet_red=199,21,133
midnight_blue=25,25,112 mint_cream=245,255,250 misty_rose=255,228,225 moccasin=255,228,181
navajo_white=255,222,173 navy=0,0,128 navy_blue=0,0,128 old_lace=253,245,230 olive_drab=107,142,35
orange=255,165,0 orange_red=255,69,0 orchid=218,112,214 pale_goldenrod=238,232,170
pale_green=152,251,152 pale_turquoise=175,238,238 pale_violet_red=219,112,147
papaya_whip=255,239,213 peach_puff=255,218,185 peru=205,133,63 pink=255,192,203 plum=221,160,221
powder_blue=176,224,230 purple=160,32,240 red=255,0,0 rosy_brown=188,143,143 royal_blue=65,105,225
saddle_brown=139,69,19 salmon=250,128,114 sandy_brown=244,164,96 sea_green=46,139,87
seashell=255,245,238 sienna=160,82,45 sky_blue=135,206,235 slate_blue=106,90,205
slate_gray=112,128,144 slate_grey=112,128,144 snow=255,250,250 spring_green=0,255,127
steel_blue=70,130,180 tan=210,180,140 thistle=216,191,216 tomato=255,99,71 turquoise=64,224,208
violet=238,130,238 violet_red=208,32,144 wheat=245,222,179 white=255,255,255
white_smoke=245,245,245 yellow=255,255,0 yellow_green=154,205,50
]]):gmatch("([%w_]+)=(%d+),(%d+),(%d+)") do M.COLORS[name] = { tonumber(r), tonumber(g), tonumber(b) } end

local function rgb(spec)
  if spec == "" then return nil end
  local c = M.COLORS[spec]
  if c then return c end
  local h = spec:match("^#(%x%x%x%x%x%x)$")
  if h then return { tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16) } end
  local r, g, b = spec:match("^(%d+),(%d+),(%d+)")
  if r and spec:match("^%d+,%d+,%d+,?%d*$") then return { math.min(255, tonumber(r)), math.min(255, tonumber(g)), math.min(255, tonumber(b)) } end
end
local function sgr(c, base) return "\27[" .. base .. ";2;" .. c[1] .. ";" .. c[2] .. ";" .. c[3] .. "m" end

-- "<grey>x" -> "\27[38;2;190;190;190mx\27[0m"; text without colour tags comes back as it was
function M.toAnsi(text)
  text = tostring(text)
  local used = false
  local out = text:gsub("<([^<>]*)>", function(tag)
    if tag == "reset" or tag == "r" or tag == "/" then used = true; return "\27[0m" end
    local fg, bg = tag:match("^([^:]*):(.*)$")
    if not fg then fg, bg = tag, "" end
    local f, b = rgb(fg), rgb(bg)
    if (fg ~= "" and not f) or (bg ~= "" and not b) or not (f or b) then return nil end   -- not a colour
    used = true
    return (f and sgr(f, 38) or "") .. (b and sgr(b, 48) or "")
  end)
  if used then
    local body, nl = out:match("^(.-)(\n*)$")
    out = body .. "\27[0m" .. nl
  end
  return out
end

-- cecho(text) or cecho(window, text): the clients have one window
local function colored(a, b)
  local text = b
  if text == nil then text = a end
  return M.rawEcho(M.toAnsi(text))
end
M.cecho, M.decho = colored, colored
CKMudColors = M
cecho, decho = colored, colored
end
CKMudColorsInstall()
