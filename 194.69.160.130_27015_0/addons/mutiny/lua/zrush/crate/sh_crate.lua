-- oink.industries
-- lua source: addons/mutiny/lua/zrush/crate/sh_crate.lua

zrush = zrush or {}
zrush.Machinecrate = zrush.Machinecrate or {}

local function GetLookAng(ent01,ent02,offset)
    local dir = ent01:GetPos() - ent02:GetPos()
    dir = dir:Angle()
    return ent02:LocalToWorldAngles(Angle(0,dir.y - offset,0))
end

local function RotCheck(val)
    if val > 25 or val < -25 then
        return false
    else
        return true
    end
end

local CustomMachineCheck = {}
CustomMachineCheck[ZRUSH_DRILL] = function(tr,ply,Machinecrate)
    local HitEntity = tr.Entity

    local ang
    if IsValid(HitEntity) then
        ang = GetLookAng(ply,HitEntity,180)
    else
        ang = tr.HitNormal:Angle()
        ang:RotateAroundAxis(ang:Right(), -90)
        ang:RotateAroundAxis(ang:Up(), 90)
    end

    if IsValid(HitEntity) and not tr.HitWorld and HitEntity:GetClass() == "zrush_oilspot" and (zrush.config.Drill_Mode == 1) then

        if (not HitEntity:GetHasDrillHole()) then
            return HitEntity:GetPos() , ang
        else
            if (SERVER) then
                zclib.Notify(ply, zrush.language["AllreadyInUse"], 1)
            end
        end
    elseif (IsValid(HitEntity) and HitEntity:GetClass() == "zrush_drillhole") then
        if (not zclib.Player.IsOwner(ply, HitEntity)) then
            if (SERVER) then
                zclib.Notify(ply, zrush.language["YouDontOwnThis"], 1)
            end

            return
        end

        if zrush.DrillHole.ReadyForMachine(HitEntity, ZRUSH_DRILL, ply) then
            return HitEntity:GetPos() , ang
        end
    elseif (tr.HitWorld and zrush.config.Drill_Mode == 0 and zrush.Machinecrate.ValidHeight(tr, ply)) then

        if (zrush.Machinecrate.ValidDrillSpace(tr.HitPos) and zrush.Machinecrate.EnoughSpace(tr.HitPos, 30, Machinecrate)) then
            return tr.HitPos , ang
        else
            if (SERVER) then
                zclib.Notify(ply, zrush.language["ToocloseDrillHole"], 1)
            end
        end
    else
        if (SERVER) then
            if (zrush.config.Drill_Mode == 0) then
                zclib.Notify(ply, zrush.language["CanonlybuildGround"], 1)
            else
                zclib.Notify(ply, zrush.language["CanonlybuildOilSpots"], 1)
            end
        end
    end
end

CustomMachineCheck[ZRUSH_BURNER] = function(tr,ply)
    local HitEntity = tr.Entity

    if (not tr.HitWorld and IsValid(HitEntity) and HitEntity:GetClass() == "zrush_drillhole") then

        if (zrush.DrillHole.ReadyForMachine(HitEntity, ZRUSH_BURNER, ply)) then
            return HitEntity:GetPos() , GetLookAng(ply,HitEntity,-90)
        end
    else
        if (SERVER) then
            zclib.Notify(ply, zrush.language["CanonlybuildDrillhole"], 1)
        end
    end
end

CustomMachineCheck[ZRUSH_PUMP] = function(tr,ply)
    local HitEntity = tr.Entity

    if (not tr.HitWorld and IsValid(HitEntity) and HitEntity:GetClass() == "zrush_drillhole") then

        if zrush.DrillHole.ReadyForMachine(HitEntity, ZRUSH_PUMP, ply) then

            return HitEntity:GetPos() , GetLookAng(ply,HitEntity,90)
        end
    else
        if (SERVER) then
            zclib.Notify(ply, zrush.language["CanonlybuildDrillhole"], 1)
        end
    end
end

CustomMachineCheck[ZRUSH_REFINERY] = function(tr,ply,Machinecrate)
    if not IsValid(ply) or tr == nil or tr.HitPos == nil or tr.HitNormal == nil then
        return
    end

    local dir = ply:GetPos() - tr.HitPos
    dir = dir:Angle()

    local hitAng = tr.HitNormal:Angle()
    hitAng:RotateAroundAxis(hitAng:Right(),-90)
    hitAng:RotateAroundAxis(hitAng:Up(),90)

    local ang = Angle(hitAng.p,dir.y + 90,hitAng.r)

    if (tr.HitWorld and zrush.Machinecrate.ValidHeight(tr, ply)) and RotCheck(ang.p) and RotCheck(ang.r) then

        if (zrush.Machinecrate.EnoughSpace(tr.HitPos, 60, Machinecrate)) then

            return tr.HitPos , ang
        else
            if (SERVER) then
                zclib.Notify(ply, zrush.language["NotenoughSpace"], 1)
            end
        end
    else
        if (SERVER) then
            zclib.Notify(ply, zrush.language["CanonlybuildGround"], 1)
        end
    end
end

function zrush.Machinecrate.CanBuild(ply, MachineID, Machinecrate)
    if not IsValid(Machinecrate) or not IsValid(ply) then return false end

    local tr = ply:GetEyeTrace()
    if tr == nil or tr.Hit == false or tr.HitPos == nil then return false end

    if zclib.util.InDistance(tr.HitPos,ply:GetPos(),1000) == false or zclib.util.InDistance(tr.HitPos,Machinecrate:GetPos(),1000) == false then
        if (SERVER) then zclib.Notify(ply, zrush.language["ConnectionLost"], 2) end
        return false
    end

    local m_BuildPos,m_BuildAng,m_CanBuild
    if CustomMachineCheck[MachineID] then
        m_BuildPos , m_BuildAng = CustomMachineCheck[MachineID](tr,ply,Machinecrate)
    end

     if m_BuildPos ~= nil then
         m_CanBuild = true
     else
         m_BuildPos = tr.HitPos
         m_BuildAng = angle_zero
     end

    return m_CanBuild , m_BuildPos , m_BuildAng , tr.Entity
end

function zrush.Machinecrate.GetValue(Machinecrate, InstalledModules)
    local totalValue = 0

    if (InstalledModules and table.Count(InstalledModules) > 0) then
        for k, v in pairs(InstalledModules) do
            local mData = zrush.AbilityModules[v]
            local earning = mData.price * zrush.config.MachineBuilder.SellValue
            totalValue = totalValue + earning
        end
    end

    local machineData = zrush.Machine.GetData(Machinecrate:GetMachineID())
    totalValue = totalValue + machineData.price * zrush.config.MachineBuilder.SellValue

    return totalValue
end

function zrush.Machinecrate.ValidDrillSpace(pos)
    local ValidSpace = true

    for k, v in pairs(ents.FindInSphere(pos, zrush.config.Machine["Drill"].NewDrillRadius)) do
        if (IsValid(v) and v:GetClass() == "zrush_drillhole") then
            ValidSpace = false
            break
        end
    end

    return ValidSpace
end

function zrush.Machinecrate.EnoughSpace(pos, distance, ignore)
    local FreeSpace = true

    for k, v in pairs(ents.FindInSphere(pos, distance)) do
        if not IsValid(v) then continue end
        if v:EntIndex() == -1 then continue end
        if v == ignore then continue end
        if v:IsPlayer() then continue end

        local class = v:GetClass()
        if (class == "prop_physics" or class == "prop_dynamic" or string.sub(class, 1, 5) == "zrush") then
            FreeSpace = false
            break
        end
    end
    return FreeSpace
end

function zrush.Machinecrate.ValidHeight(tr, ply)
    local validHeight = true
    local plyPos = ply:GetPos().z
    local range = 200

    if (tr.HitPos.z < (plyPos - range)) then
        validHeight = false
    elseif (tr.HitPos.z > (plyPos + range)) then
        validHeight = false
    end

    return validHeight
end


