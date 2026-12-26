local _, RM = ...
local events = CreateFrame("Frame")
local demo, ticking, scanning

function RM.refresh()
    if RM.hasDrops() and RM.raid and RM.raid.demo then RM.raid = nil end
    if RM.hasDrops() or (RM.raid and not RM.raid.demo) then
        demo = nil
        if not ticking then
            ticking = true
            C_Timer.After(1, function()
                ticking = false
                local hovered = RM.isHovered()
                RM.tick(hovered)
                RM.tickRaid(hovered)
                RM.refresh()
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
        RM.refresh()
    end)
end

for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "START_LOOT_ROLL", "INSPECT_READY",
    "LOOT_HISTORY_CLEAR_HISTORY", "LOOT_HISTORY_UPDATE_ENCOUNTER", "LOOT_HISTORY_UPDATE_DROP",
    "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_SYSTEM",
    "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "GROUP_ROSTER_UPDATE", "GROUP_LEFT",
}) do
    events:RegisterEvent(event)
end

events:SetScript("OnEvent", function(_, event, first, second)
    if event == "PLAYER_LOGIN" then
        RollMonitorDB = type(RollMonitorDB) == "table" and RollMonitorDB or {}
    elseif event:sub(1, 9) == "CHAT_MSG_" then
        if RM.raidChat(event, first) then RM.refresh() end
    elseif event == "GROUP_ROSTER_UPDATE" or event == "GROUP_LEFT" then
        if RM.raid and not RM.raid.demo and (event == "GROUP_LEFT" or not IsInRaid()) then
            RM.raid = nil
            RM.refresh()
        end
    elseif event == "INSPECT_READY" then
        RM.inspectReady(first)
    elseif event == "PLAYER_ENTERING_WORLD" or event == "START_LOOT_ROLL" then
        scanSoon()
    elseif event == "LOOT_HISTORY_CLEAR_HISTORY" then
        RM.clear()
        RM.refresh()
    elseif event == "LOOT_HISTORY_UPDATE_ENCOUNTER" then
        RM.loadEncounter(first)
        RM.refresh()
    elseif event == "LOOT_HISTORY_UPDATE_DROP" then
        RM.loadDrop(first, second)
        RM.refresh()
    end
end)

local function exampleLink()
    return RM.read(GetInventoryItemLink("player", 11)) or RM.read(GetInventoryItemLink("player", 5))
        or "|cff0070dd|Hitem:2933|h[Testring]|h|r"
end

local function example()
    local _, class = UnitClass("player")
    return { {
        key = "test", link = exampleLink(),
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
    if msg == "test" or msg == "raidtest" then
        if RM.hasDrops() or (RM.raid and not RM.raid.demo) then
            print("RollMonitor kann während echter Würfe keine Vorschau anzeigen.")
            return
        end
        local close = (msg == "test" and demo) or (msg == "raidtest" and RM.raid)
        demo, RM.raid = nil, nil
        if not close then
            if msg == "test" then demo = example() else RM.raidExample(exampleLink()) end
        end
        RM.refresh()
    elseif msg == "reset" then
        RollMonitorDB.x, RollMonitorDB.y = nil, nil
        RM.position()
        print("RollMonitor dockt beim nächsten Wurf wieder an Spoots Loots an.")
    else
        print("RollMonitor · /rollmonitor test für Gruppenbeute · /rollmonitor raidtest für Raidwürfe")
        print("/rollmonitor reset für die Standardposition")
    end
end
