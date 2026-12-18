-- oink.industries
-- lua source: addons/mutiny/lua/zmlab2/equipment/sh_equipment.lua
zmlab2 = zmlab2 or {}
zmlab2.Equipment = zmlab2.Equipment or {}

zmlab2.Equipment_Classes = {}
timer.Simple(2,function()
    for k,v in pairs(zmlab2.config.Equipment.List) do
        zmlab2.Equipment_Classes[v.class] = k
    end
end)

function zmlab2.Equipment.AreaOccupied(pos,ignore)
    local IsOccupied = false
    for k,v in pairs(ents.FindInSphere(pos,15)) do
        if not IsValid(v) then continue end

        if ignore and v == ignore then continue end

        if zmlab2.Equipment_Classes[v:GetClass()] then
            IsOccupied = true
            break
        end

        if v:IsPlayer() then
            IsOccupied = true
            break
        end
    end
    return IsOccupied
end

