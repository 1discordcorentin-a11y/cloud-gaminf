-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/sv/zyb_constructionkit_sv.lua
if not SERVER then return end
zyb = zyb or {}
zyb.f = zyb.f or {}
util.AddNetworkString("zyb_Constructionkit_Start_net")

function zyb.f.StartConstruction(ply, crate)
    net.Start("zyb_Constructionkit_Start_net")
    net.WriteEntity(crate)
    net.WriteInt(crate.ConstructionID, 16)
    net.Send(ply)
    zyb.f.debug("zyb.f.StartConstruction")
end

local F = MutinyNet.Field
MutinyNet.Receive("zyb_Constructionkit_BuildEntity_net", { F.Entity(nil, 200) }, function(ply, ent)
    if ply.ZYBNWTimeout and ply.ZYBNWTimeout > CurTime() then return end
    zyb.f.BuildEntity(ply, ent)
    ply.ZYBNWTimeout = CurTime() + ZYB_NW_TIMEOUT
end, { rate = 2, burst = 5, busy = "zyb_kit" })

MutinyNet.Receive("zyb_Constructionkit_Cancel_net", { F.Entity({ zyb_constructionkit_condenser = true, zyb_constructionkit_cooler = true }) }, function(ply, ent)
    if ply.ZYBNWTimeout and ply.ZYBNWTimeout > CurTime() then return end

    if zyb.f.InDistance(ply:GetPos(), ent:GetPos(), zyb.config.ConstructionKit.BuildDistance) then
        zyb.f.CancelBuilding(ply, ent)
    end
    ply.ZYBNWTimeout = CurTime() + ZYB_NW_TIMEOUT
end, { rate = 2, burst = 5, busy = "zyb_kit" })

function zyb.f.CancelBuilding(ply, crate)
    crate.InUse = false
    zyb.f.debug("zyb.f.CancelBuilding")
    zyb.f.Notify(ply, zyb.language.General["ConstrtuctionCancelled"], 1)
end

function zyb.f.BuildEntity(ply, crate)
    local tr = ply:GetEyeTrace()
    local trEnt, trHit = tr.Entity, tr.HitPos
    local validPos,validang = zyb.f.ConstructionKit_ValidPos(tr, ply, crate)
    local kitData = zyb.config.ConstructionKit.Data[crate.ConstructionID]

    if trHit and trEnt:GetClass() == "zyb_distillery" and validPos then

        local m_phys = trEnt:GetPhysicsObject()
    	if IsValid(m_phys) then
    		m_phys:Wake()
    		m_phys:EnableMotion(false)
    	end

        local cooler =  trEnt:GetCooler()
        if IsValid(cooler) then
            local c_phys = cooler:GetPhysicsObject()
            if IsValid(c_phys) then
                c_phys:Wake()
                c_phys:EnableMotion(false)
            end
        end

        validPos = zyb.f.ConstructionKit_ValidPos(tr, ply, crate)

        local ent = ents.Create(kitData.class)
        ent:SetAngles(validang)
        ent:SetPos(validPos)
        ent:Spawn()
        ent:Activate()

        trEnt:DeleteOnRemove(ent)

        if crate.ConstructionID == 1 then
            trEnt:AddCondenser(ent)

            ent:SetPos(validPos)
            constraint.Axis(cooler, ent, 0, 0, cooler:WorldToLocal(cooler:GetPos() + cooler:GetUp() * 147  - cooler:GetRight() * 5), cooler:WorldToLocal(cooler:GetPos() + cooler:GetUp() * 150  - cooler:GetRight() * 5),0,0,0,1, cooler:GetUp(), false )
        elseif crate.ConstructionID == 2 then
            trEnt:AddCooler(ent)
            ent:SetPos(validPos)
            constraint.Axis(trEnt, ent, 0, 0, trEnt:WorldToLocal(trEnt:GetPos() + trEnt:GetUp() * 147), trEnt:GetPos() + trEnt:GetUp() * 150,0,0,0,1, trEnt:GetUp(), false )
        end

        zyb.f.CreateEffectTable(nil, "zyb_building", trEnt, Angle(0, 0, 0), trEnt:GetPos(), nil)

        zyb.f.SetOwner(ent, ply)
        ent.Distillery = trEnt

        crate:Remove()

        zyb.f.debug("zyb.f.BuildEntity")
    else
        zyb.f.CancelBuilding(ply, crate)
    end
end

