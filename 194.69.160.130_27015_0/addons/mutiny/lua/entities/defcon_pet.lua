-- oink.industries
-- lua source: addons/mutiny/lua/entities/defcon_pet.lua
local CurTime = CurTime
local RealTime = RealTime
local FrameTime = FrameTime
local LocalToWorld = LocalToWorld
local math = math
local Angle = Angle
local Vector = Vector
local util = util
local LerpAngle = LerpAngle
local LerpVector = LerpVector
local Lerp = Lerp
local IsValid = IsValid

local followRotation = CreateClientConVar("pet_follow_rotation", 0)

AddCSLuaFile()

ENT.Type = "anim"
ENT.PrintName = "A pet"
ENT.Category = "Defcon Entities"

ENT.Spawnable = false
ENT.AdminOnly = true

if SERVER then return end

ENT.RenderGroup = RENDERGROUP_BOTH

function ENT:Initialize()
    if self.DPetTable then
        self.DPetTable = table.Copy(self.DPetTable)
    end
    self.localPlayer = LocalPlayer()
end

function ENT:FindPetSequence(seqData)
    local name = type(seqData) == "table" and seqData.Name or seqData
    if type(name) ~= "string" then return -1 end
    local entTable = self:GetTable()
    local model = self:GetModel()
    if entTable.SequenceModel ~= model or not entTable.SequenceCache then
        entTable.SequenceModel = model
        entTable.SequenceCache = {}
        entTable.ActivePetSequence = nil
    end
    local id = entTable.SequenceCache[name]
    if id == nil then
        id = self:LookupSequence(name)
        entTable.SequenceCache[name] = id or -1
    end
    return id or -1
end

function ENT:ChoosePetSequence(sequences, random, previous)
    if not sequences then return end
    if sequences.Name then return sequences end
    local choices = {}
    for i = 1, #sequences do
        local seqData = sequences[i]
        if self:FindPetSequence(seqData) >= 0 and (not random or seqData.Name ~= previous) then
            choices[#choices + 1] = seqData
        end
    end
    if #choices == 0 then return sequences[1] end
    return choices[random and math.random(#choices) or 1]
end

function ENT:SetPetSequence(seqData, restart)
    local id = self:FindPetSequence(seqData)
    if id < 0 then
        local sequences = self.DPetTable and self.DPetTable.Sequences
        seqData = sequences and self:ChoosePetSequence(sequences.Idle, false)
        id = self:FindPetSequence(seqData)
    end
    if id < 0 then
        seqData = { Name = "idle", Speed = 1 }
        id = self:FindPetSequence(seqData)
    end
    if id < 0 then
        if (self:GetSequenceCount() or 0) <= 0 then
            self.SequenceCache = nil
            return
        end
        id = 0
    end
    local entTable = self:GetTable()
    if entTable.ActivePetSequence ~= id or self:GetSequence() ~= id or restart then
        self:SetSequence(id)
        self:SetCycle(0)
        entTable.ActivePetSequence = id
    end
    return id, seqData
end

function ENT:PlayPetSequence(seqData, restart)
    local id, resolved = self:SetPetSequence(seqData, restart)
    if not id then return end
    local speed = resolved.Speed or 1
    if resolved.Rate then
        speed = resolved.Rate / math.max(self:SequenceDuration(id), 0.1)
    end
    local cycle = self:GetCycle() + FrameTime() * speed
    self:SetCycle(resolved.Loop == false and math.min(cycle, 0.999) or cycle % 1)
end

function ENT:GetPetIdleSequence(random, previous)
    local sequences = self.DPetTable.Sequences
    local flying = self:IsFlying()
    return self:ChoosePetSequence(flying and (sequences.FlyIdle or flying) or sequences.Idle, random, previous)
end

function ENT:SetPetGroundState(key)
    local entTable = self:GetTable()
    local tbl = entTable.DPetTable
    local data = tbl.RandomGround and tbl.RandomGround[key]
    if not data then return end
    if key == "Fly" and self:FindPetSequence(tbl.Sequences.Fly) < 0 then
        key = "Grounded"
        data = tbl.RandomGround[key]
        if not data then return end
    end
    entTable.RandomState = key == "Fly" and key or nil
    entTable.RandomStateSet = key == "Fly" and RealTime() or nil
    entTable.PlayingIdle = nil
    tbl.GroundCheck = key == "Grounded"
    tbl.Offset = data.Offset
    tbl.FollowSpeed = data.FollowSpeed
end

local fadeRange = 55
local fadeSlack = 1.15

function ENT:UpdateViewFade(ft)
    local eye = EyePos()
    local fwd = EyeVector()
    local diff = self:WorldSpaceCenter() - eye
    local along = diff:Dot(fwd)
    local target = 1

    if along > 0 then
        local radius = (self:BoundingRadius() or 0) * (self:GetModelScale() or 1)
        if radius > 0 then
            local perp = (diff - fwd * along):Length()
            local nearness = math.Clamp((diff:Length() - radius) / fadeRange, 0, 1)
            local offAxis = math.Clamp(perp / (radius * fadeSlack), 0, 1)
            target = math.max(nearness, offAxis)
        end
    end

    self.DPets_ViewFade = math.Approach(self.DPets_ViewFade or 1, target, ft * 5)
end

function ENT:Draw()
    if (self.DPets_ViewFade or 1) < 1 then return end
    local finish = MUTINY_HALLOWEEN_PET_FINISH
    if not (finish and finish.Draw(self, 1)) then self:DrawModel() end
    local fx = DPets.OnPetDraw
    if fx then fx(self) end
end

function ENT:DrawTranslucent()
    local a = self.DPets_ViewFade or 1
    if a >= 1 or a <= 0.01 then return end
    render.SetBlend(a)
    local finish = MUTINY_HALLOWEEN_PET_FINISH
    if not (finish and finish.Draw(self, a)) then self:DrawModel() end
    render.SetBlend(1)
    local fx = DPets.OnPetDraw
    if fx then fx(self) end
end

local traceMin, traceMax = Vector(-10, -10, 0), Vector(10, 10, 10)

function ENT:IsFlying()
    local entTable = self:GetTable()
    local tbl = entTable.DPetTable
    if (tbl.AlwaysFlying or entTable.RandomState == "Fly") and self:FindPetSequence(tbl.Sequences.Fly) >= 0 then
        return tbl.Sequences.Fly
    end
end

function ENT:DoFunny()
    local ft = FrameTime()
    local entTable = self:GetTable()
    local tbl = entTable.DPetTable
    local realTime = RealTime()
    local curPos = self:GetPos()

    if not entTable.Funny then
        entTable.Funny = {
            What = tbl.Funny[math.random(1, #tbl.Funny)],
            Start = realTime,
            End = realTime + math.random(5, 10),
            RememberPosition = curPos,
            RememberOwnerPosition = entTable.Owner:GetPos()
        }
        self:SetCycle(0)
        return
    end

    if realTime >= entTable.Funny.End or entTable.Funny.RememberOwnerPosition ~= entTable.Owner:GetPos() then
        entTable.Funny = nil
        entTable.AddAngle = nil
        return
    end

    if tbl.GroundCheck then
        if entTable.Funny.What == DPets.Funny.Jumping then
            entTable.Funny.Jump = (entTable.Funny.Jump or 0) + ft * 5
            local oldZ = curPos.z
            local sin = math.abs(math.sin(entTable.Funny.Jump))
            curPos.z = entTable.Funny.RememberPosition.z + sin * 20
            local seqData = tbl.Sequences.Jump
            self:SetPetSequence(seqData)

            if curPos.z > oldZ then
                self:SetCycle(sin / 2)
            else
                self:SetCycle(0.5 + (0.5 - sin / 2))
            end

            self:SetPos(curPos)
        elseif entTable.Funny.What == DPets.Funny.Spinning then
            self:SetPos(entTable.Funny.RememberPosition + Vector(math.sin(realTime * 10), math.cos(realTime * 10)))
            local seqData = tbl.Sequences.Idle[1]
            self:SetPetSequence(seqData)
            self:SetCycle(0)
        elseif entTable.Funny.What == DPets.Funny.RunningAround then
            entTable.Funny.Walkaround = math.Remap(realTime, entTable.Funny.Start or 0, entTable.Funny.End, 0, 0.76)
            self:SetPos(LerpVector(ft * 2, curPos, self:GetOwnerOrigin() + Vector(math.sin(entTable.Funny.Walkaround * 10) * 50, math.cos(entTable.Funny.Walkaround * 10) * 50)))
            local seqData = tbl.Sequences.Walk
            self:PlayPetSequence(seqData)
        end
    else
        if entTable.Funny.What == DPets.Funny.Jumping then
            entTable.Funny.Jump = (entTable.Funny.Jump or 0) + ft * 5
            local oldZ = curPos.z
            local sin = math.sin(entTable.Funny.Jump)
            curPos.z = entTable.Funny.RememberPosition.z + sin * 10
            self:SetPos(curPos)
        elseif entTable.Funny.What == DPets.Funny.Spinning then
            entTable.AddAngle = (entTable.AddAngle or Angle()) + Angle(math.sin(realTime), math.cos(realTime), -math.cos(realTime)) * ft * 100
        elseif entTable.Funny.What == DPets.Funny.RunningAround then
            entTable.Funny.Walkaround = math.Remap(realTime, entTable.Funny.Start or 0, entTable.Funny.End, 0, 1)
            self:SetPos(LerpVector(ft * 2, curPos, self:GetOwnerOrigin() + Vector(math.sin(entTable.Funny.Walkaround * 10) * 50, math.cos(entTable.Funny.Walkaround * 10) * 50, math.cos(entTable.Funny.Walkaround * 20) * 10)))
            local seqData = self:IsFlying() or tbl.Sequences.Walk
            self:PlayPetSequence(seqData)
        end
    end
end

function ENT:DoIdle()
    local realTime = RealTime()
    local entTable = self:GetTable()
    local flying = self:IsFlying() ~= nil
    local previousIdle = entTable.PlayingIdle

    if entTable.PlayingIdle and (realTime >= entTable.PlayingIdle.End or entTable.PlayingIdle.Flying ~= flying) then
        entTable.PlayingIdle = nil
    end

    if not entTable.PlayingIdle then
        local seqData
        if entTable.DPetTable.Haunted then
            local calm = self:GetPetIdleSequence(false)
            if not calm then return end
            if previousIdle and previousIdle.HauntedCalm and previousIdle.Flying == flying
                and realTime >= previousIdle.End then
                local sequences = entTable.DPetTable.Sequences
                local source = flying and (sequences.FlyIdle or sequences.Fly) or sequences.Idle
                local gestures = {}
                for _, candidate in ipairs(source.Name and { source } or source) do
                    if candidate.Name ~= calm.Name and self:FindPetSequence(candidate) >= 0 then
                        gestures[#gestures + 1] = candidate
                    end
                end
                seqData = self:ChoosePetSequence(gestures, true, entTable.LastHauntedGestureName)
                if seqData then entTable.LastHauntedGestureName = seqData.Name end
            end
            if not seqData then
                seqData = table.Copy(calm)
                local id = self:FindPetSequence(calm)
                local duration = id >= 0 and self:SequenceDuration(id) / math.max(calm.Rate or 1, 0.1) or 3
                seqData.Length = math.Clamp(math.ceil(4 / math.max(duration, 0.1)) * duration, 4, 6)
                seqData.HauntedCalm = true
            end
        else
            seqData = self:GetPetIdleSequence(true, entTable.LastIdleName)
        end
        if not seqData then return end
        seqData = table.Copy(seqData)
        local id = self:SetPetSequence(seqData, true)
        if not id then return end
        local length = seqData.Length
        if not length and seqData.Rate then
            length = self:SequenceDuration(id) / math.max(seqData.Rate, 0.1)
        end
        seqData.End = realTime + math.max(length or 5, 0.25)
        seqData.Flying = flying
        entTable.PlayingIdle = seqData
        entTable.LastIdleName = seqData.Name
    end

    self:PlayPetSequence(entTable.PlayingIdle)
end

local anteaterEatSeqs = { "eat_ants", "eating_ants", "eat", "dig", "tongue_flick", "feed" }

function ENT:DoGrassEat()
    local entTable = self:GetTable()
    local id = entTable.GrassEatSeqId
    if id == nil then
        id = -1
        for i = 1, #anteaterEatSeqs do
            local sid = self:LookupSequence(anteaterEatSeqs[i])
            if sid and sid >= 0 then
                id = sid
                break
            end
        end
        entTable.GrassEatSeqId = id
    end
    if id < 0 then return false end
    self:SetSequence(id)
    self:SetCycle((self:GetCycle() + FrameTime() * 0.5) % 1)
    return true
end

function ENT:GetOwnerOrigin()
    local entTable = self:GetTable()
    local tbl = entTable.DPetTable
    if tbl.GroundCheck then
        return entTable.Owner:GetPos()
    else
        local v = tbl.Offset
        local pos = entTable.Owner:GetPos()
        pos.z = pos.z + v.z
        return pos
    end
end

local hullTraceData = {
    mins = traceMin,
    maxs = traceMax,
    mask = MASK_NPCSOLID,
    collisiongroup = COLLISION_GROUP_PLAYER
}

local waterTraceData = {
    mask = MASK_WATER,
    collisiongroup = COLLISION_GROUP_PLAYER
}

local waterTraceStart = Vector()
local waterTraceEnd = Vector()
local followAngle = Angle(0, 0, 0)
local up3 = Vector(0, 0, 3)
local up10 = Vector(0, 0, 10)
local up30 = Vector(0, 0, 30)
local up500 = Vector(0, 0, 500)

function ENT:Think()
    local ft = FrameTime()
    local entTable = self:GetTable()
    local owner = entTable.Owner

    if not IsValid(owner) then
        self:Remove()
        return
    end

    if not owner:Alive() then
        self:SetNoDraw(true)
        return
    else
        self:SetNoDraw(false)
    end

    self:UpdateViewFade(ft)

    local tbl = entTable.DPetTable
    if not tbl then
        self:Remove()
        return
    end

    if owner:IsDormant() then return end

    local oldPos = self:GetPos()
    local ownerRaw = owner:GetPos()
    local ownerPos = ownerRaw + up3
    local yaw = (owner == entTable.localPlayer and followRotation:GetBool()) and owner:GetAngles().y or 0

    local resting = entTable.RestTr ~= nil and entTable.RestYaw == yaw and entTable.RestOwner == ownerRaw
        and entTable.RestFollow == tbl.FollowSpeed and entTable.RestGround == tbl.GroundCheck and entTable.RestOffset == tbl.Offset
        and not entTable.Funny and not entTable.Jumping and not owner:KeyPressed(IN_JUMP)

    local tr2
    if resting then
        tr2 = entTable.RestTr
    else
        local offset = tbl.Offset
        followAngle.y = yaw
        local wPos = LocalToWorld(offset, angle_zero, ownerPos, followAngle)

        hullTraceData.start = self:GetOwnerOrigin()
        hullTraceData.endpos = wPos
        hullTraceData.filter = owner
        local tr = util.TraceHull(hullTraceData)

        if tbl.GroundCheck then
            hullTraceData.start = tr.HitPos + up30
            hullTraceData.endpos = LerpVector(ft * tbl.FollowSpeed, oldPos, tr.HitPos - up500)
            tr2 = util.TraceHull(hullTraceData)
        else
            hullTraceData.start = tr.HitPos + up10
            hullTraceData.endpos = LerpVector(ft * tbl.FollowSpeed, oldPos, tr.HitPos - up10)
            tr2 = util.TraceHull(hullTraceData)
        end
    end

    local realTime = RealTime()
    local onWater = false
    if not entTable.Funny and not resting then
        local hitPos = tr2.HitPos
        local waterTr = entTable.waterTr
        local lastWaterPos = entTable.waterTracePos
        if not waterTr or realTime >= entTable.nextWaterTrace or not lastWaterPos or hitPos:Distance(lastWaterPos) > 32 then
            waterTraceStart:SetUnpacked(hitPos.x, hitPos.y, ownerPos.z + 500)
            waterTraceEnd:SetUnpacked(hitPos.x, hitPos.y, ownerPos.z - 500)
            waterTraceData.start = waterTraceStart
            waterTraceData.endpos = waterTraceEnd
            waterTraceData.filter = owner
            waterTr = util.TraceLine(waterTraceData)
            entTable.waterTr = waterTr
            entTable.nextWaterTrace = realTime + 0.2

            if lastWaterPos then
                lastWaterPos:Set(hitPos)
            else
                entTable.waterTracePos = Vector(hitPos.x, hitPos.y, hitPos.z)
            end
        end

        if waterTr.Hit and tr2.HitPos.z < waterTr.HitPos.z then
            tr2.HitPos.z = waterTr.HitPos.z - (tbl.Sequences.Water and 25 or 5)
            onWater = true
        end

        self:SetPos(tr2.HitPos)

        if owner:KeyPressed(IN_JUMP) and not entTable.Jumping and tbl.GroundCheck and not onWater then
            entTable.Jumping = {}
            entTable.Jumping.Value = 0
            entTable.Jumping.RememberPosition = tr2.HitPos
        end

        if entTable.Jumping then
            entTable.Jumping.Value = entTable.Jumping.Value + ft * 5

            if entTable.Jumping.Value > math.pi then
                entTable.Jumping = nil
            else
                local curPos = tr2.HitPos
                local sin = math.abs(math.sin(entTable.Jumping.Value))
                curPos.z = entTable.Jumping.RememberPosition.z + sin * 20

                local seqData = tbl.Sequences.Jump
                self:SetPetSequence(seqData)
                self:SetCycle(entTable.Jumping.Value / math.pi)

                self:SetPos(curPos)
            end
        end
    end

    local newPos = self:GetPos()
    local diff = newPos - owner:GetShootPos()
    local isLookingAt = owner:GetAimVector():Dot(diff) / diff:Length() >= 0.95

    local posDiff = newPos - oldPos
    local walkDirection = posDiff:Angle()
    local moved = posDiff:Length()

    if not resting then
        if moved <= 0.02 and not entTable.Funny and not entTable.Jumping then
            entTable.RestTr = tr2
            entTable.RestOwner = ownerRaw
            entTable.RestYaw = yaw
            entTable.RestFollow = tbl.FollowSpeed
            entTable.RestGround = tbl.GroundCheck
            entTable.RestOffset = tbl.Offset
        else
            entTable.RestTr = nil
        end
    end

    if moved > 0.1 then
        walkDirection.x, walkDirection.z = 0, 0
        entTable.WalkAngle = walkDirection

        isLookingAt = false

        entTable.LastMove = realTime
    else
        if isLookingAt then
            local ang = (ownerPos - newPos):Angle()
            ang.x, ang.z = 0, 0
            entTable.LookAngle = ang
        end

        entTable.LastStand = realTime
    end

    if not entTable.LastMove or realTime - entTable.LastMove >= (tbl.IdleDelay or DPets.AFKtime) then
        if not entTable.Jumping then
            if entTable.RandomStateSet and realTime - entTable.RandomStateSet >= 5 then
                self:SetPetGroundState("Grounded")
            end
            if DPets.ConVars.DisableRandomIdle:GetBool() then
                self:PlayPetSequence(self:GetPetIdleSequence(false))
            else
                local ateGrass = false
                if entTable.DPetClass == "anteater" and not entTable.Funny then
                    local pd = DPets.PlayerData[owner:EntIndex()]
                    if pd and pd.DPets_OnGrass == "1" then
                        ateGrass = self:DoGrassEat()
                        if ateGrass then
                            entTable.PlayingIdle = nil
                            isLookingAt = false
                        end
                    end
                end
                if not ateGrass then
                    if tbl.Funny and not entTable.PlayingIdle then
                        if entTable.Funny or math.random(100) <= 2 then
                            self:DoFunny()
                        else
                            self:DoIdle()
                            isLookingAt = false
                        end
                    else
                        self:DoIdle()
                        isLookingAt = false
                    end
                end
            end
        end

        entTable.RunSeq = nil
    elseif entTable.LastMove and realTime - entTable.LastMove == 0 then
        entTable.PlayingIdle = nil
        if not entTable.Jumping then
            if (realTime - (entTable.LastStand or realTime)) >= 2 and not entTable.RunSeq then
                entTable.RunSeq = self:ChoosePetSequence(tbl.Sequences.Run, not DPets.ConVars.DisableRandomIdle:GetBool()) or tbl.Sequences.Walk

                if tbl.RandomGround then
                    local _, key = table.Random(tbl.RandomGround)
                    self:SetPetGroundState(key)
                end
            end

            local seqData = self:IsFlying() or (onWater and not tr2.Hit and tbl.Sequences.Water) or ((not tr2.Hit and not onWater) and tbl.GroundCheck) and (tbl.Sequences.Jump) or (entTable.RunSeq or tbl.Sequences.Walk)
            if (tr2.Hit or onWater) or not tbl.GroundCheck then
                self:PlayPetSequence(seqData)
            else
                self:SetPetSequence(seqData)
                self:SetCycle(Lerp(ft * 2, self:GetCycle(), tbl.Sequences.Jump and tbl.Sequences.Jump.Grounded or 0.7))
            end
        end
    else
        if not entTable.Jumping then
            entTable.PlayingIdle = nil
            entTable.Funny = nil
            entTable.AddAngle = nil

            self:PlayPetSequence(self:GetPetIdleSequence(false))
        end

        entTable.RunSeq = nil
    end

    if entTable.Funny then
        newPos = self:GetPos()
        posDiff = newPos - oldPos

        walkDirection = posDiff:Angle()
        walkDirection.x, walkDirection.z = 0, 0
        entTable.WalkAngle = walkDirection
        isLookingAt = false
    end

    self:SetAngles(LerpAngle(ft * 20, self:GetAngles(), entTable.AddAngle or isLookingAt and entTable.LookAngle or entTable.WalkAngle or angle_zero))
end

