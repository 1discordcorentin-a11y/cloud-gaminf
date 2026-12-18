-- oink.industries
-- lua source: addons/mutiny/lua/libs/sh_gcore.lua
gCore = gCore or {}

function gCore.isInRange(client, entityClass, entityRange)
    if (not IsValid(client) or type(entityClass) != "string") then return false end

    local inRange = false
    for k, v in pairs(ents.FindInSphere(client:GetPos(), (entityRange or 200))) do
        if (v:GetClass() == entityClass) then inRange = true end
    end
    return inRange
end

