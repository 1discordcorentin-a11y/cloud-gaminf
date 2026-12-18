-- oink.industries
-- lua source: addons/mutiny/lua/zclib/generic/cl_itemshooter.lua
if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local AngMeta = FindMetaTable("Angle")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local VecLength = VecMeta.Length
local AngRight = AngMeta.Right
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zclib = zclib or {}
zclib.ItemShooter = zclib.ItemShooter or {}

zclib.ItemShooter.Items = zclib.ItemShooter.Items or {}

function zclib.ItemShooter.Add(from,to,time,OnEntityCreated,ThrowSound,DestinationSound,EntityTrail,OnEntityRemoved)

    zclib.Sound.EmitFromPosition(from,ThrowSound or "throw")

    local data = {

        start_time = CurTime(),

        travel_time = time,

        from = from,

        to = to,

        OnEntityCreated = OnEntityCreated,

		OnEntityRemoved = OnEntityRemoved,

		DestinationSound = DestinationSound,

		EntityTrail = EntityTrail,
    }

    table.insert(zclib.ItemShooter.Items,data)

    zclib.ItemShooter.Start()
end

function zclib.ItemShooter.Start()
    zclib.Hook.Remove("Think", "ItemShooter")
    zclib.Hook.Add("Think", "ItemShooter", function()
        zclib.ItemShooter.Logic()
    end)
end

function zclib.ItemShooter.Stop()
    zclib.Hook.Remove("Think", "ItemShooter")
end

function zclib.ItemShooter.Logic()
    for k, v in pairs(zclib.ItemShooter.Items) do
        if v and (v.start_time + v.travel_time) > CurTime() then
            zclib.ItemShooter.ItemLogic(v)
        else
            if IsValid(v.item_ent) then
                zclib.ClientModel.Remove(v.item_ent)
                v.item_ent = nil
            end

			if v.OnEntityRemoved then pcall(v.OnEntityRemoved,v.item_ent,v.to) end

            zclib.Sound.EmitFromPosition(v.to,v.DestinationSound or "inv_add")

            zclib.ItemShooter.Items[k] = nil
        end
    end

    if table.Count(zclib.ItemShooter.Items) <= 0 then
        zclib.ItemShooter.Stop()
    end
end

function zclib.ItemShooter.ItemLogic(data)
    if IsValid(data.item_ent) then

        local dest_time = data.start_time + data.travel_time

        local time_dif = math.Clamp(dest_time - CurTime(),0,100)

        if time_dif < 0.005 then
            data.item_ent:StopParticles()
        end

        local fract = math.Clamp((1 / data.travel_time) * time_dif, 0, 1)

        fract = 1 - fract

        local startPos, endPos = data.from , data.to

        local _pos = LerpVector(fract, startPos,endPos)

        local dist = VecDistToSqr(startPos, endPos)
        local max_height = math.Clamp((15 / 15000) * dist,1,50)
        local height = max_height
        if fract < 0.5 then
            height = height * math.EaseInOut((1 / 0.5) * fract, 0, 1)
        else
            height = height * math.EaseInOut(1 - (1 / 0.5) * (fract - 0.5), 0,1)
        end
        _pos = _pos + Vector(0,0,height)

        local flyDir = EntGetPos(data.item_ent) - endPos
        flyDir = flyDir:Angle()
        flyDir:RotateAroundAxis(AngRight(flyDir),180)

        local rot = math.Round(CurTime() % 360,2) * 300

        data.item_ent:SetAngles(Angle(rot,flyDir.y,rot))

        data.item_ent:SetPos(_pos)
    else
        data.item_ent = zclib.ClientModel.AddProp()
        if IsValid(data.item_ent) then
            data.item_ent:SetModel("models/props_junk/PopCan01a.mdl")
            data.item_ent:SetPos(data.from)

            local bound_min,bound_max = data.item_ent:GetModelBounds()
            local size = bound_max - bound_min
            size = VecLength(size)
            local scale = 3 / size
            data.item_ent:SetModelScale(scale)

            pcall(data.OnEntityCreated,data.item_ent)

            zclib.Effect.ParticleEffectAttach(data.EntityTrail or "zclib_item_trail01", PATTACH_POINT_FOLLOW, data.item_ent, 0)
        end
    end
end

