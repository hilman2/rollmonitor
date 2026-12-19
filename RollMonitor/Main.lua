local _, RM = ...
local events = CreateFrame("Frame")
local demo, ticking, scanning

local function refresh()
    if RM.hasDrops() then
        demo = nil
        if not ticking then
            ticking = true
            C_Timer.After(1, function()
                ticking = false
                RM.tick(RM.isHovered())
                refresh()
            end)
        end
    end
    RM.draw(demo or RM.drops(RM.isHovered()), demo ~= nil)
end

local function scanSoon()
    if scanning then return end
    scanning = true
    C_Timer.After(0.25, function()
        scanning = false
        RM.loadHistory()
        refresh()
    end)
end

for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "START_LOOT_ROLL", "INSPECT_READY",
    "LOOT_HISTORY_CLEAR_HISTORY", "LOOT_HISTORY_UPDATE_ENCOUNTER", "LOOT_HISTORY_UPDATE_DROP",
}) do
    events:RegisterEvent(event)
end

events:SetScript("OnEvent", function(_, event, first, second)
    if event == "PLAYER_LOGIN" then
        RollMonitorDB = type(RollMonitorDB) == "table" and RollMonitorDB or {}
    elseif event == "INSPECT_READY" then
        RM.inspectReady(first)
    elseif event == "PLAYER_ENTERING_WORLD" or event == "START_LOOT_ROLL" then
        scanSoon()
    elseif event == "LOOT_HISTORY_CLEAR_HISTORY" then
        RM.clear()
        refresh()
    elseif event == "LOOT_HISTORY_UPDATE_ENCOUNTER" then
        RM.loadEncounter(first)
        refresh()
    elseif event == "LOOT_HISTORY_UPDATE_DROP" then
        RM.loadDrop(first, second)
        refresh()
    end
end)

local function example()
    local link = RM.read(GetInventoryItemLink("player", 11)) or RM.read(GetInventoryItemLink("player", 5))
        or "|cff0070dd|Hitem:2933|h[Testring]|h|r"
    local _, class = UnitClass("player")
    return { {
        key = "test", link = link,
        players = {
            { name = UnitName("player"), guid = UnitGUID("player"), class = class, choice = "need" },
            { name = "Lina", class = "MAGE", choice = "greed" },
            { name = "Bran", class = "WARRIOR", choice = "pass" },
            { name = "Nia", class = "DRUID", choice = "waiting" },
        },
    } }
end

SLASH_ROLLMONITOR1 = "/rollmonitor"
SlashCmdList.ROLLMONITOR = function(msg)
    if msg == "test" then
        if RM.hasDrops() then
            print("RollMonitor kann während echter Würfe keine Vorschau anzeigen.")
            return
        end
        if demo then demo = nil else demo = example() end
        refresh()
    elseif msg == "reset" then
        RollMonitorDB.x, RollMonitorDB.y = nil, nil
        RM.position()
        print("RollMonitor dockt beim nächsten Wurf wieder an Spoots Loots an.")
    else
        print("RollMonitor · /rollmonitor test für die Vorschau · /rollmonitor reset für die Standardposition")
    end
end
