-- oink.industries
-- lua source: addons/mutiny/lua/zmlab2/ventilation/cl_vent.lua
if not CLIENT then return end
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local AngMeta = FindMetaTable("Angle")
local EntGetPos = EntMeta.GetPos
local EntLocalToWorld = EntMeta.LocalToWorld
local VecDistToSqr = VecMeta.DistToSqr
local EntGetVelocity = EntMeta.GetVelocity
local VecLength = VecMeta.Length
local AngForward = AngMeta.Forward
local AngRight = AngMeta.Right
local AngUp = AngMeta.Up
local EntEyePos = EntMeta.EyePos
local IsValid = IsValid
local LocalPlayer = LocalPlayer
zmlab2 = zmlab2 or {}
zmlab2.Ventilation = zmlab2.Ventilation or {}

function zmlab2.Ventilation.Initialize(Ventilation)

end

function zmlab2.Ventilation.OnThink(Ventilation)
    if zclib.util.InDistance(EntGetPos(LocalPlayer()),EntGetPos(Ventilation), 1000) and IsValid(Ventilation:GetOutput()) then

        if Ventilation:GetIsVenting() == true and (Ventilation.NextEffect == nil or Ventilation.NextEffect < CurTime()) then
            local time = Ventilation:GetLastPollutionMove() + 3
            if CurTime() < time then
                zclib.Effect.ParticleEffectAttach("zmlab2_vent_poision", PATTACH_POINT_FOLLOW, Ventilation.Output, 2)
            else
                zclib.Effect.ParticleEffectAttach("zmlab2_vent_clean", PATTACH_POINT_FOLLOW, Ventilation.Output, 2)
            end

            Ventilation.NextEffect = CurTime() + 0.5
        end

        if zmlab2.Ventilation.List[Ventilation:EntIndex()] == nil then
            zmlab2.Ventilation.AddPipeRender(Ventilation)
        end
    else
        if zmlab2.Ventilation.List[Ventilation:EntIndex()] then
            zmlab2.Ventilation.RemovePipeRender(Ventilation:EntIndex())
        end
    end
end

function zmlab2.Ventilation.OnRemove(Ventilation)
    zmlab2.Ventilation.RemoveClientModel(Ventilation)
    Ventilation:StopSound("zmlab2_machine_ventilation")
end

local ScreenData = {
    pos = Vector(-4.9,11,30.8),
    ang = Angle(0, 180, 90),
    x = 0,
    y = 0,
    w = 155,
    h = 90,
    pages = {
        [0] = function(Ventilation)
            zmlab2.Interface.DrawButton(0, 0, 130, 60, zmlab2.language["Disabled"], Ventilation:OnStart(LocalPlayer()))

            draw.RoundedBox(15, 39, 63,30,30, zclib.colors["black_a200"])
            surface.SetDrawColor(zmlab2.colors["red02"])
            surface.SetMaterial(zclib.Materials.Get("radial_shadow"))
            surface.DrawTexturedRect(29, 55,50,50)
        end,
        [1] = function(Ventilation)
            zmlab2.Interface.DrawButton(0, 0, 130, 60, zmlab2.language["Enabled"], Ventilation:OnStart(LocalPlayer()))

            draw.RoundedBox(15, 39, 63,30,30, zclib.colors["black_a200"])
            surface.SetDrawColor(color_green)
            surface.SetMaterial(zclib.Materials.Get("radial_shadow"))
            surface.DrawTexturedRect(29, 55,50,50)
        end,
    }
}

function zmlab2.Ventilation.Draw(Ventilation)

    zclib.util.LoopedSound(Ventilation, "zmlab2_machine_ventilation", Ventilation:GetIsVenting())

    if zclib.util.InDistance(EntGetPos(Ventilation), EntGetPos(LocalPlayer()), 2500) then

        zmlab2.Interface.Draw(Ventilation,ScreenData)

        zclib.VibrationSystem.Run(Ventilation,Ventilation:GetProcessState() == 1,0.7)
    end
end

zmlab2.Ventilation.List = zmlab2.Ventilation.List or {}

function zmlab2.Ventilation.AddPipeRender(Ventilation)

    zmlab2.Ventilation.List[Ventilation:EntIndex()] = Ventilation

    zclib.Hook.Add("Think", "zmlab2_Ventilation", function() zmlab2.Ventilation.PipeRender() end)
end

function zmlab2.Ventilation.RemovePipeRender(EntIndex)
    zmlab2.Ventilation.List[EntIndex] = nil
end

function zmlab2.Ventilation.PipeRender()

    if zmlab2.Ventilation.List == nil or table.Count(zmlab2.Ventilation.List) <= 0 then
        zclib.Hook.Remove("Think", "zmlab2_Ventilation")
        return
    end

    for k,v in pairs(zmlab2.Ventilation.List) do
        if not IsValid(v) then
            zmlab2.Ventilation.RemovePipeRender(k)
            continue
        end
        zmlab2.Ventilation.DrawPipe(v)
    end
end

local gravity = Vector(0, 0, -0.5)
local damping = 0.5
local Length = 14

local function Pipe_GetLinePoints(Ventilation,attach,r_start,r_end)

    if Ventilation.LinePoints == nil then
        Ventilation.LinePoints = zclib.Rope.Setup(Length, r_start)
    end

    if Ventilation.LinePoints and table.Count(Ventilation.LinePoints) > 0 then

        zclib.Rope.Update(Ventilation.LinePoints, r_start, r_end, Length, gravity, damping)

        if Ventilation.Pipe_MidPos then
            for k,v in pairs(Ventilation.LinePoints) do
                v.position = Vector(v.position.x, v.position.y, math.Clamp(v.position.z, Ventilation.Pipe_MidPos.z, 99999999))
            end
        end

        Ventilation.LinePoints[1].position = r_start - AngUp(attach.Ang) * 5
        Ventilation.LinePoints[2].position = r_start - AngUp(attach.Ang) * 3

        Ventilation.LinePoints[Length - 1].position = r_end + Ventilation.Output:GetForward() * 15
        Ventilation.LinePoints[Length].position = r_end
    end
end

local function Pipe_GetMidPoint(Ventilation)
    local speed = VecLength(EntGetVelocity(Ventilation.Output))
    if speed > 0 then
        Ventilation.Pipe_MidPos = nil
    else

        if Ventilation.Pipe_MidPos == nil then

            local vent_pos = EntGetPos(Ventilation)
            local output_pos = EntGetPos(Ventilation.Output)

            if math.abs(output_pos.z - vent_pos.z) < 100 then
                local midPos = (EntGetPos(Ventilation.Output) + vent_pos) / 2
                midPos = Vector(midPos.x,midPos.y,math.Clamp(midPos.z,vent_pos.z,99999999999999))

                local c_trace = zclib.util.TraceLine({
                    start = midPos,
                    endpos = midPos - Vector(0,0,10000),
                    mask = MASK_SOLID_BRUSHONLY,
                }, "Pipe_MidPosTracer")

                if c_trace.Hit and c_trace.HitPos then
                    Ventilation.Pipe_MidPos = Vector(c_trace.HitPos.x,c_trace.HitPos.y,midPos.z)
                end
            end
        end
    end
end

local function Pipe_GetLineAngles(Ventilation)
    if Ventilation.LineAngles == nil then
        Ventilation.LineAngles = {}
    end

    for point = 0, Length do
        if Ventilation.LinePoints[point] then
            local pos = Ventilation.LinePoints[point].position
            local ang = (EntGetPos(Ventilation) - EntGetPos(Ventilation.Output)):Angle()

            if Ventilation.LinePoints[point - 1] then
                ang = (pos - Ventilation.LinePoints[point-1].position):Angle()
                ang:RotateAroundAxis(AngRight(ang),-90)
            end

            Ventilation.LineAngles[point] = ang
        end
    end
end

function zmlab2.Ventilation.DrawPipe(Ventilation)

    if zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(Ventilation), 2000) and Ventilation:GetAttachment(1) then

        if not IsValid(Ventilation.PipeModel) then
            zmlab2.Ventilation.CreateClientModel(Ventilation)
        else

            if not IsValid(Ventilation.Output) then
                Ventilation.Output = Ventilation:GetOutput()
            else

                Pipe_GetMidPoint(Ventilation)

                local attach = Ventilation:GetAttachment(1)
                local r_start = EntGetPos(Ventilation)
                if attach then r_start = attach.Pos end

                local output_attach = Ventilation.Output:GetAttachment(1)
                local r_end = EntGetPos(Ventilation.Output)
                if output_attach then r_end = output_attach.Pos end

                Pipe_GetLinePoints(Ventilation,attach,r_start,r_end)

                Pipe_GetLineAngles(Ventilation)

                if output_attach then
                    local last_ang = output_attach.Ang
                    last_ang:RotateAroundAxis(AngRight(last_ang),180)
                    last_ang:RotateAroundAxis(AngUp(last_ang),-90)

                    Ventilation.LineAngles[Length - 1] = output_attach.Ang
                    Ventilation.LineAngles[Length] = output_attach.Ang
                end
            end

            Ventilation.PipeModel:SetPos(EntEyePos(LocalPlayer()))
        end
    else
        zmlab2.Ventilation.RemoveClientModel(Ventilation)
    end
end

function zmlab2.Ventilation.RemoveClientModel(Ventilation)
    if IsValid(Ventilation.PipeModel) then
        zclib.ClientModel.Remove(Ventilation.PipeModel)
        zclib.Debug("zmlab2.Ventilation.RemoveClientModel")
        Ventilation.PipeModel = nil
    end

    Ventilation.Output = nil
end

function zmlab2.Ventilation.CreateClientModel(Ventilation)

    local ent = zclib.ClientModel.AddProp()
    if not IsValid(ent) then return end
    ent:SetModel("models/zerochain/props_methlab/zmlab2_pipe_vent.mdl")
    ent:SetAngles(Ventilation:LocalToWorldAngles(angle_zero))
    ent:SetPos(EntLocalToWorld(Ventilation, vector_origin))
    ent:Spawn()
    ent:SetParent(Ventilation)
    ent:SetRenderMode(RENDERMODE_TRANSCOLOR)
    Ventilation.PipeModel = ent
    zclib.Debug("zmlab2.Ventilation.CreateClientModel")

    local CallBackID = ent:AddCallback("BuildBonePositions", function(pipe, numbones)
        for i = 0, numbones - 1 do
            local mat = pipe:GetBoneMatrix(i)
            if not mat then continue end

            if Ventilation.LineAngles and Ventilation.LineAngles[i + 1] then
                mat:SetAngles(Ventilation.LineAngles[i + 1])
            end

            if Ventilation.LinePoints and Ventilation.LinePoints[i + 1] then
                mat:SetTranslation(Ventilation.LinePoints[i + 1].position)
            end

            pipe:SetBoneMatrix(i, mat)
        end
    end)

    ent:CallOnRemove("Remove_BuildBonePositions_Callback_" .. math.random(99999999), function(pipe)

        pipe:RemoveCallback("BuildBonePositions", CallBackID)
    end)
end

