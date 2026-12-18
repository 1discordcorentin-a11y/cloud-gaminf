-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/goldwasher/sh_goldwasher.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zgw = zgw or {}
zgw.GoldWasher = zgw.GoldWasher or {}

function zgw.GoldWasher.GetTravelTime(pos01,pos2)
    local time = pos01:Distance(pos2)

    time = time / 25

    local Speed = 1

    time = time / Speed

    return time
end

if SERVER then

    util.AddNetworkString("zgw_GoldWasher_task")
    function zgw.GoldWasher.CreateVisual(GoldWasher,start_Pos,end_Pos)
        net.Start("zgw_GoldWasher_task")
        net.WriteEntity(GoldWasher)
        net.WriteVector(start_Pos)
        net.WriteVector(end_Pos)
        net.SendPVS(GoldWasher:GetPos())
    end

    util.AddNetworkString("zgw_GoldWasher_Notify")
    function zgw.GoldWasher.CreateNotify(GoldWasher,pos,amount)
        net.Start("zgw_GoldWasher_Notify")
        net.WriteVector(pos)
        net.WriteInt(amount,16)
        net.SendPVS(GoldWasher:GetPos())
    end
end

if CLIENT then

    zgw.GoldWasherTasks = zgw.GoldWasherTasks or {}

    net.Receive("zgw_GoldWasher_task", function(len)
        local ent = net.ReadEntity()
        local spos = net.ReadVector()
        local epos = net.ReadVector()

        if spos and epos and IsValid(ent) then
            zgw.GoldWasher.AddTask(ent,spos,epos)
        end
    end)

    function zgw.GoldWasher.AddTask(GoldWasher,start_pos,end_pos)
        local TimeToTarget = zgw.GoldWasher.GetTravelTime(GoldWasher:LocalToWorld(start_pos),GoldWasher:LocalToWorld(end_pos))

        local numID = start_pos:Length() + GoldWasher:EntIndex() + math.Round(CurTime()) + math.random(9999) + math.random(9999)

        local data = {

            Junk_ent = nil,

            start_time = CurTime(),

            travel_time = TimeToTarget,

            start_pos = start_pos,

            end_pos = end_pos,

            task_num = numID,

            GoldWasher = GoldWasher,
        }

        if math.random(10) > 5 then
            zgw.GoldWasher.CreateStones(GoldWasher)
        end

        table.insert(zgw.GoldWasherTasks,data)
    end

    local function CreateClientModel(model,pos,scale)
        local ent = ents.CreateClientProp()
        ent:SetPos(pos)
        ent:SetModel(zclib.CacheModel(model))
        ent:SetAngles(Angle(0, 0, 0))
        ent:SetNoDraw(true)
        ent:Spawn()
        ent:Activate()
        ent:SetModelScale(scale)
        return ent
    end

    function zgw.GoldWasher.UnitLogic(data)
        if data.start_pos == nil then return end
        if data.end_pos == nil then return end

        if IsValid(data.Junk_ent) then

            local dest_time = data.start_time + data.travel_time

            local time_dif = math.Clamp(dest_time - CurTime(),0,100)

            local fract = math.Clamp((1 / data.travel_time) * time_dif, 0, 1)
            fract = 1 - fract

            local startPos, endPos = data.GoldWasher:LocalToWorld(data.start_pos), data.GoldWasher:LocalToWorld(data.end_pos)

            local _pos = LerpVector(fract, startPos,endPos)

            local flyDir = data.Junk_ent:GetPos() - _pos
            flyDir = flyDir:Angle()
            flyDir:RotateAroundAxis(flyDir:Up(),180)
            local rot = (math.Round(CurTime() % 360,2) * 200) + data.task_num
            data.Junk_ent:SetAngles(Angle(rot,flyDir.y,rot))

            local scale = data.Junk_ent.DefaultScale
            scale = data.Junk_ent.DefaultScale - (scale / 1) * fract
            data.Junk_ent:SetModelScale(0.25 + scale)

            data.Junk_ent:SetPos(_pos)

            data.Junk_ent:SetNoDraw(false)
        else

            data.Junk_ent = CreateClientModel("models/zerochain/props_goldwash/zgw_dirtjunk.mdl",data.GoldWasher:LocalToWorld(data.start_pos) ,0.5)

            local bound_min,bound_max = data.Junk_ent:GetModelBounds()
            local size = bound_max - bound_min
            size = size:Length()
            local scale = 7 / size

            scale = scale * math.Rand(0.9,1.2)

            data.Junk_ent.DefaultScale = scale
            data.Junk_ent:SetModelScale(data.Junk_ent.DefaultScale)

            data.Junk_ent.UnitID = math.random(9999)
        end
    end

    function zgw.GoldWasher.KillTask(id)
        local data = zgw.GoldWasherTasks[id]
        if data and IsValid(data.Junk_ent) then
            SafeRemoveEntity(data.Junk_ent)
        end

        zgw.GoldWasherTasks[id] = nil
    end

    zclib.Hook.Add("Think", "GoldWasher", function()
        local lp = LocalPlayer()
        if not IsValid(lp) then return end
        local lpPos = lp:GetPos()
        local now = CurTime()

        for key, data in pairs(zgw.GoldWasherTasks) do

            if not IsValid(data.GoldWasher) then
                zgw.GoldWasher.KillTask(key)
                continue
            end

            if data == nil or data.start_pos == nil or data.end_pos == nil then
                zgw.GoldWasher.KillTask(key)
                continue
            end

            if IsValid(data.Junk_ent) and lpPos:DistToSqr(data.Junk_ent:GetPos()) > 9000000 then
                zgw.GoldWasher.KillTask(key)
                continue
            end

            if data and (data.start_time + data.travel_time) > now then
                zgw.GoldWasher.UnitLogic(data)
            else
                if IsValid(data.Junk_ent) then
                    SafeRemoveEntity(data.Junk_ent)
                end
                zgw.GoldWasher.KillTask(key)
            end
        end
    end)
end

