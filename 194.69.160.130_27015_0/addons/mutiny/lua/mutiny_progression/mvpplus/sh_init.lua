-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/mvpplus/sh_init.lua
MVPPlus.AllowedRanks = {
    ["mvp+"] = true,
    ["superadmin"] = true,
}

MVPPlus.ChatCommands = {
    ["!mvp+"] = true,
    ["/mvp+"] = true,
    ["!mvpplus"] = true,
    ["/mvpplus"] = true,
}

function MVPPlus:HasPermission(ply)
    if not IsValid(ply) then return false end
    if self.AllowedRanks[ply:GetUserGroup()] then return true end
    if ply:GetNWBool("IsMVPPlus", false) then return true end
    if GAS and GAS.SecondaryUsergroups and GAS.SecondaryUsergroups.CachedUsergroups then
        local cached = GAS.SecondaryUsergroups.CachedUsergroups[ply:AccountID()]
        if cached then
            for group in pairs(cached) do
                if self.AllowedRanks[group] then return true end
            end
        end
    end
    return false
end

MVPPlus.BetMultiplier = 2
MVPPlus.ScrapMultiplier = 1.25

function MVPPlus:GetBetMultiplier(ply)
    return self:HasPermission(ply) and self.BetMultiplier or 1
end

function MVPPlus:GetScrapMultiplier(ply)
    return self:HasPermission(ply) and self.ScrapMultiplier or 1
end

function MVPPlus:ValidateMaxBet(ply, amount, baseMax, currencyFormatter)
    local fmt = currencyFormatter or function(n) return tostring(n) end
    if self:HasPermission(ply) then
        local effectiveMax = baseMax * self.BetMultiplier
        if amount > effectiveMax then
            return false, "Maximum bet is " .. fmt(effectiveMax)
        end
        return true
    end
    if amount > baseMax then
        if SERVER and amount <= baseMax * self.BetMultiplier then
            local upsell = "MVP+ subscribers can bet up to " .. fmt(baseMax * self.BetMultiplier) .. ". Type !mvpplus to learn more."
            if DarkRP and DarkRP.notify then
                DarkRP.notify(ply, 1, 6, upsell)
            else
                ply:ChatPrint(MutinyChat.Format("MVP+", upsell))
            end
        end
        return false, "Maximum bet is " .. fmt(baseMax)
    end
    return true
end

MVPPlus.ColorModes = {}
MVPPlus.ColorModesByID = {}

function MVPPlus:RegisterColorMode(data)
    table.insert(self.ColorModes, data)
    self.ColorModesByID[data.id] = data
end

MVPPlus.Animations = {}
MVPPlus.AnimationsByID = {}

function MVPPlus:RegisterAnimation(data)
    table.insert(self.Animations, data)
    self.AnimationsByID[data.id] = data
end

