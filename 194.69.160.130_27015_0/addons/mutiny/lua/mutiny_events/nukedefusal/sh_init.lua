-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/nukedefusal/sh_init.lua
NUKEDEFUSAL.Active = false
NUKEDEFUSAL.DefusalProgress = 0
NUKEDEFUSAL.DefusalLocation = nil
NUKEDEFUSAL.StartTime = 0
NUKEDEFUSAL.EndTime = 0

function NUKEDEFUSAL:GetDefusalLocations()
    return self.Config.DefusalLocations["rp_downtown_tits_v2"] or {}
end

function NUKEDEFUSAL:IsPlayerInZone(ply)
    if not self.Active or not self.DefusalLocation then return false end

    local dist = ply:GetPos():Distance(self.DefusalLocation.pos)
    return dist <= self.Config.DefusalRadius
end
