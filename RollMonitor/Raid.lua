local _, RM = ...
local read = RM.read
local IDLE, KEEP_RESULT = 60, 15

-- The client translates this message and can reorder its four format arguments.
local function rollParser(format)
    local pattern, order, start = "^", {}, 1
    while true do
        local first, last, position, spec = format:find("%%(%d*%$?)([sd])", start)
        local literal = format:sub(start, first and first - 1 or -1)
        pattern = pattern .. literal:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
        if not first then break end
        order[#order + 1] = tonumber(position:match("%d+")) or #order + 1
        pattern = pattern .. (spec == "s" and "(.+)" or "(%d+)")
        start = last + 1
    end
    pattern = pattern .. "$"
    return function(text)
        local fields = {}
        for i, value in ipairs({ text:match(pattern) }) do fields[order[i]] = value end
        local number = tonumber(fields[2])
        if tonumber(fields[3]) == 1 and tonumber(fields[4]) == 100
            and number and number >= 1 and number <= 100 then
            return fields[1], number
        end
    end
end

local function singleItem(text)
    local first, last = text:find("|Hitem:%d+[^|]*|h%[[^|]-%]|h")
    if not first or text:find("|Hitem:", last + 1, true) then return end
    local prefix = text:sub(1, first - 1)
    local color = prefix:match("|c%x%x%x%x%x%x%x%x$") or prefix:match("|cnIQ%d+:$")
    local link = text:sub(first, last)
    return color and (color .. link .. "|r") or link
end

local function member(roller)
    local name, realm = roller:match("^([^-]+)%-?(.*)$")
    if not name then return end
    local found
    for i = 1, GetNumGroupMembers() do
        local unit = "raid" .. i
        local short, server = UnitName(unit)
        if read(short) == name then
            server = read(server)
            if realm ~= "" and (not server or server == "") then server = GetNormalizedRealmName() end
            if realm == "" or server == realm then
                -- Never guess which same-named player made an unqualified roll.
                if found then return end
                local guid = read(UnitGUID(unit))
                if not guid then return end
                local _, class = UnitClass(unit)
                found = {
                    name = roller, guid = guid, class = read(class),
                    mine = guid == read(UnitGUID("player")),
                }
            end
        end
    end
    return found
end

local function newRound(link, demo)
    local now = GetTime()
    RM.raid = {
        link = link, demo = demo, posted = now, deadline = now + IDLE,
        players = {}, seen = {}, page = 1,
    }
    return RM.raid
end

local function higher(a, b)
    if a.number ~= b.number then return a.number > b.number end
    return a.name < b.name
end

local function record(round, player, number)
    if not player or round.seen[player.guid] then return end
    player.number = number
    round.seen[player.guid] = true
    if player.mine then round.mine = number end
    round.players[#round.players + 1] = player
    table.sort(round.players, higher)
    round.deadline = GetTime() + IDLE
    return true
end

local parse
function RM.raidChat(event, text)
    if not IsInRaid() or type(read(text)) ~= "string" then return end
    local round = RM.raid
    if event ~= "CHAT_MSG_SYSTEM" then
        local link = singleItem(text)
        if not link then return end
        -- A loot macro may advertise the same item in raid chat and raid warning together.
        if round and not round.demo and round.link == link and GetTime() - round.posted < 2 then return end
        newRound(link)
        return true
    end
    if not round or round.demo or GetTime() >= round.deadline then return end
    parse = parse or rollParser(RANDOM_ROLL_RESULT)
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", "")
    text = text:gsub("|Hplayer:([^:|]+)[^|]*|h.-|h", "%1")
    local name, number = parse(text)
    if name then return record(round, member(name), number) end
end

function RM.tickRaid(hovered)
    local round = RM.raid
    if not round or round.demo then return end
    local now = GetTime()
    if not IsInRaid() or (now >= round.deadline + KEEP_RESULT and not hovered) then
        RM.raid = nil
    elseif now >= round.deadline then
        round.finished = true
    end
end

function RM.rollRaid(round)
    if not round or round ~= RM.raid or round.mine or round.sent then return end
    if round.demo then
        return record(round, { name = UnitName("player"), guid = "demo", mine = true }, 84)
    end
    if not IsInRaid() or GetTime() >= round.deadline then return end
    -- Lock before sending. Only the server's reply supplies the actual score.
    round.sent = true
    RandomRoll(1, 100)
    return true
end

function RM.raidExample(link)
    local round = newRound(link, true)
    local names = { "Lina", "Bran", "Nia", "Ada", "Juri", "Mira", "Finn", "Lea" }
    for i, name in ipairs(names) do
        record(round, { name = name, guid = name }, 99 - i * 6)
    end
end
