-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/sv/zyb_hooks_sv.lua
if not SERVER then return end
zyb = zyb or {}
zyb.f = zyb.f or {}

hook.Add("zyb_OnMoonshineSold", "zyb_OnMoonshineSold_Vrondakis", function(ply, npc, earning, jarCount)
    if IsValid(ply) and zyb.config.VrondakisLevelSystem then

        local xp = zyb.config.Vrondakis["Selling"].XP * jarCount
        ply:addXP(xp, " ", true)
    end
end)

hook.Add("zyb_OnMoonshineProduced", "zyb_OnMoonshineProduced_Vrondakis", function(condenser)
    if IsValid(condenser) and zyb.config.VrondakisLevelSystem then

        local owner = zyb.f.GetOwner(condenser)
        if IsValid(owner) then
            owner:addXP(zyb.config.Vrondakis["Producing"].XP, " ", true)
        end
    end
end)

