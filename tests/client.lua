-- An isolated WoW client for each test. Time passes only when the test advances it.
return function()
    local clock, timers, frames = 0, {}, {}
    local client = {
        roster = { player = "me", party1 = "A", party2 = "B" },
        gear = {}, itemTypes = {}, encounters = {}, calls = {}, cleared = 0,
        secret = {}, tooltip = {}, rolls = {}, names = { me = "Tank", A = "Ada", B = "Ben" }, realms = {},
    }
    local env = setmetatable({
        Enum = { EncounterLootDropRollState = {
            NeedMainSpec = 0, NeedOffSpec = 1, Transmog = 2, Greed = 3, NoRoll = 4, Pass = 5,
        } },
        SlashCmdList = {}, RAID_CLASS_COLORS = {},
        GetTime = function() return clock end,
        issecretvalue = function(value) return value == client.secret end,
        C_Timer = {
            After = function(delay, fn)
                timers[#timers + 1] = { when = clock + delay, run = fn }
            end,
        },
        UnitGUID = function(unit) return client.roster[unit] end,
        UnitName = function(unit)
            local guid = client.roster[unit]
            return client.names[guid], client.realms[guid]
        end,
        GetNormalizedRealmName = function() return "Home" end,
        UnitClass = function() return "Paladin", "PALADIN" end,
        IsInRaid = function() return client.raid end,
        RANDOM_ROLL_RESULT = "%s rolls %d (%d-%d)",
        RandomRoll = function(low, high)
            client.rolls[#client.rolls + 1] = { low, high }
        end,
        GetNumSubgroupMembers = function() return 2 end,
        GetNumGroupMembers = function() return client.size or 10 end,
        CanInspect = function() return not client.blocked end,
        InCombatLockdown = function() return client.combat end,
        CheckInteractDistance = function(unit, index)
            assert(not client.combat and unit ~= "player" and index == 1)
            return not client.far
        end,
        NotifyInspect = function(unit)
            client.calls[#client.calls + 1] = unit
        end,
        ClearInspectPlayer = function() client.cleared = client.cleared + 1 end,
        GetInventoryItemLink = function(unit, slot)
            local items = client.gear[client.roster[unit]] or {}
            return items[slot]
        end,
        GetInventoryItemID = function(_, slot)
            if client.loading == slot then return 123 end
        end,
        C_Item = {
            GetItemInfoInstant = function(link) return 1, "", "", client.itemTypes[link], 134400 end,
            GetDetailedItemLevelInfo = function() return 42 end,
            RequestLoadItemDataByID = function(id) client.requestedID = id end,
        },
        C_LootHistory = {
            GetLootHistoryTime = function() return clock * 1000 end,
            GetAllEncounterInfos = function()
                local all = {}
                for id in pairs(client.encounters) do all[#all + 1] = { encounterID = id } end
                return all
            end,
            GetSortedDropsForEncounter = function(encounter) return client.encounters[encounter] end,
            GetSortedInfoForDrop = function(encounter, id)
                for _, drop in ipairs(client.encounters[encounter] or {}) do
                    if drop.lootListKey == id then return drop end
                end
            end,
        },
    }, { __index = _G })
    env.hooksecurefunc = function(name, hook)
        local fn = env[name]
        env[name] = function(...) fn(...) hook(...) end
    end

    local frame = {}
    local function noop() end
    for name in string.gmatch([[
        EnableMouse SetClampedToScreen SetMovable RegisterForDrag SetFrameStrata
        SetBackdrop SetBackdropColor SetBackdropBorderColor SetJustifyH SetWordWrap SetWidth
        SetAllPoints SetVerticalScroll ClearAllPoints
        StartMoving StopMovingOrSizing
    ]], "%S+") do frame[name] = noop end
    function env.CreateFrame(kind, name, parent)
        local f = setmetatable({
            events = {}, scripts = {}, children = {}, shown = true, kind = kind, parent = parent,
        }, { __index = frame })
        frames[#frames + 1] = f
        if parent then parent.children[#parent.children + 1] = f end
        if name then env[name] = f end
        return f
    end
    function frame:SetScript(name, fn) self.scripts[name] = fn end
    function frame:RegisterEvent(name) self.events[name] = true end
    function frame:fire(script, ...)
        if self.scripts[script] then self.scripts[script](self, ...) end
    end
    function frame:SetSize(w, h) self.width, self.height = w, h end
    function frame:SetHeight(h) self.height = h end
    function frame:GetWidth() return self.width end
    function frame:GetHeight() return self.height end
    function frame:GetRight() return self.right end
    function frame.GetLeft() return 300 end
    function frame.GetTop() return 400 end
    function frame.GetCenter() return 300, 240 end
    function frame.GetEffectiveScale() return 1 end
    function frame:SetPoint(...) self.point = { ... } end
    function frame:SetScrollChild(child) self.scrollChild = child end
    function frame:SetText(text) self.text = text end
    function frame:SetColorTexture(...) self.color = { ... } end
    function frame:SetTextColor(...) self.color = { ... } end
    function frame:SetEnabled(value) self.disabled = not value end
    function frame:SetShown(value) if value then self:Show() else self:Hide() end end
    function frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function frame:click()
        assert(self:IsVisible() and not self.disabled, "Button unavailable")
        self:fire("OnMouseDown", "LeftButton")
        self:fire("OnClick", "LeftButton")
    end
    function frame:CreateFontString() return env.CreateFrame("FontString", nil, self) end
    function frame:CreateTexture() return env.CreateFrame("Texture", nil, self) end
    function frame:IsShown() return self.shown end
    function frame:Show() self.shown = true end
    function frame:Hide()
        if self.shown then self.shown = false self:fire("OnHide") end
    end
    function frame.IsMouseOver() return client.hovering end

    env.UIParent = env.CreateFrame("Frame")
    env.UIParent:SetSize(1280, 800)
    env.GameTooltip = {
        SetOwner = function(self, owner) self.owner = owner end,
        IsOwned = function(self, owner) return self.owner == owner end,
        SetText = function(_, text) client.tooltip = { text } end,
        SetHyperlink = function(_, link) client.tooltip = { link } end,
        AddLine = function(_, text) table.insert(client.tooltip, text) end,
        AddDoubleLine = function(_, a, b) table.insert(client.tooltip, a .. " " .. b) end,
        Show = noop,
        Hide = function(self) client.tooltip = {} self.owner = nil end,
    }
    function client.tip() return table.concat(client.tooltip, "\n") end
    function client.step(seconds)
        local limit = clock + seconds
        while #timers > 0 do
            table.sort(timers, function(a, b) return a.when < b.when end)
            if timers[1].when > limit then break end
            local timer = table.remove(timers, 1)
            clock = timer.when
            timer.run()
        end
        clock = limit
    end
    function client.event(event, ...)
        for _, f in ipairs(frames) do
            if f.events[event] then f:fire("OnEvent", event, ...) end
        end
    end
    function client.row(index)
        return env.RollMonitorScroll.scrollChild.children[index]
    end

    client.api, client.rm = env, {}
    for file in io.lines("RollMonitor/RollMonitor.toc") do
        if file:match("%.lua$") then
            local chunk = assert(loadfile("RollMonitor/" .. file))
            setfenv(chunk, env)("RollMonitor", client.rm)
        end
    end
    client.event("PLAYER_LOGIN")
    return client
end
