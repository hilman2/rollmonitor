local client = dofile("tests/client.lua")
local passed = 0

local function test(name, fn)
    local ok, err = pcall(fn, client())
    if not ok then error(name .. " — " .. tostring(err), 0) end
    print("ok  " .. name)
    passed = passed + 1
end

local function has(text, part)
    assert(text:find(part, 1, true), ("Expected '%s' in '%s'"):format(part, text))
end

local function drop(id)
    return {
        itemHyperlink = "[Ring]", lootListKey = id, startTime = 0, duration = 60000,
        rollInfos = {
            { playerGUID = "B", playerName = "Ben", state = 3 },
            { playerGUID = "A", playerName = "Ada", state = 0 },
            { playerGUID = "me", playerName = "Tank", state = 4 },
        },
    }
end

local function start(c)
    local item = drop(1)
    c.encounters[0] = { item }
    c.itemTypes["[Ring]"] = "INVTYPE_FINGER"
    c.gear.A = { [11] = "Ruby", [12] = "Emerald" }
    c.gear.B = { [11] = "Pearl", [12] = "Opal" }
    c.event("LOOT_HISTORY_UPDATE_ENCOUNTER", 0)
    return item
end

test("Votes appear before our own choice, without moving rows or interrupting inspect", function(c)
    local item = start(c)
    has(c.row(1).right.text, "1 offen")
    has(c.row(2).left.text, "Ada")
    has(c.row(2).right.text, "Bedarf")
    has(c.row(3).right.text, "Gier")
    has(c.row(4).right.text, "Offen")
    c.row(2):fire("OnEnter")
    c.step(0.25)
    assert(c.calls[1] == "party1")
    local votes = item.rollInfos
    votes[1].state = 5
    votes[1], votes[2] = votes[2], votes[1]
    c.event("LOOT_HISTORY_UPDATE_DROP", 0, 1)
    has(c.row(2).left.text, "Ada")
    has(c.row(3).right.text, "Passen")
    c.event("INSPECT_READY", "B")
    c.step(0.3)
    has(c.tip(), "abgefragt")
    c.event("INSPECT_READY", "A")
    c.gear.A = nil
    c.step(0.3)
    has(c.tip(), "Ring 1")
    has(c.tip(), "Ruby")
    has(c.tip(), "Ring 2")
    has(c.tip(), "Emerald")
    has(c.tip(), "iLvl 42")
    assert(c.cleared == 1)
    c.row(2):fire("OnLeave")
    assert(c.tip() == "")
end)

test("Rapid hover changes ignore late replies, throttle requests and skip greed", function(c)
    local item = start(c)
    c.row(3):fire("OnEnter")
    c.step(0.3)
    c.row(3):fire("OnLeave")
    assert(#c.calls == 0)
    item.rollInfos[1].state = 1
    c.event("LOOT_HISTORY_UPDATE_DROP", 0, 1)
    c.row(2):fire("OnEnter")
    c.step(0.2)
    c.row(2):fire("OnLeave")
    c.row(3):fire("OnEnter")
    c.event("INSPECT_READY", "A")
    c.step(1)
    assert(#c.calls == 1 and not c.tip():find("Ruby"))
    c.step(1.3)
    assert(#c.calls == 2 and c.calls[2] == "party2")
    c.event("INSPECT_READY", "B")
    c.step(0.3)
    has(c.tip(), "Pearl")
    assert(not c.tip():find("Ruby"))
end)

test("Slot reuse during an inspection never identifies the replacement by name", function(c)
    local item = start(c)
    item.rollInfos[1].playerName = "Ada"
    c.event("LOOT_HISTORY_UPDATE_DROP", 0, 1)
    c.row(2):fire("OnEnter")
    c.step(0.2)
    c.roster.party1 = "B"
    c.event("INSPECT_READY", "A")
    c.step(0.3)
    has(c.tip(), "nicht in der Gruppe")
    assert(not c.tip():find("Pearl"))
end)

test("A raid member can change roster index while we wait", function(c)
    start(c)
    c.raid = true
    c.roster.raid5 = "A"
    c.row(2):fire("OnEnter")
    c.step(0.2)
    assert(c.calls[1] == "raid5")
    c.roster.raid5, c.roster.raid9 = "B", "A"
    c.event("INSPECT_READY", "A")
    c.step(0.3)
    has(c.tip(), "Ruby")
end)

test("A real inspect window or another addon's request keeps control", function(c)
    start(c)
    c.api.InspectFrame = c.api.CreateFrame("Frame")
    c.row(2):fire("OnEnter")
    c.step(0.3)
    assert(#c.calls == 0)
    c.api.InspectFrame:Hide()
    c.row(2):fire("OnLeave")
    c.row(2):fire("OnEnter")
    c.step(0.3)
    c.loading, c.gear.A[12] = 12, nil
    c.event("INSPECT_READY", "A")
    c.api.NotifyInspect("party2")
    c.step(0.3)
    has(c.tip(), "andere Inspektion")
    assert(c.cleared == 0)
end)

test("Combat delays inspection and range prevents it", function(c)
    start(c)
    c.combat = true
    c.row(2):fire("OnEnter")
    c.step(1.1)
    has(c.tip(), "nach dem Kampf")
    c.combat, c.far = false, true
    c.step(0.3)
    has(c.tip(), "außer Reichweite")
    assert(#c.calls == 0)
end)

test("No reply times out and releases the inspection", function(c)
    start(c)
    c.row(2):fire("OnEnter")
    c.step(5)
    has(c.tip(), "Keine Antwort")
    assert(#c.calls == 1 and c.cleared == 1)
end)

test("A cleared roll cancels the hover before a late answer arrives", function(c)
    start(c)
    c.row(2):fire("OnEnter")
    c.step(0.3)
    c.event("LOOT_HISTORY_CLEAR_HISTORY")
    c.event("INSPECT_READY", "A")
    c.step(1)
    assert(c.tip() == "" and c.cleared == 1)
    assert(not c.api.RollMonitorFrame:IsShown())
end)

test("A quick pass over a name never starts an inspect", function(c)
    start(c)
    c.row(2):fire("OnEnter")
    c.step(0.05)
    c.row(2):fire("OnLeave")
    c.step(0.4)
    assert(#c.calls == 0 and c.tip() == "")
end)

test("A missing item link is distinguished from a confirmed item", function(c)
    start(c)
    c.gear.A[12] = nil
    c.row(2):fire("OnEnter")
    c.step(0.3)
    c.event("INSPECT_READY", "A")
    has(c.tip(), "Ruby")
    has(c.tip(), "Kein Gegenstand gemeldet")
end)

test("Delayed item links do not look like empty slots", function(c)
    start(c)
    c.gear.A[12], c.loading = nil, 12
    c.row(2):fire("OnEnter")
    c.step(0.3)
    c.event("INSPECT_READY", "A")
    c.step(0.3)
    assert(c.requestedID == 123)
    c.gear.A[12], c.loading = "Jade", nil
    c.step(0.3)
    has(c.tip(), "Jade")
end)

test("All relevant slots, both hands and two-handed blockers are handled", function(c)
    local cases = {
        INVTYPE_SHOULDER = "3", INVTYPE_ROBE = "5", INVTYPE_CLOAK = "15", INVTYPE_RANGEDRIGHT = "18",
        INVTYPE_SHIELD = "17", INVTYPE_HOLDABLE = "17", INVTYPE_WEAPONOFFHAND = "17",
        INVTYPE_WEAPONMAINHAND = "16", INVTYPE_WEAPON = "16,17", INVTYPE_2HWEAPON = "16,17",
        INVTYPE_TRINKET = "13,14", INVTYPE_FINGER = "11,12",
    }
    c.gear.me = {}
    for i = 1, 19 do c.gear.me[i] = tostring(i) end
    local result
    local function collect(_, items)
        if not items then return end
        local links = {}
        for _, piece in ipairs(items) do links[#links + 1] = piece.link end
        result = table.concat(links, ",")
    end
    for kind, expected in pairs(cases) do
        result = nil
        c.itemTypes.drop = kind
        c.rm.inspect("me", "drop", collect)
        c.step(0.3)
        assert(result == expected, kind .. " showed " .. tostring(result))
    end
    c.itemTypes["16"], c.itemTypes.drop = "INVTYPE_2HWEAPON", "INVTYPE_SHIELD"
    c.rm.inspect("me", "drop", collect)
    c.step(0.3)
    assert(result == "16")
    assert(#c.calls == 0)
end)

test("Non-equipment and unreadable values never trigger an inspect", function(c)
    local item = start(c)
    c.itemTypes["[Ring]"] = ""
    c.row(2):fire("OnEnter")
    has(c.tip(), "keinen vergleichbaren")
    item.rollInfos[2].playerGUID = c.secret
    item.rollInfos[1].state = c.secret
    item.rollInfos[2].roll = c.secret
    c.itemTypes["[Ring]"] = "INVTYPE_FINGER"
    c.event("LOOT_HISTORY_UPDATE_DROP", 0, 1)
    c.step(0.3)
    has(c.row(3).right.text, "Unbekannt")
    has(c.tip(), "nicht erkennbar")
    assert(#c.calls == 0)
end)

test("Identical loot across encounters stays separate and old results stay hidden", function(c)
    local first, second, old, boss = drop(1), drop(2), drop(3), drop(1)
    old.allPassed = true
    second.rollInfos[2].state = 5
    boss.rollInfos[2].state = 3
    c.encounters[0] = { first, second, old }
    c.encounters[42] = { boss }
    c.event("PLAYER_ENTERING_WORLD")
    c.step(0.3)
    assert(#c.rm.drops() == 3)
    has(c.row(2).right.text, "Bedarf")
    has(c.row(6).right.text, "Passen")
    has(c.row(10).right.text, "Gier")
    c.hovering = true
    first.winner = first.rollInfos[2]
    first.winner.roll = 97
    c.event("LOOT_HISTORY_UPDATE_DROP", 0, 1)
    has(c.row(2).right.text, "97")
    has(c.row(2).left.text, "ReadyCheck-Ready")
    c.hovering = false
    c.step(1.1)
    has(c.row(2).right.text, "Passen")
    has(c.row(10).right.text, "97")
    c.hovering = true
    c.step(16)
    assert(#c.rm.drops() == 3)
    c.hovering = false
    c.step(1.1)
    assert(#c.rm.drops() == 2)
    c.event("LOOT_HISTORY_CLEAR_HISTORY")
    assert(not c.api.RollMonitorFrame:IsShown())
end)

test("Missing update events recover and expired rolls disappear", function(c)
    local item = start(c)
    item.rollInfos[1].state = 5
    c.step(1.1)
    has(c.row(3).right.text, "Passen")
    c.step(76)
    assert(not c.api.RollMonitorFrame:IsShown())
    c.event("START_LOOT_ROLL")
    c.step(0.3)
    assert(not c.rm.hasDrops())
end)

test("A removed drop cannot leave a permanent window", function(c)
    start(c)
    c.encounters = {}
    c.step(82)
    assert(not c.api.RollMonitorFrame:IsShown())
end)

test("Demo, drag, reset, docking and takeover by a real drop", function(c)
    local api = c.api
    api.SpootsLootsFrame = api.CreateFrame("Frame")
    api.SpootsLootsFrame.right = 1210
    api.print = function() end
    c.gear.me = { [11] = "Silver band", [12] = "Gold band" }
    c.itemTypes["Silver band"] = "INVTYPE_FINGER"
    api.SlashCmdList.ROLLMONITOR("test")
    local frame = api.RollMonitorFrame
    assert(frame.point[1] == "TOPRIGHT" and frame.point[2] == api.SpootsLootsFrame)
    has(c.row(2).left.text, "Tank")
    c.row(2):fire("OnEnter")
    c.step(0.3)
    has(c.tip(), "Gold band")
    assert(#c.calls == 0)
    c.row(2):fire("OnLeave")
    frame.children[1]:fire("OnDragStart")
    frame.children[1]:fire("OnDragStop")
    assert(api.RollMonitorDB.x == 300 and api.RollMonitorDB.y == 400)
    api.SpootsLootsFrame.right = 500
    api.SlashCmdList.ROLLMONITOR("reset")
    assert(frame.point[1] == "TOPLEFT" and frame.point[2] == api.SpootsLootsFrame)
    api.SlashCmdList.ROLLMONITOR("test")
    assert(not frame:IsShown())
    api.SlashCmdList.ROLLMONITOR("test")
    start(c)
    has(c.row(2).left.text, "Ada")
    c.event("LOOT_HISTORY_CLEAR_HISTORY")
    assert(not frame:IsShown())
end)

assert(loadfile("tests/raid.lua"))(test, has)

print(("%d tests passed"):format(passed))
