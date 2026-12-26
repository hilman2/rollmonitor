local _, RM = ...
local read = RM.read
local WIDTH, ROW, HEADER = 320, 19, 27
local window, content, scroll, hint
local rows = {}
local choices = {
    need = "|A:lootroll-icon-need:14:14|a |cff69ed9aBedarf|r",
    greed = "|A:lootroll-icon-greed:14:14|a |cffffd259Gier|r",
    transmog = "|cffffd259Transmog|r",
    pass = "|A:lootroll-icon-pass:14:14|a |cffa4aab2Passen|r",
    waiting = "|cffb2bed1Offen|r",
    unknown = "|cffb2bed1Unbekannt|r",
}

local function label(parent, font, side, offset, width)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint(side, parent, side, offset, 0)
    text:SetJustifyH(side)
    text:SetWidth(width)
    text:SetWordWrap(false)
    return text
end

local function itemLine(link)
    local level = read(C_Item.GetDetailedItemLevelInfo(link))
    local _, _, _, _, icon = C_Item.GetItemInfoInstant(link)
    local image = read(icon) and ("|T" .. icon .. ":16:16|t ") or ""
    local value = level and level > 0 and ("iLvl " .. level) or ""
    GameTooltip:AddDoubleLine(image .. link, value, 1, 1, 1, 1, 0.82, 0.35)
end

local function anchor(row)
    if row:GetCenter() > UIParent:GetWidth() / 2 then return "ANCHOR_LEFT" end
    return "ANCHOR_RIGHT"
end

local hovered
local function leave(row)
    if hovered ~= row then return end
    hovered = nil
    RM.stopInspect()
    if GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

local function enter(row)
    if hovered then leave(hovered) end
    hovered = row
    if not row.player then
        GameTooltip:SetOwner(row, anchor(row))
        GameTooltip:SetHyperlink(row.link)
        return
    end
    local player = row.player
    if player.choice ~= "need" then return end
    RM.inspect(player.guid, row.link, function(message, items)
        if hovered ~= row then return end
        GameTooltip:SetOwner(row, anchor(row))
        GameTooltip:SetText(player.name .. "   |cff69ed9aBedarf|r", 1, 1, 1)
        GameTooltip:AddLine("Beute", 0.7, 0.77, 0.85)
        itemLine(row.link)
        GameTooltip:AddLine(" ")
        if message then
            GameTooltip:AddLine(message, 1, 0.82, 0.35, true)
        else
            for _, item in ipairs(items) do
                GameTooltip:AddLine("Angelegt · " .. item.label, 0.7, 0.77, 0.85)
                if item.link then
                    itemLine(item.link)
                elseif item.id then
                    GameTooltip:AddLine("Gegenstand " .. item.id .. " · Details nicht verfügbar", 1, 0.82, 0.35)
                else
                    GameTooltip:AddLine("Kein Gegenstand gemeldet", 0.7, 0.7, 0.7)
                end
            end
        end
        GameTooltip:Show()
    end)
end

local function makeRow()
    local row = CreateFrame("Frame", nil, content)
    row:EnableMouse(true)
    row:SetScript("OnEnter", enter)
    row:SetScript("OnLeave", leave)
    row:SetScript("OnHide", leave)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.left = label(row, "GameFontHighlight", "LEFT", 7, 173)
    row.right = label(row, "GameFontHighlightSmall", "RIGHT", -7, 96)
    return row
end

local function fillHeader(row, drop)
    local _, _, _, _, icon = C_Item.GetItemInfoInstant(drop.link)
    row.left:SetText(("|T%s:19:19|t "):format(read(icon) or 134400) .. drop.link)
    row.left:SetTextColor(1, 1, 1)
    row.bg:SetColorTexture(0.13, 0.19, 0.25, 0.95)
    local count = 0
    for _, player in ipairs(drop.players) do
        if player.choice == "waiting" then count = count + 1 end
    end
    local status = count .. " offen"
    if drop.allPassed then status = "Alle gepasst"
    elseif drop.finished then status = "Beendet"
    elseif count == 0 then status = "Auswertung" end
    row.right:SetText("|cffc0cfde" .. status .. "|r")
end

local function fillPlayer(row, player, finished, index)
    local color = RAID_CLASS_COLORS[player.class or ""]
    if color then row.left:SetTextColor(color.r, color.g, color.b)
    else row.left:SetTextColor(1, 1, 1) end
    local winner = player.won and "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t " or ""
    row.left:SetText(winner .. player.name)
    local choice = choices[player.choice]
    if finished and player.choice == "waiting" then choice = "|cffaaaaaaKeine Wahl|r" end
    row.right:SetText(choice .. (player.number and ("  " .. player.number) or ""))
    if player.choice == "need" then row.bg:SetColorTexture(0.12, 0.48, 0.29, 0.3)
    else row.bg:SetColorTexture(1, 1, 1, index % 2 * 0.035) end
end

local function bind(index, top, drop, player)
    local row = rows[index] or makeRow()
    rows[index] = row
    local previous = row.player
    local changed = row.key ~= drop.key or row.link ~= drop.link or
        (previous and previous.guid) ~= (player and player.guid) or
        (previous and previous.name) ~= (player and player.name) or
        (previous and previous.choice) ~= (player and player.choice)
    local refresh = changed and hovered == row
    if refresh then leave(row) end
    row.key, row.link, row.player = drop.key, drop.link, player
    local height = player and ROW or HEADER
    row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -top)
    row:SetSize(content:GetWidth(), height)
    if player then fillPlayer(row, player, drop.finished, index)
    else fillHeader(row, drop) end
    row:Show()
    if refresh then enter(row) end
    return top + height
end

function RM.position()
    if not window then return end
    local db = RollMonitorDB or {}
    window:ClearAllPoints()
    if type(db.x) == "number" and type(db.y) == "number" then
        window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", db.x, db.y)
    elseif SpootsLootsFrame and (not RM.raid or SpootsLootsFrame:IsShown()) then
        local right = SpootsLootsFrame:GetRight()
        local scale = SpootsLootsFrame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if right and right * scale + WIDTH + 20 <= UIParent:GetWidth() then
            window:SetPoint("TOPLEFT", SpootsLootsFrame, "TOPRIGHT", 12, 0)
        else
            window:SetPoint("TOPRIGHT", SpootsLootsFrame, "TOPLEFT", -12, 0)
        end
    else
        window:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -45, -160)
    end
end

local function createWindow()
    window = CreateFrame("Frame", "RollMonitorFrame", UIParent, "BackdropTemplate")
    window:SetSize(WIDTH, 100)
    window:SetFrameStrata("MEDIUM")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
    })
    window:SetBackdropColor(0.035, 0.048, 0.067, 0.96)
    window:SetBackdropBorderColor(0.28, 0.35, 0.4, 1)

    local title = CreateFrame("Frame", nil, window)
    title:SetSize(WIDTH, 26)
    title:SetPoint("TOPLEFT")
    title:EnableMouse(true)
    title:RegisterForDrag("LeftButton")
    title:SetScript("OnDragStart", function()
        window.moving = true
        window:StartMoving()
    end)
    title:SetScript("OnDragStop", function()
        window:StopMovingOrSizing()
        window.moving = false
        RollMonitorDB.x, RollMonitorDB.y = window:GetLeft(), window:GetTop()
        RM.position()
    end)
    label(title, "GameFontNormal", "LEFT", 10, 110):SetText("RollMonitor")
    hint = label(title, "GameFontHighlightSmall", "RIGHT", -10, 190)
    hint:SetTextColor(0.7, 0.77, 0.85)

    scroll = CreateFrame("ScrollFrame", "RollMonitorScroll", window, "UIPanelScrollFrameTemplate")
    scroll.scrollBarHideable = true
    scroll:SetPoint("TOPLEFT", window, "TOPLEFT", 5, -26)
    scroll:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -26, 5)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - 31, 1)
    scroll:SetScrollChild(content)
end

function RM.isHovered()
    return window and window:IsShown() and (window.moving or window:IsMouseOver())
end

function RM.draw(drops, demo)
    if #drops == 0 and not RM.raid then
        if hovered then leave(hovered) end
        if window then
            RM.drawRaid(window, WIDTH - 10)
            window:Hide()
        end
        return
    end
    if not window then createWindow() end
    local raidHeight, raidHint = RM.drawRaid(window, WIDTH - 10)
    if raidHeight > 0 and #drops > 0 then raidHeight = raidHeight + 4 end
    scroll:SetShown(#drops > 0)
    scroll:SetPoint("TOPLEFT", window, "TOPLEFT", 5, -26 - (#drops > 0 and raidHeight or 0))
    local index, height = 0, 0
    for _, drop in ipairs(drops) do
        index = index + 1
        height = bind(index, height, drop)
        for _, player in ipairs(drop.players) do
            index = index + 1
            height = bind(index, height, drop, player)
        end
        height = height + 4
    end
    for i = index + 1, #rows do rows[i]:Hide() end
    hint:SetText(raidHint or (demo and "Test  ·  /rollmonitor test" or "Maus auf Bedarf für Ausrüstung"))
    content:SetHeight(math.max(height, 1))
    window:SetHeight(math.min(raidHeight + height + 31, UIParent:GetHeight() * 0.55, 460))
    if not window.moving then RM.position() end
    if not window:IsShown() then scroll:SetVerticalScroll(0) end
    window:Show()
end
