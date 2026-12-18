-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/govwork/cl_minigame_delivery.lua
hook.Add("PreDrawHalos", "GovWork.DeliveryHalos", function()
    if GovWork.ClientState ~= "delivery" then return end
    if GovWork.DeliveryPhase ~= 2 then return end
    if not GovWork.ClientTarget then return end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local dist = lp:GetPos():Distance(GovWork.ClientTarget)
    if dist > GovWork.ActivateRadius * 3 then return end

    local nearbyEnts = ents.FindInSphere(GovWork.ClientTarget, 100)
    local doorEnts = {}
    for _, ent in ipairs(nearbyEnts) do
        if IsValid(ent) and ent:GetClass() == "prop_physics" then
            table.insert(doorEnts, ent)
        end
    end

    if #doorEnts > 0 then
        halo.Add(doorEnts, Color(255, 152, 0, 200), 2, 2, 1)
    end
end)

