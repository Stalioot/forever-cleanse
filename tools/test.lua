-- Fake WoW for Core.lua: unknown methods are no-ops, the ones the addon relies on keep state.
-- Run: node tools/test.js   (needs fengari in %LOCALAPPDATA%/fp-lua, same as Forever Pathfinder)
local CORE = ...
local W = { class = "DRUID", raid = false, members = 5, combat = false, known = { ["Remove Curse"] = true, ["Abolish Poison"] = true, ["Cure Poison"] = true }, printed = {} }

local METHODS
-- battlegrounds and some instances (W.restricted): once a native aura button is initialized, the client refuses every
-- write to it and to what hangs from it, in and out of combat ("Attempt to access forbidden object")
local function locked(o)
  local b = rawget(o, "native")
  return b and b.initialized and W.restricted
end
local function obj(kind, parent)
  local native = parent and (rawget(parent, "native") or parent.kind == "AuraButton" and parent) or nil
  return setmetatable({ kind = kind, parent = parent, native = native, scripts = {}, attrs = {}, points = {}, shown = true, w = 0, h = 0 }, { __index = function(o, k)
    if type(k) == "string" and k:find("^%u") and (locked(o) or o.kind == "AuraButton" and rawget(o, "initialized") and W.restricted) then
      return function() error("Attempt to access forbidden object") end
    end
    if METHODS[k] then return METHODS[k] end
    if type(k) == "string" and k:find("^%u") then return function() return nil end end -- WoW methods are Capitalized
  end })
end
METHODS = {
  SetScript = function(s, n, f) s.scripts[n] = f end, HookScript = function(s, n, f) s.scripts[n] = f end,
  SetAttribute = function(s, k, v)
    if W.combat and s.kind == "Button" and s.secure then error("SetAttribute on a protected frame in combat") end
    s.attrs[k] = v
  end,
  GetAttribute = function(s, k) return s.attrs[k] end,
  Show = function(s) s.shown = true end, Hide = function(s) s.shown = false end,
  SetShown = function(s, v) s.shown = not not v end, IsShown = function(s) return s.shown end,
  SetSize = function(s, w, h) s.w, s.h = w, h end, SetWidth = function(s, w) s.w = w end, SetHeight = function(s, h) s.h = h end,
  GetFrameLevel = function() return 1 end,
  GetWidth = function(s) return s.w end, GetHeight = function(s) return s.h end,
  SetPoint = function(s, ...)
    if W.combat and s.secure then error("SetPoint on a protected frame in combat") end
    s.point = { ... }
    s.points[#s.points + 1] = { ... }
  end,
  ClearAllPoints = function(s) s.points = {} end,
  SetAllPoints = function(s, rel) rel = type(rel) == "table" and rel or s.parent; s.points = { { "TOPLEFT", rel, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0 } } end,
  CreateTexture = function(s) return obj("Texture", s) end, CreateFontString = function(s) return obj("FontString", s) end,
  CreateLine = function(s) return obj("Line", s) end, CreateAnimationGroup = function(s) return obj("AnimationGroup", s) end,
  CreateAnimation = function(s) return obj("Animation", s) end,
  SetText = function(s, t) s.text = t end, GetText = function(s) return s.text end, GetStringWidth = function() return 40 end, GetStringHeight = function() return 14 end,
  SetFont = function() return true end,
  GetPoint = function() return "TOPLEFT", nil, "BOTTOMLEFT", 10, 700 end,
  GetLeft = function() return 100 end, GetTop = function() return 600 end,
  SetScale = function(s, v) s.scale = v end, GetScale = function(s) return s.scale or 1 end, GetEffectiveScale = function(s) return s.scale or 1 end,
  SetValue = function(s, v) s.value = v; if s.scripts.OnValueChanged then s.scripts.OnValueChanged(s, v, false) end end,
  AddAuraGroup = function(s, key, filter, opts)
    assert(type(opts.initializeFrame) == "function" and type(opts.candidateFilters) == "table", "aura group options")
    s.group = { key = key, filter = filter, max = opts.maxFrameCount, layout = opts.layout, sort = opts.sortMethod }
    s.native_buttons = {}
    for i = 1, opts.maxFrameCount do
      local b = obj("AuraButton", s)
      s.native_buttons[i] = b
      opts.initializeFrame(b)
      b.initialized = true -- from here on the client may lock it
    end
  end,
  SetAuraGroupLayout = function(s, _, l) s.group.layout = l end,
  SetFlowLayoutMaximumLineSize = function(s, v) s.line = v end,
  SetUnit = function(s, u) s.unit = u end,
  SetAlpha = function(s, a) s.alpha = a end,
  SetAuraGroupCandidateFilters = function(s, _, f) s.filters = f end,
}

function CreateFrame(kind, name, parent, template)
  local o = obj(kind, parent)
  o.secure = template == "SecureActionButtonTemplate"
  if name then _G[name] = o end
  W.frames = W.frames or {}
  W.frames[#W.frames + 1] = o
  return o
end
function CreateFont() return obj("Font") end
function CreateFontFamily(_, members) -- names in other alphabets: Barlow for Latin, the game's fonts for the rest
  for _, m in ipairs(members) do if m.alphabet == "russian" and m.file:find("CYR") then W.cyrillic = true end end
  return obj("Font")
end
UIParent, GameTooltip = obj("Frame"), obj("GameTooltip")
UISpecialFrames, SlashCmdList = {}, {}
tinsert = table.insert
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function CopyTable(t) local c = {} for k, v in pairs(t) do c[k] = type(v) == "table" and CopyTable(v) or v end return c end
function print(...) W.printed[#W.printed + 1] = table.concat({ ... }, " ") end
function UnitClass(u) if u == "player" then return "Druid", W.class end return "Warrior", "WARRIOR" end
W.names = {}
function UnitName(u) return W.names[u] or "N-" .. u end
function IsInRaid() return W.raid end
function GetNumGroupMembers() return W.members end
function GetNumSubgroupMembers() return W.raid and 0 or (W.members - 1) end
function GetRaidRosterInfo(i) return "N" .. i, 0, math.floor((i - 1) / 5) + 1 end
function IsPlayerSpell(id) return W.knownIds[id] == true end
function InCombatLockdown() return W.combat end
function UnitInRange() return true end
date = os.date
function GetTime() return W.now or 100 end
function IsMouseButtonDown() return W.held end
function GetCursorPosition() return W.cursor or 0, 0 end
issecretvalue = function() return false end
STANDARD_TEXT_FONT = "font"
AuraContainerSortMethod, AuraContainerSortDirection = { Default = 1, AuraInstanceIDOnly = 9 }, { Normal = 1, Reverse = 2 }
AnchorUtil = { FlowLayoutAxis = { Horizontal = 1 }, FlowDirection = { Right = 1, Down = 2 } }
C_AddOns = { IsAddOnLoaded = function() return true end, LoadAddOn = function() end }
C_Timer = { NewTicker = function(_, f) W.tick = f end }
C_Secrets = { ShouldAurasBeSecret = function() return W.combat end }
W.sounds, W.played, W.soundN = {}, {}, 0
C_UnitAuras = { GetAuraDataByIndex = function(_, i) if i == 1 then return { name = "Curse of Tongues", spellId = 12889 } end end,
  AddAuraSound = function(trigger, info) assert(trigger == 0, "trigger: aura added"); W.soundN = W.soundN + 1; W.sounds[W.soundN] = info; return W.soundN end,
  RemoveAuraSound = function(id) W.sounds[id] = nil end }
function PlaySoundFile(f) W.played[#W.played + 1] = f end
W.knownIds = {}
local ids = {}
C_Spell = { GetSpellInfo = function(n)
  local byId = { [475] = "Remove Lesser Curse", [2782] = "Remove Curse", [2893] = "Abolish Poison", [526] = "Cure Poison", [527] = "Dispel Magic",
    [552] = "Abolish Disease", [528] = "Cure Disease", [4987] = "Cleanse", [1152] = "Purify", [1714] = "Curse of Tongues", [13526] = "Corrosive Poison" }
  if type(n) == "number" then return { spellID = n, name = (W.lang == "de" and byId[n] and ("DE " .. byId[n])) or byId[n] or ("Spell" .. n) } end
  ids[n] = ids[n] or (#ids + 1000 + n:len())
  if W.known[n] then W.knownIds[ids[n]] = true end
  return { spellID = ids[n], name = n }
end }

local NS = {}
assert(loadfile((CORE:gsub("Core%.lua$", "Debuffs.lua"))))("ForeverCleanse", NS)
assert(loadfile((CORE:gsub("Core%.lua$", "Locales.lua"))))("ForeverCleanse", NS)
assert(loadfile(CORE))("ForeverCleanse", NS)
local evf
for _, f in ipairs(W.frames) do if f.scripts.OnEvent then evf = f end end
local function fire(e, ...) evf.scripts.OnEvent(evf, e, ...) end
local function shownTiles()
  local n = 0
  for i = 1, 45 do local t = _G["ForeverCleanseTile" .. i]; if t and t.shown then n = n + 1 end end
  return n
end

-- party of 5, Druid
fire("ADDON_LOADED", "ForeverCleanse")
fire("PLAYER_LOGIN")
local t1 = assert(_G.ForeverCleanseTile1, "tile 1 built")
assert(shownTiles() == 5, "party: 5 squares, got " .. shownTiles())
assert(t1.attrs.unit == "player" and t1.attrs.spell1 == "Remove Curse" and t1.attrs.spell2 == "Abolish Poison", "druid spells on the buttons")
assert(_G.ForeverCleanseTile5.attrs.unit == "party4", "fifth square is party4")
assert(t1.w == 48 and t1.h == 48, "party squares are 48x48")
W.members = 1; fire("GROUP_ROSTER_UPDATE")
assert(_G.ForeverCleanseTile1.parent.w == 48, "solo: grid one column wide, got " .. _G.ForeverCleanseTile1.parent.w)
W.members = 5; fire("GROUP_ROSTER_UPDATE")

---------------------------------------------------------------- audit: several debuffs on one square, measured on screen
-- rect of an object in screen units: { left, right, bottom, top }
local function scaleOf(o) local k = 1; while o do k = k * (rawget(o, "scale") or 1); o = rawget(o, "parent") end return k end
local rect
local known = {} -- rects already worked out; forgotten whenever something moves
local function edge(o, point)
  local r = rect(o)
  local x = point:find("LEFT") and r[1] or point:find("RIGHT") and r[2] or (r[1] + r[2]) / 2
  local y = point:find("TOP") and r[4] or point:find("BOTTOM") and r[3] or (r[3] + r[4]) / 2
  return x, y
end
local function measure(o)
  if o == UIParent or #o.points == 0 then return { 0, o.w, -o.h, 0 } end
  local k = scaleOf(o)
  local l, r, b, t, cx, cy
  for _, p in ipairs(o.points) do
    local name, rel, relp, x, y = p[1], p[2], p[3], p[4], p[5]
    if type(rel) ~= "table" then rel, relp, x, y = o.parent, type(rel) == "string" and rel or name, type(rel) == "number" and rel or relp, type(rel) == "number" and relp or x end
    if type(relp) ~= "string" then relp, x, y = name, relp, x end
    local ax, ay = edge(rel, relp)
    ax, ay = ax + (tonumber(x) or 0) * k, ay + (tonumber(y) or 0) * k
    if name:find("LEFT") then l = ax elseif name:find("RIGHT") then r = ax else cx = ax end
    if name:find("TOP") then t = ay elseif name:find("BOTTOM") then b = ay else cy = ay end
  end
  local w, h = o.w * k, o.h * k
  if not l then l = r and r - w or cx - w / 2 end
  if not r then r = l + w end
  if not t then t = b and b + h or cy + h / 2 end
  if not b then b = t - h end
  return { l, r, b, t }
end
rect = function(o) known[o] = known[o] or measure(o); return known[o] end
local function cut(a, b)
  local r = { math.max(a[1], b[1]), math.min(a[2], b[2]), math.max(a[3], b[3]), math.min(a[4], b[4]) }
  return (r[2] - r[1] > 0.01 and r[4] - r[3] > 0.01) and r or nil
end
local function near(a, b) return math.abs(a - b) < 0.05 end
-- the client lays the n debuffs of a member in a container: one row, wrapped at the line size
local function place(c, n)
  known = {}
  local L, x, y = c.group.layout, 0, 0
  local shown = {}
  for i = 1, math.min(n, c.group.max) do
    if i > 1 and x + L.elementWidth > (c.line or 1e9) + 1e-6 then x, y = 0, y - L.elementHeight - L.lineSpacing end
    local b = c.native_buttons[i]
    b.points = { { "TOPLEFT", c, "TOPLEFT", x, y } }
    x = x + L.elementWidth + L.elementSpacing
    shown[i] = b
  end
  return shown
end
local function tileOf(unit)
  for _, f in ipairs(W.frames) do if f.secure and f.shown and f.attrs.unit == unit then return f end end
end
local function audit(where, unit)
  known = {}
  local bad = {}
  local function check(ok, what) if not ok then bad[#bad + 1] = where .. ": " .. what end end
  local t = tileOf(unit)
  if not t then return { where .. ": no square for " .. unit } end
  local box = rect(t)
  check(t.aura.unit == unit, "the square casts on " .. unit .. " but shows " .. tostring(t.aura.unit))
  for n = 1, 7 do
    local base = place(t.aura, n)[1]
    local whole = rect(base.fcIcon)
    local inside = cut(whole, box)
    check(inside and near(inside[2] - inside[1], whole[2] - whole[1]) and near(inside[4] - inside[3], whole[4] - whole[3]), n .. " debuffs: the first icon leaves its square")
    check((whole[2] - whole[1]) / (box[2] - box[1]) < 0.7, n .. " debuffs: icon too big for its square")
    local mx, my = (whole[1] + whole[2]) / 2, (whole[3] + whole[4]) / 2
    for k = 2, 4 do
      local clip = t.parts[k]
      check(clip.aura.unit == unit, "piece " .. k .. " shows " .. tostring(clip.aura.unit) .. " instead of " .. unit)
      local window = rect(clip)
      for slot, b in ipairs(place(clip.aura, n)) do
        local icon = rect(b.fcIcon)
        local seen = cut(icon, window)
        if slot ~= k then check(not seen, n .. " debuffs: debuff " .. slot .. " is drawn again over the piece of debuff " .. k)
        else
          check(seen, n .. " debuffs: debuff " .. k .. " is missing")
          check(near((icon[1] + icon[2]) / 2, mx) and near((icon[3] + icon[4]) / 2, my), n .. " debuffs: the piece of debuff " .. k .. " is off the icon's centre")
          check(cut(window, box) and near(window[2] - window[1], (box[2] - box[1]) / 2), n .. " debuffs: piece " .. k .. " is not half a square wide")
        end
      end
    end
    if t.more then
      local seen = false
      for slot, b in ipairs(place(t.more.aura, n)) do if cut(rect(b), rect(t.more)) then seen = slot end end
      check(n >= 5 and seen == 5 or n < 5 and not seen, n .. " debuffs: the + mark is wrong")
    else check(n < 5, n .. " debuffs: nothing says there are more than four") end
  end
  return bad
end
local found, count = {}, 0
local function run(where, unit)
  for _, m in ipairs(audit(where, unit)) do
    count = count + 1
    if not found[m] then found[m] = true; found[#found + 1] = m end
  end
end
run("party", "player"); run("party", "party4")
-- a battleground: the raid fills up while the client refuses writes to the buttons already made
W.raid, W.restricted, W.members = true, true, 8
fire("GROUP_ROSTER_UPDATE"); run("battleground, 8 players", "raid1"); run("battleground, 8 players", "raid8")
W.members = 40
fire("GROUP_ROSTER_UPDATE"); run("battleground, 40 players", "raid1"); run("battleground, 40 players", "raid40")
W.raid, W.members = false, 5
fire("GROUP_ROSTER_UPDATE"); run("dungeon after the battleground", "player")
-- what was refused goes through later: turning the pulse off in a battleground reaches the buttons once they open up
local function pulsing(t) for _, b in ipairs(t.buttons) do if b.fcPulseOn then return true end end return false end
if t1.containers then
  ForeverCleanseDB.pulse = false; fire("GROUP_ROSTER_UPDATE")
  assert(pulsing(t1) and t1.dirty, "refused: remembered")
  W.restricted, W.now = false, 200; W.tick()
  assert(not pulsing(t1) and not t1.dirty, "tried again and done")
  ForeverCleanseDB.pulse = true; fire("GROUP_ROSTER_UPDATE")
end
W.restricted = false
fire("GROUP_ROSTER_UPDATE")
if count > 0 then error("audit: " .. count .. " problems\n  " .. table.concat(found, "\n  "), 0) end

-- raid of 23: rows by group, 36px squares
W.raid, W.members = true, 23
fire("GROUP_ROSTER_UPDATE")
assert(shownTiles() == 23, "raid 23: 23 squares, got " .. shownTiles())
local r1, r6 = tileOf("raid1"), tileOf("raid6")
assert(r6 and r6.point[4] == 0, "group 2 starts a new row at x=0")
assert(r1.w == 36, "raid squares are 36")
local rows = {}
for _, c in ipairs(r1.containers) do rows[#rows + 1] = c.group.max end
assert(table.concat(rows, ",") == "1,2,3,4,5", "native rows: whole icon, pieces 2-4, the + from the fifth, got " .. table.concat(rows, ","))
for _, c in ipairs(r1.containers) do assert(c.group.sort == 9, "every row in the order the debuffs landed") end

-- in combat nothing protected may change: roster change is deferred, then applied
W.combat = true
W.members = 7
fire("GROUP_ROSTER_UPDATE")
W.names.raid2 = "Newcomer"; fire("GROUP_ROSTER_UPDATE")
assert(tileOf("raid2").name.text == "Newcomer", "a new player behind a raid seat: the name changes also in combat")
W.tick() -- range fade runs in combat without errors
assert(shownTiles() == 23, "no layout change in combat")
W.combat = false
fire("PLAYER_REGEN_ENABLED")
assert(shownTiles() == 7, "deferred layout applied after combat, got " .. shownTiles())
assert(tileOf("raid2").buttons[1].fcName.text == "Newcomer", "and on the native button after it")
W.names = {}

-- options: open, theme and mode, ignore list by id and by learned name, slash commands
SlashCmdList.FOREVERCLEANSE("")
assert(_G.ForeverCleanseOptions and _G.ForeverCleanseOptions.shown, "options open")
local db = ForeverCleanseDB
assert(db.mode == "only" and db.theme == "shadow", "defaults")

-- preview: opens with the options, seeded with the druid's two types, clicks remove with the right button only
_G.ForeverCleanseOptions.scripts.OnShow()
local pv = assert(_G.ForeverCleansePreview, "preview built")
assert(pv.shown, "preview shown with the options")
local curse, poison
for i, t in pairs(pv.tiles) do if t.icon.shown then if i == 2 then curse = t elseif i == 4 then poison = t end end end
assert(curse and poison, "preview seeded: curse on 2, poison on 4")
curse.scripts.OnClick(curse, "RightButton")
assert(pv.msg.text:find("does not remove"), "wrong button explained: " .. tostring(pv.msg.text))
curse.scripts.OnClick(curse, "LeftButton")
assert(pv.msg.text:find("removed") and not curse.icon.shown, "left click removes the curse")
for _, b in ipairs(pv.sizeB) do if b.size == 40 then b.scripts.OnClick(b) end end
local visible = 0
for _, t in pairs(pv.tiles) do if t.shown then visible = visible + 1 end end
assert(visible == 40, "preview 40 squares, got " .. visible)
pv.typeB[4].scripts.OnClick(pv.typeB[4]) -- Magic: a druid cannot remove it
assert(pv.msg.text:find("cannot remove"), "magic explained for druid")
pv.clear.scripts.OnClick(pv.clear)
-- two debuffs on one member: the second takes the right half; a click removes the one the button can remove
for _, b in ipairs(pv.sizeB) do if b.size == 5 then b.scripts.OnClick(b) end end
local rnd = math.random
math.random = function() return 2 end -- every test debuff goes to member 2
for _, ty in ipairs({ 1, 2, 1, 2, 1 }) do pv.typeB[ty].scripts.OnClick(pv.typeB[ty]) end -- curse, poison, curse, poison, curse
math.random = rnd
local t2 = pv.tiles[2]
assert(t2.icon.shown and t2.parts[2].shown and t2.parts[3].shown and t2.parts[4].shown and t2.more.shown, "five debuffs: four pieces and the +")
t2.scripts.OnClick(t2, "LeftButton")
assert(pv.msg.text:find("removed") and t2.parts[4].shown and not t2.more.shown, "one curse gone: the fifth slides in, still four, no +")
t2.scripts.OnClick(t2, "RightButton")
assert(pv.msg.text:find("Corrosive Poison") and t2.parts[3].shown and not t2.parts[4].shown, "a poison gone: three pieces")
math.random = function() return 2 end
pv.typeB[4].scripts.OnClick(pv.typeB[4]) -- magic: a druid cannot remove it, it takes no piece
math.random = rnd
assert(not t2.parts[4].shown, "a debuff you cannot remove never takes a piece")
pv.clear.scripts.OnClick(pv.clear)
_G.ForeverCleanseOptions.scripts.OnHide()
assert(not pv.shown, "preview hides with the options")
fire("UNIT_AURA", "player")
assert(db.seen["Curse of Tongues"] == 12889, "learned a debuff name out of combat")
SlashCmdList.FOREVERCLEANSE("lock")
assert(db.lock == true, "lock toggles")
SlashCmdList.FOREVERCLEANSE("reset")
assert(db.scale == 100 and db.point == nil, "reset")

-- shaman: two buttons, no enemy buff box (dropped: the game has its own)
W.class, W.known = "SHAMAN", { ["Cure Poison"] = true, ["Cure Disease"] = true, ["Purge"] = true }
W.raid, W.members = false, 3
fire("SPELLS_CHANGED")
assert(_G.ForeverCleanseTarget == nil, "no enemy buff box")
assert(t1.attrs.spell1 == "Cure Poison" and t1.attrs.spell2 == "Cure Disease", "shaman spells")

-- paladin before Cleanse: Purify on the left button, right does nothing
W.class, W.known = "PALADIN", { ["Purify"] = true }
fire("SPELLS_CHANGED")
assert(t1.attrs.spell1 == "Purify" and t1.attrs.spell2 == nil and t1.attrs.type2 == nil, "paladin: one spell, left button only")

-- preview: with one spell the right button explains it has nothing
_G.ForeverCleanseOptions.scripts.OnShow()
local pal = pv.tiles[2]
pal.scripts.OnClick(pal, "RightButton")
assert(pv.msg.text:find("no second spell"), "right button without a spell: " .. tostring(pv.msg.text))
_G.ForeverCleanseOptions.scripts.OnHide()
-- info panel: opens from the "i" button, follows the language
local info = assert(_G.ForeverCleanseInfo, "info panel built")
local infoB
for _, f in ipairs(W.frames) do if f.parent == _G.ForeverCleanseOptions and f.t and f.t.text == "i" then infoB = f end end
assert(infoB and not info.shown, "info button, panel closed")
infoB.scripts.OnClick(infoB)
assert(info.shown and info.rows[1].t.text:find("Lit square") and info.rows[2].t.text:find("Purify") and not info.rows[3].shown and info.h > 100, "info open in english, paladin: one spell row")
ForeverCleanseDB.lang = "it"; _G.ForeverCleanseOptions.refresh()
assert(info.rows[1].t.text:find("Casella accesa"), "info follows the language")
ForeverCleanseDB.lang = "en"
infoB.scripts.OnClick(infoB)
assert(not info.shown, "info closes")
-- browse: every debuff by type, search, a click fills the box, Add brings every rank, a row click removes them all
local opt = _G.ForeverCleanseOptions
if not opt.shown then SlashCmdList.FOREVERCLEANSE("") end
opt.refresh()
local editBox, addBtn, browseBtn
for _, f in ipairs(W.frames) do
  if f.parent == opt and f.kind == "EditBox" then editBox = f end
  if f.parent == opt and f.t and f.t.text == "Add" then addBtn = f end
  if f.parent == opt and f.t and f.t.text == "Browse" then browseBtn = f end
end
assert(editBox and addBtn and browseBtn, "browse, add and the box exist")
local br = _G.ForeverCleanseBrowse
browseBtn.scripts.OnClick(browseBtn)
assert(br.shown and br.list[1].entry, "browse opens on Curse with entries")
local search
for _, f in ipairs(W.frames) do if f.parent == br and f.kind == "EditBox" then search = f end end
search.text = "tongues"; search.scripts.OnTextChanged(search)
assert(br.list[1].entry[1] == "Curse of Tongues" and not br.list[2].shown, "search finds Curse of Tongues only")
br.list[1].scripts.OnEnter(br.list[1]); br.list[1].scripts.OnLeave(br.list[1]) -- spell tooltip on hover
br.list[1].scripts.OnClick(br.list[1])
assert(editBox.text == "Curse of Tongues 1714", "click fills the box: " .. tostring(editBox.text))
addBtn.scripts.OnClick(addBtn)
local n = 0
for _, name in pairs(ForeverCleanseDB.ignore) do if name == "Curse of Tongues" then n = n + 1 end end
assert(n >= 5, "every rank of Curse of Tongues ignored, got " .. n)
local tongueRow
for _, f in ipairs(W.frames) do if f.parent == opt and f.name == "Curse of Tongues" then tongueRow = f end end
assert(tongueRow and tongueRow.t.text:find("%+"), "one row for the name, with the other ranks counted")
tongueRow.scripts.OnClick(tongueRow)
for _, name in pairs(ForeverCleanseDB.ignore) do assert(name ~= "Curse of Tongues", "row click removes every rank") end
search.text = ""; search.scripts.OnTextChanged(search)
br.tabs[4].scripts.OnClick(br.tabs[4])
assert(br.state.type == "Magic" and br.list[1].entry, "Magic tab")
-- ignore list: Clear all empties it, Reset brings the addon's own list back, rows show the spell on hover, the wheel scrolls
local resetBtn, clearBtn
for _, f in ipairs(W.frames) do
  if f.parent == opt and f.t and f.t.text == "Reset" then resetBtn = f end
  if f.parent == opt and f.t and f.t.text == "Clear all" then clearBtn = f end
end
assert(resetBtn and clearBtn, "reset and clear all exist")
clearBtn.scripts.OnClick(clearBtn)
assert(next(ForeverCleanseDB.ignore) == nil, "clear all empties the list")
for _, e in ipairs(NS.DEBUFFS.Curse) do for i = 2, #e do ForeverCleanseDB.ignore[e[i]] = e[1] end end
opt.refresh()
local irows = {}
for _, f in ipairs(W.frames) do if f.parent == opt and f.scripts.OnMouseWheel and f.kind == "Button" then irows[#irows + 1] = f end end
local before = irows[1].name
irows[1].scripts.OnEnter(irows[1]); irows[1].scripts.OnLeave(irows[1])
irows[1].scripts.OnMouseWheel(irows[1], -1)
assert(irows[1].name ~= before, "the wheel scrolls the ignore list")
resetBtn.scripts.OnClick(resetBtn)
assert(ForeverCleanseDB.ignore[15822] == "Dreamless Sleep" and ForeverCleanseDB.ignore[12889] == nil, "reset brings the default list back")
assert(ForeverCleanseDB.ignore[1229451] == nil, "the XP auras are not in the list")
local ex = _G.ForeverCleanseTile1.aura.filters
assert(ex and ex.excludeSpellIDs[1229451], "the XP auras are always hidden from the squares")
assert(W.cyrillic, "fonts carry a Cyrillic member for Russian names")
-- key strip: the spell's own icon and its types; bar opacity slider
local sliders = {}
for _, f in ipairs(W.frames) do if f.kind == "Slider" and f.parent == opt then sliders[#sliders + 1] = f end end
assert(#sliders == 2, "size and bar opacity sliders, got " .. #sliders)
sliders[2].scripts.OnValueChanged(sliders[2], 40, true)
assert(ForeverCleanseDB.barAlpha == 40, "bar opacity saved")
sliders[1].scripts.OnValueChanged(sliders[1], 120, true)
assert(ForeverCleanseDB.scale == 120, "size slider still works")
local keyText
for _, f in ipairs(W.frames) do if f.parts and f.parts[1] and f.parts[1].icon then keyText = f.parts[1].text.text end end
assert(keyText and keyText:find("Poison"), "key strip names the types: " .. tostring(keyText))
-- grip: scaling stops when the button is released, even if OnMouseUp never reaches the grip
local grip
for _, f in ipairs(W.frames) do if f.scripts.OnMouseDown and f.scripts.OnMouseUp and f.parent == ForeverCleanseFrame then grip = f end end
assert(grip, "grip found")
W.held, W.cursor, ForeverCleanseDB.lock = true, 0, false
grip.scripts.OnMouseDown(grip)
W.cursor = 200; grip.scripts.OnUpdate(grip)
assert(ForeverCleanseDB.scale > 100 and grip.scripts.OnUpdate, "grip scales while held, scale " .. ForeverCleanseDB.scale)
W.held = false; grip.scripts.OnUpdate(grip)
assert(grip.scripts.OnUpdate == nil, "grip lets go when the button is released")
-- sound: one native registration per unit and removable spell ID, none for types the class cannot remove; off removes them all
local live, curse = 0, false
for _, info in pairs(W.sounds) do live = live + 1; if info.spellID == 14868 then curse = true end; assert(info.unitToken and info.soundFileID, "sound info") end
assert(live > 100 and not curse, "paladin: poison/disease/magic sounds, no curses, got " .. live)
local soundBtn
for _, f in ipairs(W.frames) do if f.parent == opt and f.t and f.t.text == "Sound when a debuff lands" then soundBtn = f end end
assert(soundBtn, "sound option exists")
soundBtn.scripts.OnClick(soundBtn)
assert(not ForeverCleanseDB.sound and next(W.sounds) == nil, "sound off removes every registration")
soundBtn.scripts.OnClick(soundBtn)
assert(ForeverCleanseDB.sound and next(W.sounds) and #W.played >= 1, "sound back on: registered again, plays once")
local dingBtn
for _, f in ipairs(W.frames) do if f.parent == opt and f.t and f.t.text == "Ding" then dingBtn = f end end
assert(dingBtn, "sound choices exist")
dingBtn.scripts.OnClick(dingBtn)
assert(ForeverCleanseDB.soundFile == 567458 and W.played[#W.played] == 567458, "picking a sound saves it and plays it")
for _, info in pairs(W.sounds) do assert(info.soundFileID == 567458, "registrations use the picked sound") end
-- title bar: shown, on mouseover (invisible until the mouse is on it) or hidden; Ctrl + right-click on a square opens the options
local keyF
for _, f in ipairs(W.frames) do if f.parts and f.parent == ForeverCleanseFrame then keyF = f end end
local barB = {}
for _, f in ipairs(W.frames) do if f.parent == _G.ForeverCleanseOptions and f.t then barB[f.t.text or ""] = f end end
assert(barB["Hidden"] and barB["On mouseover"] and barB["Shown"], "title bar choices")
barB["Hidden"].scripts.OnClick(barB["Hidden"])
assert(ForeverCleanseDB.bar == "hide" and not keyF.shown, "bar hidden")
barB["On mouseover"].scripts.OnClick(barB["On mouseover"])
assert(keyF.shown and keyF.alpha == 0, "bar invisible until the mouse is on it")
keyF.scripts.OnEnter(keyF); assert(keyF.alpha == 1, "mouse on the bar shows it")
keyF.scripts.OnLeave(keyF); assert(keyF.alpha == 0, "and hides it again")
-- Everyone + Hidden: no frame background, squares only; on mouseover the background comes back with the bar
ForeverCleanseDB.mode = "everyone"
barB["Hidden"].scripts.OnClick(barB["Hidden"])
assert(not ForeverCleanseFrame.bg.shown and not ForeverCleanseFrame.edge.shown, "everyone + hidden: squares only")
assert(not _G.ForeverCleansePreview.bg.shown and _G.ForeverCleansePreview.key.bg.shown, "preview: no frame background, its bar keeps its own")
barB["On mouseover"].scripts.OnClick(barB["On mouseover"])
assert(ForeverCleanseFrame.bg.shown and ForeverCleanseFrame.bg.alpha == 0, "on mouseover: background invisible")
keyF.scripts.OnEnter(keyF); assert(ForeverCleanseFrame.bg.alpha == 1, "background shows with the bar")
keyF.scripts.OnLeave(keyF); assert(ForeverCleanseFrame.bg.alpha == 0, "and hides with it")
ForeverCleanseDB.mode = "only"
barB["Shown"].scripts.OnClick(barB["Shown"])
assert(keyF.shown and keyF.alpha == 1, "bar back")
assert(ForeverCleanseFrame.bg.alpha == 1, "background back to normal")
assert(t1.attrs["ctrl-type2"] == "macro" and t1.attrs["ctrl-macrotext2"] == "", "Ctrl + right-click casts nothing")
_G.ForeverCleanseOptions.shown = false
function IsControlKeyDown() return true end
t1.scripts.PreClick(t1, "RightButton", true)
assert(not _G.ForeverCleanseOptions.shown, "not on the press")
t1.scripts.PreClick(t1, "RightButton", false)
assert(_G.ForeverCleanseOptions.shown, "Ctrl + right-click opens the options")
function IsControlKeyDown() return false end
-- other languages: the texts follow the language, the spells are cast by the client's own names (German client here)
ForeverCleanseDB.lang = "de"; _G.ForeverCleanseOptions.refresh()
local de
for _, f in ipairs(W.frames) do if f.parent == _G.ForeverCleanseOptions and f.t and f.t.text == "Hinzufügen" then de = f end end
assert(de, "options in German")
W.lang, W.class, W.known = "de", "DRUID", { ["DE Remove Curse"] = true, ["DE Abolish Poison"] = true }
fire("SPELLS_CHANGED")
assert(t1.attrs.spell1 == "DE Remove Curse" and t1.attrs.spell2 == "DE Abolish Poison", "German client: German spell names on the buttons, got " .. tostring(t1.attrs.spell1))
ForeverCleanseDB.lang, W.lang = "en", nil
for _, p in ipairs(W.printed) do assert(not p:find("decorate:"), "decorate failed: " .. p) end
print_real("addon: tutte le prove ok")
