local _, RM = ...
local ROW, HEADER, PAGE = 20, 32, 5
local panel

local function label(parent, font, align, x, width)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint("LEFT", parent, "LEFT", x, 0)
    text:SetWidth(width)
    text:SetWordWrap(false)
    text:SetJustifyH(align)
    return text
end

local function background(frame)
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    return bg
end

local function button(parent, text, x, width, click)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetPoint("LEFT", parent, "LEFT", x, 0)
    b:SetSize(width, 24)
    b:SetText(text)
    b:SetScript("OnClick", click)
    return b
end

local function tooltip(box)
    local side = box:GetCenter() > UIParent:GetWidth() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
    GameTooltip:SetOwner(box, side)
    GameTooltip:SetHyperlink(RM.raid.link)
end

local function hideTooltip(box)
    if GameTooltip:IsOwned(box) then GameTooltip:Hide() end
end

local function stepPage(step)
    local round = RM.raid
    if not round then return end
    round.page = math.max(1, math.min(round.page + step, math.ceil((#round.players - 1) / PAGE)))
    RM.refresh()
end

local function createPanel(parent, width)
    panel = CreateFrame("Frame", "RollMonitorRaid", parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", 5, -26)
    local header = CreateFrame("Frame", nil, panel)
    header:SetSize(width, HEADER)
    header:SetPoint("TOPLEFT")
    background(header):SetColorTexture(0.13, 0.19, 0.25, 0.95)

    local box = CreateFrame("Frame", nil, header)
    box:SetPoint("LEFT")
    box:SetSize(width - 115, HEADER)
    box:EnableMouse(true)
    box:SetScript("OnEnter", tooltip)
    box:SetScript("OnLeave", hideTooltip)
    box:SetScript("OnHide", hideTooltip)
    panel.box = box
    panel.item = label(box, "GameFontHighlight", "LEFT", 6, width - 122)
    panel.mine = label(header, "GameFontHighlight", "CENTER", width - 114, 84)
    panel.mine:SetTextColor(0.4, 0.91, 1)
    panel.roll = button(header, "Würfeln", width - 114, 84, function(self)
        local round = self.pressed
        self.pressed = nil
        if RM.rollRaid(round) then RM.refresh() end
    end)
    -- If another item arrives between mouse down and mouse up, the click is stale.
    panel.roll:SetScript("OnMouseDown", function(self) self.pressed = RM.raid end)
    panel.close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
    panel.close:SetPoint("RIGHT", header, "RIGHT", 1, 0)
    panel.close:SetScript("OnClick", function()
        RM.raid = nil
        RM.refresh()
    end)

    panel.rows = {}
    for i = 1, PAGE + 1 do
        local row = CreateFrame("Frame", nil, panel)
        row:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -HEADER - (i - 1) * ROW)
        row:SetSize(width, ROW)
        row.bg = background(row)
        row.place = label(row, "GameFontHighlightSmall", "RIGHT", 2, 22)
        row.place:SetTextColor(0.65, 0.73, 0.81)
        row.name = label(row, "GameFontHighlight", "LEFT", 31, width - 164)
        row.label = label(row, "GameFontHighlightSmall", "RIGHT", width - 132, 82)
        row.score = label(row, "GameFontHighlight", "RIGHT", width - 48, 39)
        panel.rows[i] = row
    end
    panel.pager = CreateFrame("Frame", nil, panel)
    panel.pager:SetPoint("BOTTOMLEFT")
    panel.pager:SetSize(width, 28)
    panel.page = label(panel.pager, "GameFontHighlightSmall", "CENTER", 48, width - 96)
    panel.prev = button(panel.pager, "<", 3, 42, function() stepPage(-1) end)
    panel.next = button(panel.pager, ">", width - 45, 42, function() stepPage(1) end)
end

local function fillRow(row, player, rank, top, tie)
    local color = RAID_CLASS_COLORS[player.class or ""]
    local first = player.number == top
    local tag = ""
    if first then
        tag = tie and "Gleichstand" or "Höchstwurf"
        row.bg:SetColorTexture(0.95, 0.59, 0.07, 0.23)
        row.label:SetTextColor(1, 0.8, 0.26)
        row.score:SetTextColor(1, 0.83, 0.3)
    elseif player.mine then
        tag = "Du"
        row.bg:SetColorTexture(0.1, 0.7, 0.98, 0.24)
        row.label:SetTextColor(0.4, 0.91, 1)
        row.score:SetTextColor(0.4, 0.91, 1)
    else
        row.bg:SetColorTexture(1, 1, 1, rank % 2 * 0.04)
        row.score:SetTextColor(1, 1, 1)
    end
    if player.mine then row.name:SetTextColor(0.4, 0.91, 1)
    elseif first then row.name:SetTextColor(1, 0.83, 0.3)
    elseif color then row.name:SetTextColor(color.r, color.g, color.b)
    else row.name:SetTextColor(1, 1, 1) end
    row.place:SetText((first and 1 or rank) .. ".")
    row.name:SetText((first and player.mine and "Du · " or "") .. player.name)
    row.label:SetText(tag)
    row.score:SetText(tostring(player.number))
end

function RM.drawRaid(parent, width)
    local round = RM.raid
    if not round then
        if panel and panel.round then
            hideTooltip(panel.box)
            panel.round, panel.roll.pressed = nil, nil
            panel:Hide()
        end
        return 0
    end
    if not panel then createPanel(parent, width) end
    if panel.round ~= round then
        panel.round = round
        local _, _, _, _, icon = C_Item.GetItemInfoInstant(round.link)
        panel.item:SetText(("|T%s:20:20|t "):format(RM.read(icon) or 134400) .. round.link)
        if GameTooltip:IsOwned(panel.box) then tooltip(panel.box) end
    end

    panel.mine:SetShown(round.mine ~= nil)
    if round.mine then panel.mine:SetText("Du · " .. round.mine) end
    panel.roll:SetShown(not round.mine)
    panel.roll:SetEnabled(not (round.sent or round.finished or round.mine))
    local action = round.demo and "Testwurf" or "Würfeln"
    if round.finished then action = "Beendet"
    elseif round.sent then action = "Gesendet" end
    panel.roll:SetText(action)

    -- The leading score stays pinned while browsing the rest of the raid.
    local players = round.players
    local offset = (round.page - 1) * PAGE
    local pages = math.ceil((#players - 1) / PAGE)
    local tie = players[2] and players[2].number == players[1].number
    local height = HEADER
    for i, row in ipairs(panel.rows) do
        local rank = i == 1 and 1 or offset + i
        local player = players[rank]
        row:SetShown(player ~= nil)
        if player then
            fillRow(row, player, rank, players[1].number, tie)
            height = height + ROW
        end
    end
    panel.pager:SetShown(pages > 1)
    if pages > 1 then
        panel.page:SetText("Seite " .. round.page .. " / " .. pages)
        panel.prev:SetEnabled(round.page > 1)
        panel.next:SetEnabled(round.page < pages)
        height = height + 28
    end
    panel:SetSize(width, height)
    panel:Show()
    local count = #players == 1 and "1 Wurf" or (#players .. " Würfe")
    local hint = (round.finished and "Beendet" or "Raid  ·  1–100") .. "  ·  " .. count
    return height, round.demo and "Test  ·  /rollmonitor raidtest" or hint
end
