local test, has = ...
local ring = "|cffa335ee|Hitem:123:0:0:0:0:0:0:0:60:0|h[Ring der Macht]|h|r"
local sword = "|cnIQ4:|Hitem:456|h[Schwert]|h|r"

local function raid(c)
    c.raid = true
    c.roster.raid1, c.roster.raid2, c.roster.raid3 = "me", "A", "B"
end

local function post(c, link)
    raid(c)
    c.event("CHAT_MSG_RAID_WARNING", "MS > OS " .. (link or ring) .. " /roll")
    local panel = c.api.RollMonitorRaid
    assert(panel and panel:IsVisible(), "Raid link must open the panel before anyone rolls")
    return panel
end

local function roll(c, name, number)
    c.event("CHAT_MSG_SYSTEM", ("%s rolls %d (1-100)"):format(name, number))
end

test("A raid item opens a roll button without sending a roll", function(c)
    local panel = post(c)
    has(panel.item.text, "Ring der Macht")
    assert(#c.rolls == 0 and not panel.roll.disabled and panel.roll:IsVisible())
    panel.roll:click()
    panel.roll:fire("OnClick")
    assert(#c.rolls == 1 and c.rolls[1][1] == 1 and c.rolls[1][2] == 100)
    assert(panel.roll.disabled and #c.rm.raid.players == 0)
    roll(c, "Tank", 61)
    assert(not panel.roll:IsVisible() and panel.mine:IsVisible())
    has(panel.mine.text, "61")
end)

test("Normal chat, unrelated links, hidden values and rolls without a raid item are ignored", function(c)
    c.event("CHAT_MSG_RAID", ring)
    assert(not c.rm.raid)
    raid(c)
    c.event("CHAT_MSG_PARTY", ring)
    c.event("CHAT_MSG_LOOT", ring)
    c.event("CHAT_MSG_RAID", "who wants [Ring]?")
    c.event("CHAT_MSG_RAID_LEADER", ring .. " " .. sword)
    c.event("CHAT_MSG_RAID", c.secret)
    roll(c, "Ada", 71)
    assert(not c.rm.raid and not c.api.RollMonitorFrame)
    c.event("CHAT_MSG_RAID", ring)
    c.event("CHAT_MSG_SYSTEM", c.secret)
    c.event("CHAT_MSG_RAID", "Ben rolls 100 (1-100)")
    c.event("CHAT_MSG_SYSTEM", "Ada rolls 100 (1-100) extra")
    c.event("CHAT_MSG_SYSTEM", "Ada rolls 99 (1-99)")
    c.event("CHAT_MSG_SYSTEM", "Ada rolls 99 (0-100)")
    roll(c, "Ben", 101)
    roll(c, "Tank", 0)
    roll(c, "Outsider", 99)
    assert(#c.rm.raid.players == 0 and #c.rolls == 0)
end)

test("Only the first roll per character counts, including the player's manual /roll", function(c)
    local panel = post(c)
    roll(c, "Ben", 55)
    roll(c, "Tank", 62)
    roll(c, "Tank-Home", 99)
    roll(c, "Ben", 97)
    assert(#c.rm.raid.players == 2 and #c.rolls == 0)
    has(panel.rows[1].name.text, "Tank")
    has(panel.rows[1].score.text, "62")
    has(panel.rows[1].label.text, "Höchstwurf")
    has(panel.mine.text, "62")
    assert(not panel.roll:IsVisible())
    roll(c, "Ada", 89)
    has(panel.rows[1].name.text, "Ada")
    has(panel.rows[2].label.text, "Du")
    local highest, mine = panel.rows[1].bg.color, panel.rows[2].bg.color
    assert(highest[1] > highest[3] and mine[3] > mine[1])
    assert(#c.calls == 0)
end)

test("German roll text, escaped punctuation and named realm links work", function(c)
    c.api.RANDOM_ROLL_RESULT = "%s würfelt. Ergebnis: %d (%d-%d)"
    local panel = post(c)
    c.event("CHAT_MSG_SYSTEM", "Ada würfelt! Ergebnis: 95 (1-100)")
    c.event("CHAT_MSG_SYSTEM", "|cff69ed9a|Hplayer:Ada-Home:87:RAID|h[Ada]|h|r würfelt. Ergebnis: 76 (1-100)")
    c.event("CHAT_MSG_SYSTEM", "Tank würfelt. Ergebnis: 76 (1-100)")
    assert(#c.rm.raid.players == 2)
    has(panel.rows[1].label.text, "Gleichstand")
    has(panel.rows[2].label.text, "Gleichstand")
    has(panel.rows[2].name.text, "Du")
    has(panel.mine.text, "76")
    c.event("CHAT_MSG_SYSTEM", "Ben würfelt. Ergebnis: 100 (1-100)")
    has(panel.rows[1].name.text, "Ben")
    has(panel.rows[1].label.text, "Höchstwurf")
    assert(panel.rows[2].label.text == "" and panel.rows[3].label.text == "Du")
end)

test("Numbered locale placeholders can put the score after the range", function(c)
    c.api.RANDOM_ROLL_RESULT = "[%3$d-%4$d] %1$s + %2$d"
    local panel = post(c)
    c.event("CHAT_MSG_SYSTEM", "[1-100] Ada + 1")
    has(panel.rows[1].name.text, "Ada")
    assert(panel.rows[1].score.text == "1")
end)

test("Ambiguous names, hidden roster entries and duplicate GUIDs never take the lead", function(c)
    local panel = post(c)
    c.names.B, c.realms.B = "Ada", "Other"
    roll(c, "Ada", 100)
    roll(c, "Ada-Unknown", 99)
    roll(c, "Ada-Other", 44)
    roll(c, "Ada-Home", 30)
    c.roster.raid2, c.roster.raid3 = "B", "A"
    roll(c, "Ada-Home", 87)
    c.roster.raid4, c.names[c.secret] = c.secret, "Hidden"
    roll(c, "Hidden", 98)
    assert(#c.rm.raid.players == 2)
    has(panel.rows[1].name.text, "Ada-Other")
    has(panel.rows[1].score.text, "44")
    has(panel.rows[2].score.text, "30")
    assert(panel.roll:IsVisible())
end)

test("New posts reset the standings and a stale button press cannot roll for the new item", function(c)
    local panel = post(c)
    roll(c, "Ada", 66)
    c.event("CHAT_MSG_RAID", ring)
    assert(#c.rm.raid.players == 1)
    panel.roll:fire("OnMouseDown", "LeftButton")
    c.event("CHAT_MSG_RAID_LEADER", "Roll! " .. sword)
    panel.roll:fire("OnClick")
    has(panel.item.text, "Schwert")
    assert(#c.rm.raid.players == 0 and not panel.rows[1]:IsVisible() and #c.rolls == 0)
    panel.box:fire("OnEnter")
    has(c.tip(), "Schwert")
    roll(c, "Tank", 4)
    c.step(3)
    c.event("CHAT_MSG_INSTANCE_CHAT_LEADER", sword)
    assert(not c.rm.raid.mine and panel.roll:IsVisible() and not panel.roll.disabled)
    c.event("CHAT_MSG_INSTANCE_CHAT", ring)
    has(c.tip(), "Ring der Macht")
    panel.box:fire("OnLeave")
    assert(c.tip() == "")
    panel.roll:click()
    assert(#c.rolls == 1)
end)

test("A full raid can browse every result while the leader and own roll stay visible", function(c)
    local panel = post(c)
    c.size = 40
    roll(c, "Tank", 1)
    roll(c, "Ben", 2)
    roll(c, "Ada", 3)
    for i = 4, c.size do
        c.roster["raid" .. i], c.names[i] = i, "Raider" .. i
        roll(c, "Raider" .. i, i)
    end
    assert(c.api.RollMonitorFrame.height < 220 and #c.rm.raid.players == 40)
    assert(not panel.rows[7] and panel.pager:IsVisible() and panel.prev.disabled)
    local score = 39
    for page = 1, 8 do
        assert(panel.rows[1].score.text == "40" and panel.mine:IsVisible())
        has(panel.mine.text, "1")
        for i = 2, 6 do
            if score > 0 then
                assert(panel.rows[i]:IsVisible() and tonumber(panel.rows[i].score.text) == score)
                score = score - 1
            else
                assert(not panel.rows[i]:IsVisible())
            end
        end
        if page < 8 then panel.next:click() end
    end
    assert(panel.next.disabled and score == 0)
    panel.prev:click()
    assert(c.rm.raid.page == 7)
    c.event("CHAT_MSG_RAID", sword)
    assert(not panel.pager:IsVisible() and c.rm.raid.page == 1)
end)

test("The idle limit restarts only on accepted rolls and hover never extends eligibility", function(c)
    local panel = post(c)
    c.step(58)
    roll(c, "Ada", 73)
    c.step(58)
    assert(not c.rm.raid.finished)
    roll(c, "Ada", 99)
    c.hovering = true
    c.step(2)
    roll(c, "Ben", 91)
    assert(c.rm.raid.finished and #c.rm.raid.players == 1 and panel.roll.disabled)
    c.step(16)
    assert(panel:IsVisible())
    c.hovering = false
    c.step(1)
    assert(not c.api.RollMonitorFrame:IsShown() and not c.rm.raid)
    assert(#c.rolls == 0)
end)

test("Dismissal, leaving the raid and automatic cleanup discard old rolls", function(c)
    local panel = post(c)
    panel.close:click()
    roll(c, "Tank", 42)
    assert(not c.rm.raid and not c.api.RollMonitorFrame:IsVisible())
    post(c)
    c.raid = false
    c.event("GROUP_ROSTER_UPDATE")
    assert(not c.rm.raid and not c.api.RollMonitorFrame:IsVisible())
    post(c)
    c.event("GROUP_LEFT")
    assert(not c.rm.raid)
    post(c)
    c.step(76)
    assert(not c.rm.raid and not c.api.RollMonitorFrame:IsVisible())
end)

test("The raid preview cannot send a roll or replace a real round", function(c)
    local cmd = c.api.SlashCmdList.ROLLMONITOR
    c.api.print = function() end
    cmd("raidtest")
    local panel = c.api.RollMonitorRaid
    assert(panel:IsVisible() and panel.roll.text == "Testwurf")
    panel.roll:click()
    assert(panel.mine:IsVisible() and #c.rolls == 0)
    cmd("raidtest")
    assert(not c.api.RollMonitorFrame:IsVisible())
    cmd("raidtest")
    post(c)
    cmd("test")
    cmd("raidtest")
    assert(panel.roll.text == "Würfeln" and #c.rm.raid.players == 0 and not c.rm.raid.demo)
    assert(#c.rolls == 0)
end)

test("A simultaneous Need roll remains inspectable and the two panels close independently", function(c)
    local panel = post(c)
    roll(c, "Ada", 93)
    c.encounters[0] = { {
        itemHyperlink = "[Ring]", lootListKey = 1, startTime = 0, duration = 60000,
        rollInfos = { { playerName = "Ada", playerGUID = "A", state = 0 } },
    } }
    c.itemTypes["[Ring]"] = "INVTYPE_FINGER"
    c.gear.A = { [11] = "Ruby", [12] = "Pearl" }
    c.event("LOOT_HISTORY_UPDATE_ENCOUNTER", 0)
    local scroll = c.api.RollMonitorScroll
    assert(scroll:IsVisible() and panel:IsVisible() and scroll.point[5] < -26 - panel.height)
    c.row(2):fire("OnEnter")
    c.step(0.25)
    assert(c.calls[1] == "raid2")
    roll(c, "Ben", 95)
    c.event("INSPECT_READY", "A")
    c.step(0.3)
    has(c.tip(), "Ruby")
    has(panel.rows[1].name.text, "Ben")
    panel.close:click()
    assert(scroll:IsVisible() and scroll.point[5] == -26 and not panel:IsVisible())
    c.row(2):fire("OnLeave")
    post(c)
    c.event("LOOT_HISTORY_CLEAR_HISTORY")
    assert(panel:IsVisible() and not scroll:IsVisible())
    roll(c, "Tank", 59)
    has(panel.mine.text, "59")
    panel.close:click()
    assert(not c.api.RollMonitorFrame:IsVisible() and #c.rolls == 0)
end)
