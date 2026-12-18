-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/client/cl_perks.lua
local LocalPlayer = LocalPlayer

net.Receive("Leveling:PerkData", function(len)
    local data = net.ReadData(len / 8)
    data = util.Decompress(data)
    data = data and util.JSONToTable(data) or {}

    local lply = LocalPlayer()
    lply.LevelingData = lply.LevelingData or {}
    lply.LevelingData.Perks = data or {}

    hook.Run("Leveling:RefreshPerks")
end)

net.Receive("Leveling:UpgradePerk", function()
    local perkID = net.ReadString()
    local level = net.ReadUInt(8)

    local lply = LocalPlayer()
    lply.LevelingData = lply.LevelingData or {}
    lply.LevelingData.Perks = lply.LevelingData.Perks or {}
    lply.LevelingData.Perks[perkID] = level

    hook.Run("Leveling:RefreshPerks")

    local perk = Leveling:GetPerk(perkID)
    if perk then
        surface.PlaySound("buttons/button15.wav")
    end

    hook.Run("Leveling:PerkUpgraded", lply, perkID, level)
end)

net.Receive("Leveling:State", function(len)
    local data = util.Decompress(net.ReadData(len / 8))
    Leveling.State = data and util.JSONToTable(data) or {}
    Leveling.State.stamp = CurTime()

    hook.Run("Leveling:State")
end)

function Leveling:WatchState(on)
    net.Start("Leveling:State")
        net.WriteBool(on)
    net.SendToServer()
end

function Leveling:NextUnlocks(level, limit)
    local list, byLevel = {}, {}

    local function Add(at, name)
        local row = byLevel[at]
        if not row then
            row = { level = at, names = {} }
            byLevel[at] = row
            list[#list + 1] = row
        end
        row.names[#row.names + 1] = name
    end

    for _, perk in pairs(self:GetAllPerks()) do
        if not perk:IsPick() then
            for rank = perk:GetRankAtLevel(level) + 1, perk:GetMaxLevel() do
                Add(perk:GetRequiredLevel(rank), perk:GetName())
            end
        end
    end

    for _, row in ipairs(list) do
        table.sort(row.names)
    end

    for _, tier in ipairs(self.PerkConfig.SignatureTiers) do
        if tier.level > level then
            Add(tier.level, tier.name .. " pick")
            local row = byLevel[tier.level]
            table.insert(row.names, 1, table.remove(row.names))
        end
    end

    table.sort(list, function(a, b) return a.level < b.level end)

    for i = #list, limit + 1, -1 do
        list[i] = nil
    end

    return list
end

function Leveling:UnlocksAt(level)
    local names = {}

    for _, perk in pairs(self:GetAllPerks()) do
        if not perk:IsPick() then
            for rank = 1, perk:GetMaxLevel() do
                if perk:GetRequiredLevel(rank) == level then
                    names[#names + 1] = perk:GetName() .. " rank " .. rank
                end
            end
        end
    end

    table.sort(names)

    for _, tier in ipairs(self.PerkConfig.SignatureTiers) do
        if tier.level == level then
            names[#names + 1] = tier.name .. " pick"
        end
    end

    return names
end

function Leveling:GetPerkPoints()
    return LocalPlayer():GetNW2Int("Leveling:PerkPoints", 0)
end

function Leveling:UpgradePerk(perkID)
    net.Start("Leveling:UpgradePerk")
        net.WriteString(perkID)
    net.SendToServer()
end

function Leveling:RefundPerk(perkID)
    net.Start("Leveling:RefundPerk")
        net.WriteString(perkID)
    net.SendToServer()
end

function Leveling.PerksIn(category)
    local list = {}
    for _, data in ipairs(Leveling.PerkConfig.Perks) do
        local perk = Leveling:GetPerk(data.ID)
        if perk and perk:GetCategory() == category then
            list[#list + 1] = perk
        end
    end
    return list
end
