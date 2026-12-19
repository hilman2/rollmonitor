local _, RM = ...
local read = RM.read
local slots = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 },
    INVTYPE_BODY = { 4 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
    INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16, 17 },
    INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 },
    INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 },
    INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 }, INVTYPE_TABARD = { 19 },
}

local slotLabels = {
    "Kopf", "Hals", "Schulter", "Hemd", "Brust", "Taille", "Beine",
    "Füße", "Handgelenke", "Hände", "Ring 1", "Ring 2", "Schmuck 1",
    "Schmuck 2", "Rücken", "Waffenhand", "Schildhand", "Distanz", "Wappenrock",
}

local function location(link)
    local _, _, _, loc = C_Item.GetItemInfoInstant(link)
    return read(loc)
end

local function findUnit(guid)
    if not guid then return end
    if read(UnitGUID("player")) == guid then return "player" end
    local raid = IsInRaid()
    local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
    for i = 1, count do
        local unit = (raid and "raid" or "party") .. i
        if read(UnitGUID(unit)) == guid then return unit end
    end
end

local function equipment(unit, request)
    local positions = request.slots
    -- A two-hander also occupies the shield hand, even though slot 17 has no link.
    if positions[1] == 17 then
        local main = read(GetInventoryItemLink(unit, 16))
        if main and location(main) == "INVTYPE_2HWEAPON" then positions = { 16 } end
    end
    local items, loading = {}, false
    for _, slot in ipairs(positions) do
        local link = read(GetInventoryItemLink(unit, slot))
        local id = not link and read(GetInventoryItemID(unit, slot)) or nil
        if not link and id then
            if not request.loading[id] then
                C_Item.RequestLoadItemDataByID(id)
                request.loading[id] = true
            end
            loading = true
        end
        items[#items + 1] = { label = slotLabels[slot], link = link, id = id }
    end
    return items, loading
end

local function inspectBusy()
    return InspectFrame and (InspectFrame.unit or InspectFrame:IsShown())
end

local current, nextRequest, sending = nil, 0, false
local REQUEST_INTERVAL = 2

-- The game shares one inspection between all addons and the character window.
-- Relinquish it if someone else starts a request, even for the same player.
hooksecurefunc("NotifyInspect", function()
    nextRequest = GetTime() + REQUEST_INTERVAL
    if not sending and current then current.ownsInspect = false end
end)

function RM.stopInspect()
    local request = current
    current = nil
    if request and request.ownsInspect and not inspectBusy() then ClearInspectPlayer() end
end

local function finish(request, message, items)
    RM.stopInspect()
    request.show(message, items)
end

local function readEquipment(request, unit)
    local items, loading = equipment(unit, request)
    if not loading or GetTime() >= request.deadline then
        finish(request, nil, items)
    end
end

local function poll(request)
    if current ~= request then return end
    local unit = findUnit(request.guid)
    local now = GetTime()
    if not unit then
        return finish(request, "Spieler ist nicht in der Gruppe oder nicht erkennbar.")
    end
    if request.sent and (not request.ownsInspect or inspectBusy()) then
        return finish(request, "Eine andere Inspektion läuft.")
    elseif unit == "player" or request.ready then
        readEquipment(request, unit)
        if current ~= request then return end
    elseif request.sent then
        if now >= request.deadline then
            return finish(request, "Keine Antwort. Bewege die Maus erneut auf den Namen.")
        end
    elseif InCombatLockdown() then
        if not request.inCombat then request.show("Inspektion nach dem Kampf …") end
        request.inCombat = true
    elseif inspectBusy() then
        return finish(request, "Das Inspektionsfenster ist geöffnet.")
    elseif not read(CanInspect(unit)) then
        return finish(request, "Dieser Spieler kann gerade nicht inspiziert werden.")
    elseif not read(CheckInteractDistance(unit, 1)) then
        return finish(request, "Spieler außer Reichweite. Geh näher heran.")
    elseif now >= nextRequest then
        request.sent, request.ownsInspect = true, true
        request.deadline = now + 4
        request.show("Ausrüstung wird abgefragt …")
        sending = true
        local ok = pcall(NotifyInspect, unit)
        sending = false
        if not ok then
            request.ownsInspect = false
            return finish(request, "Inspektion nicht verfügbar.")
        end
    end
    C_Timer.After(0.2, function() poll(request) end)
end

function RM.inspectReady(guid)
    local request = current
    if not request or not request.ownsInspect or read(guid) ~= request.guid or inspectBusy() then return end
    local unit = findUnit(guid)
    if not unit then return end
    request.ready = true
    request.deadline = GetTime() + 1.5
    readEquipment(request, unit)
end

function RM.inspect(guid, link, show)
    RM.stopInspect()
    local positions = slots[location(link)]
    if not positions then
        show("Für diese Beute gibt es keinen vergleichbaren Ausrüstungsplatz.")
        return
    end
    local request = { guid = guid, slots = positions, show = show, loading = {}, deadline = GetTime() + 2 }
    current = request
    show("Ausrüstung wird abgefragt …")
    -- Crossing several names with the pointer should not consume the inspect quota.
    C_Timer.After(0.15, function() poll(request) end)
end
