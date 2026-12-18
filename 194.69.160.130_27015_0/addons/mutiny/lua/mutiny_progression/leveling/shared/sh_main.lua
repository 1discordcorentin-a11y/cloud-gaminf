-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/shared/sh_main.lua
local LocalPlayer = LocalPlayer

function Leveling:CalculateXPLimit(level)
    if level >= self.Config.LevelLimit then return self.Config.OverflowXP end
    return math.Round(self.Config.XPBase + self.Config.XPScale * (level ^ self.Config.XPPower))
end

local cumulative = {}

function Leveling:XPForLevel(level)
    local cap = self.Config.LevelLimit
    level = math.Clamp(level, 1, cap)
    if cumulative[level] then return cumulative[level] end

    local total = 0
    for i = 1, cap do
        cumulative[i] = total
        total = total + (i < cap and self:CalculateXPLimit(i) or 0)
    end

    return cumulative[level]
end

function Leveling:LevelFromTotal(total)
    local level = 1
    for i = 2, self.Config.LevelLimit do
        if total < self:XPForLevel(i) then break end
        level = i
    end
    return level, total - self:XPForLevel(level)
end

local roman = {
    {1000, "M"},
    {900, "CM"},
    {500, "D"},
    {400, "CD"},
    {100, "C"},
    {90, "XC"},
    {50, "L"},
    {40, "XL"},
    {10, "X"},
    {9, "IX"},
    {5, "V"},
    {4, "IV"},
    {1, "I"}
}

function Leveling:NumberToRoman(num)
    local result = ""
    for _, v in ipairs(roman) do
        local value, letter = v[1], v[2]
        while num >= value do
            result = result .. letter
            num = num - value
        end
    end

    return result
end

function Leveling:IsAdmin(ply)
    return self.Config.Admins[ply:GetUserGroup()]
end

function Leveling:GetPrestigeColor(prestige)
    if not prestige or prestige == 0 then
        return self.Config.NoPrestigeColor
    end

    if (prestige > #self.Config.PrestigeColors) then
        return self.Config.PrestigeColors[#self.Config.PrestigeColors]
    end

    return self.Config.PrestigeColors[prestige] or self.Config.PrestigeColors[1]
end

function Leveling:GetRarityColor(rarity)
    return self.PerkConfig.Rarities[rarity].Color
end

function Leveling:GetRarityName(rarity)
    return self.PerkConfig.Rarities[rarity].Name
end

local plymeta = FindMetaTable("Player")

if SERVER then
    util.AddNetworkString("Leveling:Alert")
else
    net.Receive("Leveling:Alert", function()
        local msg = net.ReadString()
        LocalPlayer():LevelingAlert(msg)
    end)
end

function plymeta:GetPerkLevel(perkID)
    if not self.LevelingData or not self.LevelingData.Perks then return 0 end
    return self.LevelingData.Perks[perkID] or 0
end

function plymeta:GetActivePerkLevel(perkID)
    if not self.LevelingData or not self.LevelingData.Perks then return 0 end
    local owned = self.LevelingData.Perks[perkID] or 0
    if owned <= 0 then return 0 end
    if not self.LevelingData.Perks._dormant then return owned end

    local perk = Leveling:GetPerk(perkID)
    if not perk then return 0 end
    if perk:IsLegacy() then return owned end

    return math.min(owned, perk:GetRankAtLevel(self:GetLevel()))
end

function plymeta:GetPerkDiscount()
    return 1
end

function plymeta:GetPerkCashCost(perk, rank)
    if perk:IsLegacy() then
        for _, other in pairs(Leveling:GetAllPerks()) do
            if other:IsLegacy() and other:GetTier() == perk:GetTier() and other ~= perk and self:GetPerkLevel(other:GetID()) > 0 then
                return Leveling.Config.LegacySwapCost
            end
        end
        return 0
    end
    return math.floor(perk:GetCost(rank) * self:GetPerkDiscount())
end

function plymeta:GetPrestigeCashCost()
    return Leveling.Config.PrestigeCost * (self:GetNW2Int("Leveling:Prestige", 0) + 1)
end

function plymeta:HasPerk(perkID)
    return self:GetPerkLevel(perkID) > 0
end

function plymeta:GetPerkValue(perkID)
    local perk = Leveling:GetPerk(perkID)
    if not perk then return 0 end

    local level = self:GetPerkLevel(perkID)
    return level * perk:GetValuePerLevel()
end

function plymeta:LevelingAlert(msg)
    if SERVER then
        net.Start("Leveling:Alert")
            net.WriteString(msg)
        net.Send(self)
    else
        XeninUI:SimpleQuerySingle("Leveling", msg, "OK")
    end
end

function plymeta:GetLevel()
    return self:GetNW2Int("Leveling:Level", 1)
end

function plymeta:GetXP()
    return self:GetNW2Int("Leveling:XP", 0)
end

function plymeta:GetPrestige()
    local prestige = self:GetNW2Int("Leveling:Prestige", 0)
    local star, col = prestige > 0 and Leveling.Config.PrestigeIconChar or nil, Leveling:GetPrestigeColor(prestige)
    return prestige, star, col
end

function plymeta:GetPrestigeName()
    local prestige, star, col = self:GetPrestige()
    return star and (star .. " " .. self:Name()) or self:Name(), prestige, star or "", col
end

function plymeta:CanPrestige()
    return self:GetLevel() >= Leveling.Config.LevelLimit and self:GetNW2Int("Leveling:Prestige", 0) < Leveling.Config.MaxPrestige
end

function plymeta:GetXPMultiplier()
    local mult = 1 + self:GetActivePerkLevel("xp_boost") * 0.03
    if self:GetActivePerkLevel("quick_study") > 0 then mult = mult + 0.25 end
    if self:GetLevel() < Leveling.Config.LevelLimit then
        mult = mult + self:GetNW2Int("Leveling:Prestige", 0) * Leveling.Config.PrestigeXPBonus
    end
    return mult
end

function plymeta:GetPerkPoints()
    return self:GetNW2Int("Leveling:PerkPoints")
end

function plymeta:HasUnlockedPerk(perkID)
    local unlocked = self.LevelingData.PerksUnlocked
    local perk = Leveling:GetPerk(perkID)
    if (not perk) then return false end

    local treeID = perk:GetTreeID()

    return unlocked[treeID] and (unlocked[treeID][perkID] or unlocked[treeID]["*"]) or false
end

function plymeta:CanAffordPerk(perkID)
    local perk = Leveling:GetPerk(perkID)
    if (not perk) then return false end

    local cost = perk:GetCost()
    if (self:GetPerkPoints() < cost) then return false end

    return true
end

function plymeta:MeetsPerkDependencies(perkID)
    local perk = Leveling:GetPerk(perkID)
    if (not perk) then return false end

    local dependencies = perk.__dependencies
    if dependencies then
        for _, dep in ipairs(dependencies) do
            local id = dep
            if not self:HasUnlockedPerk(id) then
                return false
            end
        end
    end

    return true
end

function plymeta:MeetsTreeGroupRestrictions(treeID)
    local tree = Leveling:GetTree(treeID)
    if (not tree) then return false end

    local usergroupRestriction = tree:GetUsergroupRestriction()
    if usergroupRestriction and next(usergroupRestriction) and not usergroupRestriction[self:GetUserGroup()] then return false end

    return true
end

function plymeta:MeetsPerkGroupRestrictions(perkID)
    local perk = Leveling:GetPerk(perkID)
    if (not perk) then return false end

    local treeID = perk:GetTreeID()
    return self:MeetsTreeGroupRestrictions(treeID)
end

function plymeta:CanUnlockPerk(perkID)
    if not self:MeetsPerkGroupRestrictions(perkID) then return false end
    if not self:CanAffordPerk(perkID) then return false end
    if not self:MeetsPerkDependencies(perkID) then return false end
    return true
end

function plymeta:HasActivePerk(perkID)

    local perk = Leveling:GetPerk(perkID)
    if (not perk) then return false end

    if not self:HasUnlockedPerk(perkID) then return false end
    if not self:HasEquippedPerk(perkID) then return false end

    local tree = perk:GetTree()
    if not tree then return false end

    local jobRestriction = tree:GetJobRestriction()
    local job = RPExtraTeams[self:Team()]
    if jobRestriction and not jobRestriction[job.command] then return false end

    local usergroupRestriction = tree:GetUsergroupRestriction()
    if usergroupRestriction and not usergroupRestriction[self:GetUserGroup()] then return false end

    return true
end

function plymeta:GetPerksFromTree(treeID)
    return self.LevelingData.PerksUnlocked[treeID] or {}
end

function plymeta:HasEquippedPerk(perkID)
    local equipped = self.LevelingData.PerksEquipped

    local perk = Leveling:GetPerk(perkID)
    if (not perk) then return false end

    local treeID = perk:GetTreeID()

    return equipped[treeID] and equipped[treeID][perkID] or false
end

function plymeta:CheckPerkSlot(treeID, slot)
    local equipped = self.LevelingData.PerksEquipped

    if not equipped[treeID] then return true end

    for perkID, perkSlot in pairs(equipped[treeID]) do
        if perkSlot == slot then return false, perkID end
    end

    return true
end

function plymeta:FindPerkSlot(treeID)
    local maxSlots = Leveling:GetTree(treeID):GetMaxPerks()

    for i = 1, maxSlots do
        local available = self:CheckPerkSlot(treeID, i)
        if available then
            return i
        end
    end

    return nil
end

function plymeta:GetPerkSlot(perkID)
    local equipped = self.LevelingData.PerksEquipped

    local perk = Leveling:GetPerk(perkID)
    if (not perk) then return end

    local treeID = perk:GetTreeID()

    return equipped[treeID] and equipped[treeID][perkID] or nil
end

