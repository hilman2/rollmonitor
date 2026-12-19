local _, RM = ...
local history = C_LootHistory
local state = Enum.EncounterLootDropRollState
local active = {}
local KEEP_RESULT = 15

function RM.read(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

local read = RM.read
local choices = {
    [state.NeedMainSpec] = "need",
    [state.NeedOffSpec] = "need",
    [state.Greed] = "greed",
    [state.Transmog] = "transmog",
    [state.Pass] = "pass",
    [state.NoRoll] = "waiting",
}

local function byName(a, b)
    if a.name == b.name then return (a.guid or "") < (b.guid or "") end
    return a.name < b.name
end

local function playersFor(info)
    local players = {}
    local winner = read(info.winner)
    local winnerID = winner and read(winner.playerGUID)
    for _, roll in ipairs(read(info.rollInfos) or {}) do
        if read(roll) then
            local guid = read(roll.playerGUID)
            local number = read(roll.roll)
            players[#players + 1] = {
                name = read(roll.playerName) or "?",
                guid = guid,
                class = read(roll.playerClass),
                choice = choices[read(roll.state)] or "unknown",
                won = read(roll.isWinner) or (winnerID and winnerID == guid),
                number = type(number) == "number" and number > 0 and number or nil,
            }
        end
    end
    -- Blizzard sorts by roll as choices arrive. A name must stay under the pointer.
    table.sort(players, byName)
    return players
end

local function expired(info, now)
    local start, duration = read(info.startTime), read(info.duration)
    return now and start and duration and duration > 0 and now >= start + duration
end

local function update(encounter, info, now)
    if not read(info) then return end
    local id = read(info.lootListKey)
    local link = read(info.itemHyperlink)
    if not id or not link then return end

    -- The same item can drop twice, and trash drops share encounter 0.
    local key = encounter .. "/" .. id
    local drop = active[key]
    local done = read(info.winner) ~= nil or read(info.allPassed) or expired(info, now)
    if not drop and done then return end

    local players = playersFor(info)
    if #players == 0 then return end
    if not drop then
        drop = { key = key, start = read(info.startTime) or 0, encounter = encounter, id = id }
        -- If the history entry disappears without a final event, stop polling it.
        local duration = read(info.duration)
        drop.deadline = GetTime() + (duration and duration > 0 and duration / 1000 + 5 or 180)
        active[key] = drop
    end
    drop.link, drop.players = link, players
    drop.allPassed = read(info.allPassed)
    if done then drop.finished = drop.finished or GetTime() end
end

function RM.loadEncounter(encounter)
    if not read(encounter) then return end
    local now = read(history.GetLootHistoryTime())
    for _, info in ipairs(read(history.GetSortedDropsForEncounter(encounter)) or {}) do
        update(encounter, info, now)
    end
end

function RM.loadHistory()
    for _, encounter in ipairs(read(history.GetAllEncounterInfos()) or {}) do
        if read(encounter) then RM.loadEncounter(encounter.encounterID) end
    end
end

function RM.loadDrop(encounter, id)
    if not read(encounter) or not read(id) then return end
    local info = read(history.GetSortedInfoForDrop(encounter, id))
    if info then
        update(encounter, info, read(history.GetLootHistoryTime()))
    else
        RM.loadEncounter(encounter)
    end
end

function RM.clear()
    active = {}
end

function RM.hasDrops()
    return next(active) ~= nil
end

-- Poll only open drops to recover missed updates. Keep the final choices on screen
-- long enough to finish inspecting a player even after the last vote arrives.
function RM.tick(hovered)
    local now = GetTime()
    for key, drop in pairs(active) do
        if not drop.finished then
            if now >= drop.deadline then
                drop.finished = now
            else
                local info = history.GetSortedInfoForDrop(drop.encounter, drop.id)
                update(drop.encounter, info, read(history.GetLootHistoryTime()))
            end
        elseif now - drop.finished >= KEEP_RESULT and not hovered then
            active[key] = nil
        end
    end
end

local function displayOrder(a, b)
    if a.position ~= b.position then return a.position < b.position end
    if a.start == b.start then return a.key < b.key end
    return a.start < b.start
end

function RM.drops(hovered)
    local drops = {}
    for _, drop in pairs(active) do
        if hovered then
            drop.position = drop.position or math.huge
        else
            drop.position = drop.finished and 2 or 1
        end
        drops[#drops + 1] = drop
    end
    table.sort(drops, displayOrder)
    for index, drop in ipairs(drops) do drop.position = index end
    return drops
end
