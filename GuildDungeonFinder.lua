local ADDON_NAME = ...
GDFDB = GDFDB or {}

local LOCALE = GetLocale()

local L = {}
do
  local en = {
    ["ONLINE_ONLY"] = "Online only",
    ["WHISPER_MSG"] = "Hey! Want to run %s? We're looking for people.",
  }

  local de = {
    ["ONLINE_ONLY"] = "Nur online",
    ["WHISPER_MSG"] = "Hey! Lust auf %s? Wir suchen Leute.",
  }

  local src = en
  if LOCALE == "deDE" then src = de end

  setmetatable(L, { __index = src })
end


local function RequestGuildRoster()
  if not IsInGuild() then return end
  if C_GuildInfo and C_GuildInfo.GuildRoster then
    C_GuildInfo.GuildRoster()
  else
    GuildRoster()
  end
end

-- Dungeon level ranges
local DUNGEONS = {
  { key="RFC",  name="Ragefire Chasm (RFC)",              min=13, max=18 },
  { key="WC",   name="Wailing Caverns (WC)",              min=15, max=25 },
  { key="DM",   name="Deadmines (DM)",                    min=18, max=23 },
  { key="SFK",  name="Shadowfang Keep (SFK)",             min=22, max=30 },
  { key="STOCK",name="The Stockade",                      min=22, max=30 },
  { key="BFD",  name="Blackfathom Deeps (BFD)",           min=24, max=32 },
  { key="GNOM", name="Gnomeregan",                        min=29, max=38 },
  { key="RFK",  name="Razorfen Kraul (RFK)",              min=30, max=40 },
  { key="SMGY", name="Scarlet Monastery: Graveyard",      min=29, max=38 },
  { key="SMLIB",name="Scarlet Monastery: Library",        min=34, max=44 },
  { key="SMARM",name="Scarlet Monastery: Armory",         min=37, max=47 },
  { key="SMCAT",name="Scarlet Monastery: Cathedral",      min=40, max=50 },
  { key="RFD",  name="Razorfen Downs (RFD)",              min=40, max=50 },
  { key="ULDA", name="Uldaman",                           min=42, max=52 },
  { key="ZF",   name="Zul'Farrak (ZF)",                   min=44, max=54 },
  { key="MARA", name="Maraudon",                          min=46, max=55 },
  { key="ST",   name="Sunken Temple (ST)",                min=50, max=60 },
  { key="BRD",  name="Blackrock Depths (BRD)",            min=52, max=60 },
  { key="LBRS", name="Lower Blackrock Spire (LBRS)",      min=55, max=60 },
  { key="DME",  name="Dire Maul: East",                   min=55, max=60 },
  { key="DMW",  name="Dire Maul: West",                   min=56, max=60 },
  { key="DMN",  name="Dire Maul: North",                  min=57, max=60 },
  { key="STRAT",name="Stratholme",                        min=58, max=60 },
  { key="SCH",  name="Scholomance",                       min=58, max=60 },
  { key="UBRS", name="Upper Blackrock Spire (UBRS)",      min=58, max=60 },
}

local CLASS_ROLES = {
  WARRIOR = { tank=true, heal=false, dd=true },
  PALADIN = { tank=true, heal=true,  dd=true },
  DRUID   = { tank=true, heal=true,  dd=true },
  PRIEST  = { tank=false,heal=true,  dd=true },
  SHAMAN  = { tank=false,heal=true,  dd=true },
  MAGE    = { tank=false,heal=false, dd=true },
  ROGUE   = { tank=false,heal=false, dd=true },
  HUNTER  = { tank=false,heal=false, dd=true },
  WARLOCK = { tank=false,heal=false, dd=true },
}


local function GetUnitRole(classFile, note)

  local r = CLASS_ROLES[classFile]
  if not r then return "dd" end

  -- Pick a "best guess" 
  if r.heal and not r.tank and not r.dd then return "heal" end
  if r.tank and not r.heal and not r.dd then return "tank" end
  if r.heal then return "heal" end
  if r.tank then return "tank" end
  return "dd"
end

-- ===== UI =====

local f = CreateFrame("Frame", "GDFFrame", UIParent, "BasicFrameTemplateWithInset")
f:SetSize(520, 560)
f:SetPoint("CENTER")
f:Hide()
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", f.StopMovingOrSizing)

f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
f.title:SetPoint("LEFT", f.TitleBg, "LEFT", 10, 0)
f.title:SetText("GuildDungeonFinder")

-- Slash command
SLASH_GUILDUNGEONFINDER1 = "/gdf"
SlashCmdList["GUILDUNGEONFINDER"] = function()
  if f:IsShown() then f:Hide() else f:Show() RequestGuildRoster() end
end

-- Dungeon dropdown
local dd = CreateFrame("Frame", "GDFDungeonDropDown", f, "UIDropDownMenuTemplate")
dd:SetPoint("TOPLEFT", f, "TOPLEFT", -10, -40)

local selectedDungeon = DUNGEONS[1]
local minLevel, maxLevel = selectedDungeon.min, selectedDungeon.max

local function UpdateLevelText()
  f.levelText:SetText(("Levelrange: %d – %d"):format(minLevel, maxLevel))
end

local function SetDungeon(d)
  selectedDungeon = d
  minLevel, maxLevel = d.min, d.max
  UIDropDownMenu_SetText(dd, d.name)
  UpdateLevelText()
  f:UpdateList()
end

UIDropDownMenu_Initialize(dd, function(self, level)
  local info = UIDropDownMenu_CreateInfo()
  for _, d in ipairs(DUNGEONS) do
    info.text = d.name
    info.func = function() SetDungeon(d) end
    UIDropDownMenu_AddButton(info, level)
  end
end)
UIDropDownMenu_SetWidth(dd, 360)
UIDropDownMenu_SetText(dd, selectedDungeon.name)

-- Level text
f.levelText = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
f.levelText:SetPoint("TOPLEFT", dd, "BOTTOMLEFT", 20, -10)
UpdateLevelText()

-- Filters: roles
local roleTank = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
roleTank:SetPoint("TOPLEFT", f.levelText, "BOTTOMLEFT", 0, -10)
roleTank.text:SetText("Tank")
roleTank:SetChecked(true)

local roleHeal = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
roleHeal:SetPoint("LEFT", roleTank, "RIGHT", 120, 0)
roleHeal.text:SetText("Heal")
roleHeal:SetChecked(true)

local roleDD = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
roleDD:SetPoint("LEFT", roleHeal, "RIGHT", 120, 0)
roleDD.text:SetText("DD")
roleDD:SetChecked(true)

local onlineOnly = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
onlineOnly:SetPoint("TOPLEFT", roleTank, "BOTTOMLEFT", 0, -6)
onlineOnly.text:SetText(L["ONLINE_ONLY"])
onlineOnly:SetChecked(true)

-- Refresh button
local refresh = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
refresh:SetSize(90, 22)
refresh:SetPoint("LEFT", onlineOnly, "RIGHT", 260, 0)
refresh:SetText("Refresh")
refresh:SetScript("OnClick", function()
  RequestGuildRoster()
end)

-- Scroll area
local scrollFrame = CreateFrame("ScrollFrame", "GDFScrollFrame", f, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -180)
scrollFrame:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -30, 16)

-- Hintergrund für den scrollbaren Bereich
local scrollBG = CreateFrame("Frame", nil, f, "InsetFrameTemplate3")
scrollBG:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", -6, 6)
scrollBG:SetPoint("BOTTOMRIGHT", scrollFrame, "BOTTOMRIGHT", 6, -6)
scrollBG:SetFrameLevel(scrollFrame:GetFrameLevel() - 1)

local content = CreateFrame("Frame", nil, scrollFrame)
content:SetSize(1, 1)
scrollFrame:SetScrollChild(content)

local rows = {}
local function GetOrCreateRow(i)
  if rows[i] then return rows[i] end

  local row = CreateFrame("Frame", nil, content)
  row:SetSize(460, 24)
  if i == 1 then
    row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
  else
    row:SetPoint("TOPLEFT", rows[i-1], "BOTTOMLEFT", 0, -4)
  end

  row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  row.name:SetPoint("LEFT", row, "LEFT", 0, 0)

  row.info = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  row.info:SetPoint("LEFT", row, "LEFT", 210, 0)

  row.whisper = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
  row.whisper:SetSize(80, 20)
  row.whisper:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  row.whisper:SetText("Whisper")

  rows[i] = row
  return row
end

-- Build filtered list from guild roster
local function BuildMatches()
  local matches = {}

  if not IsInGuild() then return matches end

  local n = GetNumGuildMembers()
  for idx = 1, n do
    local name, _, _, level, class, zone, note, _, online, _, classFile = GetGuildRosterInfo(idx)
    -- name may include realm
    if name and level and classFile then
      if level >= minLevel and level <= maxLevel then
        if (not onlineOnly:GetChecked()) or online then
          local roles = CLASS_ROLES[classFile] or {}
          local ok =
            (roleTank:GetChecked() and roles.tank) or
            (roleHeal:GetChecked() and roles.heal) or
            (roleDD:GetChecked()   and roles.dd)

          if ok then
            table.insert(matches, {
              name = name,
              level = level,
              class = class,
              classFile = classFile,
              zone = zone or "",
              online = online and true or false,
              note = note or "",
              roleLabel = GetUnitRole(classFile, note),
            })
          end
        end
      end
    end
  end

  table.sort(matches, function(a,b)
    if a.online ~= b.online then return a.online end
    if a.level ~= b.level then return a.level > b.level end
    return a.name < b.name
  end)

  return matches
end

function f:UpdateList()
  local matches = BuildMatches()

  -- Resize content height
  local totalHeight = (#matches * 28)
  if totalHeight < 1 then totalHeight = 1 end
  content:SetHeight(totalHeight)

  -- Populate rows
  for i = 1, math.max(#matches, #rows) do
    local row = GetOrCreateRow(i)
    local m = matches[i]
    if m then
      row:Show()
      local status = m.online and "|cff00ff00online|r" or "|cffff0000offline|r"
      row.name:SetText(("%s (Lv %d)"):format(m.name, m.level))
      row.info:SetText(("%s • %s • %s"):format(m.class, m.roleLabel, status))

      row.whisper:SetScript("OnClick", function()
        local msg = (L["WHISPER_MSG"]):format(selectedDungeon.name)
        SendChatMessage(msg, "WHISPER", nil, m.name)
      end)
    else
      row:Hide()
    end
  end
end

-- Update list when filters change
local function HookRebuild(cb)
  cb:SetScript("OnClick", function() f:UpdateList() end)
end
HookRebuild(roleTank)
HookRebuild(roleHeal)
HookRebuild(roleDD)
HookRebuild(onlineOnly)

-- Events
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("GUILD_ROSTER_UPDATE")
f:SetScript("OnEvent", function(self, event, ...)
  if event == "PLAYER_LOGIN" then
    SetDungeon(selectedDungeon)
  elseif event == "GUILD_ROSTER_UPDATE" then
    if f:IsShown() then
      f:UpdateList()
    end
  end
end)

