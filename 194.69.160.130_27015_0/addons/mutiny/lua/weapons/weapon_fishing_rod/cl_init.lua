-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_fishing_rod/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local EntGetClass = EntMeta.GetClass
local VecDistToSqr = VecMeta.DistToSqr
local VecLength = VecMeta.Length
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local pairs = pairs
local ipairs = ipairs
local CurTime = CurTime
local FrameTime = FrameTime

local ClientFish = {}
local FishModels = {}

local function CreateClientFish(fishID, spawnPos, angle, fishName, fishRarity, isBaitFish)
    local wep = PlyGetActiveWeapon(LocalPlayer())
    if not IsValid(wep) or EntGetClass(wep) ~= "weapon_fishing_rod" then return end

    local bobber = wep:GetBobber()
    if not IsValid(bobber) then return end

    local fishInfo = FISHING.FishIndex and FISHING.FishIndex[fishName]
    if not fishInfo and FISHING.COTDSpeciesIndex then
        fishInfo = FISHING.COTDSpeciesIndex[fishName]
    end
    local modelPath = fishInfo and fishInfo.model or FISHING.DefaultFishModel
    local model = ClientsideModel(modelPath, RENDERGROUP_OPAQUE)
    if not IsValid(model) then return end

    model:SetPos(spawnPos)
    model:SetAngles(Angle(0, angle + 180, 0))
    local fishScale = (fishInfo and fishInfo.scale and fishInfo.scale > 1) and fishInfo.scale or 1
    model:SetModelScale(fishScale)

    local bobberPos = EntGetPos(bobber)
    local bed = util.TraceLine({
        start = bobberPos,
        endpos = bobberPos - Vector(0, 0, 200),
        mask = MASK_SOLID_BRUSHONLY
    })
    local deepest = math.max(8, (bed.Hit and (bobberPos.z - bed.HitPos.z) or 200) - 8)

    local fish = {
        id = fishID,
        model = model,
        name = fishName,
        rarity = fishRarity,
        isBaitFish = isBaitFish,
        remote = not isBaitFish,
        bobber = bobber,
        spawnTime = CurTime(),

        pos = spawnPos,
        vel = Vector(0, 0, 0),
        netPos = spawnPos,
        netVel = Vector(0, 0, 0),
        netTime = CurTime(),
        swimSpeed = math.Rand(30, 60),
        currentDirection = Angle(0, angle + 180, 0):Forward(),
        targetDirection = Angle(0, angle + 180, 0):Forward(),
        directionLerpSpeed = 2,
        swimDepth = -math.Rand(math.min(15, deepest), math.min(40, deepest)),
        depthVariation = 0,
        swimCycle = 0,

        state = isBaitFish and "approaching" or "swimming",
        nextDirectionChange = CurTime() + math.Rand(1, 3),
        timeNearBobber = 0,
        hooked = false,

        investigateStartTime = 0,
        investigateDuration = math.Rand(3, 8),
        approachSpeed = math.Rand(40, 70),
        leaveSpeed = math.Rand(80, 120),
        wanderRadius = math.Rand(50, 80),
        curiosity = math.Rand(0.2, 0.5),
        shyness = math.Rand(0.4, 0.9),
        minApproachDistance = 60 + (math.Rand(0.4, 0.9) * 60),
        circleAngle = math.Rand(0, 360),
        circleSpeed = math.Rand(1.5, 3),

        swimmingAway = false,
        swimAwayTime = 0,
        leaveDirection = nil
    }

    ClientFish[fishID] = fish
end

local function RemoveClientFish(fishID)
    local fish = ClientFish[fishID]
    if fish then
        if IsValid(fish.model) then
            fish.model:Remove()
        end
        ClientFish[fishID] = nil
    end
end

local function ClearAllClientFish()
    for id, fish in pairs(ClientFish) do
        if IsValid(fish.model) then
            fish.model:Remove()
        end
    end
    ClientFish = {}
end

local function SetFishHooked(fishID)
    local fish = ClientFish[fishID]
    if not fish or fish.isBaitFish then
        fish = nil
        for id, f in pairs(ClientFish) do
            if not f.isBaitFish then
                fish = f
                break
            end
        end
    end
    if not fish then return end

    fish.hooked = true
    fish.state = "biting"

    if IsValid(fish.bobber) then
        sound.Play("ambient/water/water_splash1.wav", EntGetPos(fish.bobber), 75, 100, 1)
    end
end

local function UpdateRemoteFish(fish, dt)
    if not IsValid(fish.bobber) then
        return false
    end

    local age = CurTime() - fish.netTime
    if age > 6 then
        return false
    end

    local target = fish.netPos + fish.netVel * math.min(age, 0.25)
    local prev = fish.pos
    fish.pos = LerpVector(math.min(1, dt * 10), fish.pos, target)

    local vel = (fish.pos - prev) / math.max(dt, 0.001)
    fish.vel = LerpVector(math.min(1, dt * 8), fish.vel, vel)
    fish.swimCycle = fish.swimCycle + dt * 2

    if IsValid(fish.model) then
        fish.model:SetPos(fish.pos)

        if fish.vel:Length2DSqr() > 25 then
            local ang = fish.vel:Angle()
            ang.p = 0
            ang.r = math.sin(fish.swimCycle * 3) * 10
            fish.model:SetAngles(ang)
        end
    end

    return true
end

local function UpdateFishBehavior(fish, dt)
    if fish.remote then
        return UpdateRemoteFish(fish, dt)
    end

    if not IsValid(fish.bobber) then
        return false
    end

    local pos = fish.pos
    local bobberPos = EntGetPos(fish.bobber)

    local dx = pos.x - bobberPos.x
    local dy = pos.y - bobberPos.y
    local dist2D = math.sqrt(dx * dx + dy * dy)

    if fish.swimmingAway then
        if CurTime() > fish.swimAwayTime then
            return false
        end
        fish.swimSpeed = math.min(150, fish.swimSpeed + dt * 50)
    end

    fish.swimCycle = fish.swimCycle + dt * 2
    fish.depthVariation = math.sin(fish.swimCycle * 0.5) * 3

    if dist2D > 1000 then
        fish.swimmingAway = true
        fish.swimAwayTime = CurTime() + 2
        fish.targetDirection = Vector(dx, dy, 0):GetNormalized()
    end

    UpdateBaitFishBehavior(fish, pos, bobberPos, dt, dist2D, dx, dy)

    fish.currentDirection = LerpVector(fish.directionLerpSpeed * dt, fish.currentDirection, fish.targetDirection)
    local len = fish.currentDirection:Length()
    if len > 0 then
        fish.currentDirection = fish.currentDirection / len
    end

    local targetVel = fish.currentDirection * fish.swimSpeed
    targetVel.z = fish.depthVariation

    fish.vel = LerpVector(5 * dt, fish.vel, targetVel)
    fish.pos = fish.pos + fish.vel * dt

    local targetZ = bobberPos.z + fish.swimDepth + fish.depthVariation
    fish.pos.z = Lerp(2 * dt, fish.pos.z, targetZ)

    if IsValid(fish.model) then
        fish.model:SetPos(fish.pos)

        local ang = fish.vel:Angle()
        ang.p = 0
        ang.r = math.sin(fish.swimCycle * 3) * 10
        fish.model:SetAngles(ang)
    end

    return true
end

function UpdateBaitFishBehavior(fish, pos, bobberPos, dt, dist2D, dx, dy)
    if fish.state == "approaching" then
        if dist2D > fish.minApproachDistance then
            if dist2D > 0 then
                local toBobberX = -dx / dist2D
                local toBobberY = -dy / dist2D

                if math.random() < 0.95 then
                    local randVec = VectorRand()
                    fish.targetDirection = Vector(toBobberX + randVec.x * 0.15, toBobberY + randVec.y * 0.15, 0)
                else
                    local perpX = -toBobberY
                    local perpY = toBobberX
                    local perpScale = math.Rand(-0.5, 0.5)
                    fish.targetDirection = Vector(toBobberX + perpX * perpScale, toBobberY + perpY * perpScale, 0)
                end
                fish.targetDirection:Normalize()
            end
            fish.swimSpeed = dist2D > 300 and fish.approachSpeed or (fish.approachSpeed * (0.5 + (dist2D / 600)))
        else
            fish.state = "investigating"
            fish.investigateStartTime = CurTime()
        end

    elseif fish.state == "investigating" then
        fish.circleAngle = fish.circleAngle + fish.circleSpeed * dt * 60

        local pattern = math.sin(fish.circleAngle * 1.5) * 0.5 + 0.5
        local radius = fish.minApproachDistance + pattern * fish.wanderRadius * 0.4

        local angleRad = math.rad(fish.circleAngle)
        local targetX = bobberPos.x + math.cos(angleRad) * radius - pos.x
        local targetY = bobberPos.y + math.sin(angleRad) * radius - pos.y

        local tLen = math.sqrt(targetX * targetX + targetY * targetY)
        if tLen > 0 then
            fish.targetDirection = Vector(targetX / tLen, targetY / tLen, 0)
        end

        fish.swimSpeed = 35 + pattern * 25

        if math.random() < 0.015 then
            if math.random() < fish.curiosity then
                if dist2D > 0 then
                    fish.targetDirection = Vector(-dx / dist2D, -dy / dist2D, 0)
                end
                fish.swimSpeed = 70
            else
                fish.state = "leaving"
            end
        end

        if CurTime() - fish.investigateStartTime > fish.investigateDuration then
            fish.state = "leaving"
        end

    elseif fish.state == "leaving" then
        if not fish.leaveDirection then
            if dist2D > 0 then
                local awayX = dx / dist2D
                local awayY = dy / dist2D
                local angle = math.Rand(-60, 60)
                local angleRad = math.rad(angle)
                local cos = math.cos(angleRad)
                local sin = math.sin(angleRad)
                fish.leaveDirection = Vector(awayX * cos - awayY * sin, awayX * sin + awayY * cos, 0)
            else
                fish.leaveDirection = VectorRand()
                fish.leaveDirection.z = 0
            end
        end

        local randVec = VectorRand()
        fish.targetDirection = Vector(fish.leaveDirection.x + randVec.x * 0.05, fish.leaveDirection.y + randVec.y * 0.05, 0)
        fish.targetDirection:Normalize()

        fish.swimSpeed = math.min(fish.leaveSpeed, fish.swimSpeed + dt * 60)

        if dist2D > 800 then
            fish.swimmingAway = true
            fish.swimAwayTime = CurTime() + 2
        end
    end
end

hook.Add("Think", "ClientFishUpdate", function()
    local dt = FrameTime()
    local toRemove = {}

    for id, fish in pairs(ClientFish) do
        if not UpdateFishBehavior(fish, dt) then
            table.insert(toRemove, id)
        end
    end

    for _, id in ipairs(toRemove) do
        RemoveClientFish(id)
    end
end)

local fishLabelUp = Vector(0, 0, 50)
local fishNameCol = Color(255, 255, 255)
local fishAlertCol = Color(255, 100, 100)

hook.Add("PostDrawTranslucentRenderables", "DrawClientFishInfo", function(bDepth, bSkybox)
    if bSkybox then return end
    if next(ClientFish) == nil then return end

    local localPlayer = LocalPlayer()
    if not IsValid(localPlayer) then return end

    local angle = localPlayer:EyeAngles()
    angle.p = 0
    angle.r = 0
    angle:RotateAroundAxis(angle:Right(), 90)
    angle:RotateAroundAxis(angle:Up(), -90)
    local lpPos = EntGetPos(localPlayer)

    for id, fish in pairs(ClientFish) do
        if IsValid(fish.model) then
            fish.model:DrawModel()

            local dist = lpPos:Distance(fish.pos)
            local alpha = math.Clamp(1 - (dist / 2000), 0, 1) * 255

            if alpha > 0 then
                local scale = math.Clamp(0.2 + (1 - dist / 1000) * 0.3, 0.2, 0.5)

                cam.Start3D2D(fish.pos + fishLabelUp, angle, scale)
                    local rarityData = FISHING.Rarities[fish.rarity]
                    local rc = rarityData and rarityData.color or color_white
                    fishNameCol.r, fishNameCol.g, fishNameCol.b, fishNameCol.a = rc.r, rc.g, rc.b, alpha
                    draw.SimpleText(fish.name, "Fishing:Large", 0, 0, fishNameCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                    if fish.hooked then
                        fishAlertCol.a = alpha * (math.sin(CurTime() * 10) * 0.5 + 0.5)
                        draw.SimpleText("!!!", "Fishing:Medium", 0, -100, fishAlertCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    end
                cam.End3D2D()
            end
        end
    end
end)

net.Receive("Fishing:SpawnClientFish", function()
    local fishID = net.ReadUInt(16)
    local spawnPos = net.ReadVector()
    local angle = net.ReadFloat()
    local fishName = net.ReadString()
    local fishRarity = net.ReadString()
    local isBaitFish = net.ReadBool()

    CreateClientFish(fishID, spawnPos, angle, fishName, fishRarity, isBaitFish)
end)

net.Receive("Fishing:FishPos", function()
    local count = net.ReadUInt(4)
    local now = CurTime()
    for i = 1, count do
        local fishID = net.ReadUInt(16)
        local pos = net.ReadVector()
        local state = net.ReadUInt(2)

        local fish = ClientFish[fishID]
        if fish and fish.remote then
            local since = now - fish.netTime
            if since > 0.01 then
                fish.netVel = (pos - fish.netPos) / since
            end
            fish.netPos = pos
            fish.netTime = now
            if state == 2 and not fish.hooked then
                fish.hooked = true
                fish.state = "biting"
            end
        end
    end
end)

net.Receive("Fishing:RemoveClientFish", function()
    local fishID = net.ReadUInt(16)
    RemoveClientFish(fishID)
end)

net.Receive("Fishing:ClearClientFish", function()
    ClearAllClientFish()
end)

net.Receive("Fishing:FishBite", function()
    local fishID = net.ReadUInt(16)
    SetFishHooked(fishID)
end)

hook.Add("PlayerSwitchWeapon", "ClearClientFishOnSwitch", function(ply, oldWep, newWep)
    if ply == LocalPlayer() and IsValid(oldWep) and EntGetClass(oldWep) == "weapon_fishing_rod" then
        ClearAllClientFish()
    end
end)

function SWEP:PrimaryAttack()
    if self:GetNextPrimaryFire() > CurTime() then return end

    local currentTime = CurTime()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    if not self:GetFishing() then
        local trace = owner:GetEyeTrace()

        if not IsLookingAtWater(trace) then
            if currentTime > self.NextNotification then
                notification.AddLegacy("You need to aim at water to fish!", NOTIFY_ERROR, 3)
                surface.PlaySound("buttons/button10.wav")
                self.NextNotification = currentTime + 2
            end
            return
        end

        if trace.HitPos:Distance(EntGetPos(owner)) > 1600 then
            if currentTime > self.NextNotification then
                notification.AddLegacy("That's too far away! Get closer to the water.", NOTIFY_ERROR, 3)
                surface.PlaySound("buttons/button10.wav")
                self.NextNotification = currentTime + 2
            end
            return
        end
    end

    self:SetNextPrimaryFire(CurTime() + 1)
end

function SWEP:SecondaryAttack()
    if self:GetNextSecondaryFire() > CurTime() then return end
    if self.BaitMenuOpen then return end

    self.BaitMenuOpen = true
    RunConsoleCommand("fishing_bait_menu")

    timer.Simple(0.5, function()
        if IsValid(self) then
            self.BaitMenuOpen = false
        end
    end)

    self:SetNextSecondaryFire(CurTime() + 1)
end

function SWEP:GetViewModelPosition(pos, ang)
    pos = pos + ang:Forward() * 80
    pos = pos + ang:Up() * -34
    ang:RotateAroundAxis(ang:Right(), 45)

    return pos, ang
end

function SWEP:GetRodTipPos()
    local owner = self:GetOwner()
    if not IsValid(owner) then return EntGetPos(self) end

    if owner == LocalPlayer() and not owner:ShouldDrawLocalPlayer() then
        local vmPos = owner:GetShootPos()
        local vmAng = owner:EyeAngles()

        vmPos = vmPos + vmAng:Forward() * 80
        vmPos = vmPos + vmAng:Up() * -34
        vmAng:RotateAroundAxis(vmAng:Right(), 45)

        local tipPos = vmPos + vmAng:Forward() * 100 + vmAng:Up() * 35
        return tipPos
    else
        local bone = owner:LookupBone("ValveBiped.Bip01_R_Hand")
        if bone then
            local pos, ang = owner:GetBonePosition(bone)
            if pos and ang then
                ang:RotateAroundAxis(ang:Right(), -55)
                pos = pos - ang:Forward()*6.5 + ang:Up()*1.275 + ang:Right()*1.5
                local tipPos = pos + ang:Forward() * 98 + ang:Up() * 0.25
                return tipPos
            end
        end
    end

    return owner:GetShootPos() + owner:GetAimVector() * 40
end

local hudBg = Color(13, 13, 13, 220)
local hudAccent = Color(88, 209, 187)
local hudHooked = Color(230, 72, 52)
local hudReeling = Color(46, 204, 113)
local hudShadow = Color(0, 0, 0, 200)
local hudMuted = Color(156, 163, 175)
local hudTextPrimary = Color(255, 255, 255)
local hudTrack = Color(0, 0, 0, 130)
local hudGradient = Material("gui/gradient")
local hudWash = Color(255, 255, 255, 255)
local hudPulseCol = Color(0, 0, 0, 0)

local smoothXpFrac = 0
local reelingUntil = nil

local confettiParticles = {}
local confettiColors = {
    Color(255, 107, 107), Color(78, 205, 196), Color(255, 230, 109),
    Color(162, 155, 254), Color(46, 204, 113), Color(255, 159, 67),
    Color(59, 160, 220), Color(255, 71, 87), Color(123, 237, 159),
}

local function SpawnConfetti(centerX, startY, count)
    local ss = ScrH() / 1080
    for i = 1, count do
        table.insert(confettiParticles, {
            x = centerX + math.Rand(-120, 120) * ss,
            y = startY,
            vx = math.Rand(-200, 200) * ss,
            vy = math.Rand(-500, -250) * ss,
            rot = math.Rand(0, 360),
            rotSpeed = math.Rand(-400, 400),
            w = math.Rand(4, 8) * ss,
            h = math.Rand(6, 14) * ss,
            color = confettiColors[math.random(#confettiColors)],
            gravity = math.Rand(600, 900) * ss,
            life = math.Rand(1.5, 2.5),
            born = CurTime(),
            drag = math.Rand(0.97, 0.99), u = 0, v = 0 })
    end
end

local function DrawConfetti()
    if #confettiParticles == 0 then return end

    local ct = CurTime()
    draw.NoTexture()

    for i = #confettiParticles, 1, -1 do
        local p = confettiParticles[i]
        local age = ct - p.born
        if age > p.life then
            table.remove(confettiParticles, i)
        else
            local dt = FrameTime()
            p.vy = p.vy + p.gravity * dt
            p.vx = p.vx * p.drag
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.rot = p.rot + p.rotSpeed * dt

            local alpha = math.Clamp((p.life - age) / 0.5, 0, 1) * 255
            local col = p.color

            surface.SetDrawColor(col.r, col.g, col.b, alpha)
            local cos, sin = math.cos(math.rad(p.rot)), math.sin(math.rad(p.rot))
            local hw, hh = p.w / 2, p.h / 2

            local x1, y1 = p.x + (-hw * cos - -hh * sin), p.y + (-hw * sin + -hh * cos)
            local x2, y2 = p.x + (hw * cos - -hh * sin), p.y + (hw * sin + -hh * cos)
            local x3, y3 = p.x + (hw * cos - hh * sin), p.y + (hw * sin + hh * cos)
            local x4, y4 = p.x + (-hw * cos - hh * sin), p.y + (-hw * sin + hh * cos)

            surface.DrawPoly({
                { x = x1, y = y1, u = 0, v = 0 },
                { x = x2, y = y2, u = 0, v = 0 },
                { x = x3, y = y3, u = 0, v = 0 },
                { x = x4, y = y4, u = 0, v = 0 },
            })
        end
    end
end

local function HudShadowText(text, font, x, y, col, xalign, yalign)
    draw.SimpleText(text, font, x + 1, y + 1, hudShadow, xalign, yalign)
    draw.SimpleText(text, font, x, y, col, xalign, yalign)
end

local function HudFont(size, ss)
    return "JobCreator:" .. math.Clamp(math.Round(size * ss), 12, 100)
end

local function HudPanel(x, y, w, h, accentCol)
    x, y, w, h = math.floor(x), math.floor(y), math.floor(w), math.floor(h)

    local ss = ScrH() / 1080
    local r = math.Round(8 * ss)
    local barH = math.max(2, math.Round(2 * ss))

    MutinyHUD.Blur(x, y, w, h)

    hudWash.r, hudWash.g, hudWash.b = accentCol.r, accentCol.g, accentCol.b
    hudWash.a = (accentCol.a or 255) * 0.3
    surface.SetDrawColor(hudWash)
    surface.SetMaterial(hudGradient)
    surface.DrawTexturedRectRotated(x + w * 0.5, y + h * 0.5, h, w, 90)

    draw.RoundedBoxEx(r, x, y, w, h, hudBg, true, true, false, false)

    surface.SetDrawColor(accentCol.r, accentCol.g, accentCol.b, accentCol.a or 255)
    surface.DrawRect(x, y + h - barH, w, barH)
end

local function HudVignette(sw, sh, col, intensity)
    local a = math.Round(intensity * 44)
    if a <= 0 then return end
    local edgeW = math.Round(sw * 0.3)
    local edgeH = math.Round(sh * 0.3)

    surface.SetDrawColor(col.r, col.g, col.b, a)
    surface.SetMaterial(hudGradient)

    surface.DrawTexturedRect(0, 0, edgeW, sh)
    surface.DrawTexturedRectUV(sw - edgeW, 0, edgeW, sh, 1, 0, 0, 1)
    surface.DrawTexturedRectRotated(sw / 2, edgeH / 2, edgeH, sw, -90)
    surface.DrawTexturedRectRotated(sw / 2, sh - edgeH / 2, edgeH, sw, 90)
end

function SWEP:DrawHUD()
    local ss = ScrH() / 1080
    local sw, sh = ScrW(), ScrH()
    local cx = sw / 2
    local ct = CurTime()

    local stats = FISHING.GetPlayerStats and FISHING.GetPlayerStats()
    local level = stats and stats.level or (FISHING.Levels and FISHING.Levels[1])
    local selectedBait = stats and stats.selectedBait or "basic"
    local baitData = FISHING.Baits and FISHING.Baits[selectedBait]

    DrawConfetti()

    if reelingUntil then
        local panelW = math.Round(320 * ss)
        local panelH = math.Round(62 * ss)
        local px = cx - panelW / 2
        local panelY = sh - math.Round(105 * ss)

        HudPanel(px, panelY, panelW, panelH, hudReeling)

        local barX = px + math.Round(14 * ss)
        local barY = panelY + math.Round(38 * ss)
        local barW = panelW - math.Round(28 * ss)
        local barH = math.Round(10 * ss)
        draw.RoundedBox(barH / 2, barX, barY, barW, barH, hudTrack)

        local bouncePos = math.sin(ct * 3) * 0.5 + 0.5
        local highlightW = barW * 0.3
        local highlightX = barX + bouncePos * (barW - highlightW)
        draw.RoundedBox(barH / 2, highlightX, barY, highlightW, barH, hudReeling)

        local dots = string.rep(".", (math.floor(ct * 2) % 3) + 1)
        HudShadowText("Reeling in" .. dots, HudFont(20, ss), cx, panelY + math.Round(19 * ss), hudTextPrimary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        return
    end

    if self:GetFishing() then
        if self:GetFishHooked() then
            local panelW = math.Round(340 * ss)
            local panelH = math.Round(68 * ss)
            local px = cx - panelW / 2
            local panelY = sh - math.Round(110 * ss)

            local pulse = math.sin(ct * 6) * 0.35 + 0.65
            local shake = math.sin(ct * 14) * math.Round(3 * ss)
            hudPulseCol.r = hudHooked.r
            hudPulseCol.g = hudHooked.g
            hudPulseCol.b = hudHooked.b
            hudPulseCol.a = math.Round(255 * pulse)

            HudVignette(sw, sh, hudHooked, pulse * 0.6)
            HudPanel(px + shake, panelY, panelW, panelH, hudPulseCol)

            HudShadowText("FISH ON THE LINE", HudFont(22, ss), cx + shake, panelY + math.Round(24 * ss), hudTextPrimary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            HudShadowText("Left click to reel it in", HudFont(15, ss), cx + shake, panelY + math.Round(49 * ss), hudMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            local panelW = math.Round(300 * ss)
            local panelH = math.Round(62 * ss)
            local px = cx - panelW / 2
            local panelY = sh - math.Round(105 * ss)

            HudPanel(px, panelY, panelW, panelH, hudAccent)

            local dots = string.rep(".", (math.floor(ct * 2) % 3) + 1)
            HudShadowText("Waiting for a bite" .. dots, HudFont(20, ss), cx, panelY + math.Round(21 * ss), hudTextPrimary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            HudShadowText("LMB cancel     RMB bait", HudFont(14, ss), cx, panelY + math.Round(45 * ss), hudMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    else
        local pad = math.Round(14 * ss)
        local panelW = math.Round(340 * ss)
        local panelH = math.Round(72 * ss)
        local px = cx - panelW / 2
        local panelY = sh - math.Round(102 * ss)

        local lvNum = level and level.level or 1
        local accent = (level and FISHING.LevelColor(lvNum)) or hudAccent

        HudPanel(px, panelY, panelW, panelH, accent)

        local titleFont = HudFont(16, ss)
        local smallFont = HudFont(14, ss)
        local labelFont = HudFont(12, ss)

        local topY = panelY + math.Round(11 * ss)

        local lvText = "LV " .. lvNum
        surface.SetFont(smallFont)
        local lvTw = surface.GetTextSize(lvText)
        local pillPadX = math.Round(8 * ss)
        local pillH = math.Round(18 * ss)
        local pillW = lvTw + pillPadX * 2
        draw.RoundedBox(math.Round(4 * ss), px + pad, topY, pillW, pillH, ColorAlpha(accent, 55))
        draw.SimpleText(lvText, smallFont, px + pad + pillW / 2, topY + pillH / 2, accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local baitName = baitData and baitData.name or "No bait"
        local baitLv = baitData and baitData.levelRequired or 1
        local baitCol = baitData and FISHING.BaitTierColor(baitLv) or hudMuted
        surface.SetFont(smallFont)
        local baitW = surface.GetTextSize(baitName)
        HudShadowText(baitName, smallFont, px + panelW - pad, topY + pillH / 2, baitCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local titleX = px + pad + pillW + math.Round(8 * ss)
        local titleMax = (px + panelW - pad - baitW - math.Round(12 * ss)) - titleX
        local titleText = level and (level.title or "Angler") or "Angler"
        if titleMax > math.Round(30 * ss) then
            HudShadowText(FISHING.FitText(titleText, titleFont, titleMax), titleFont, titleX, topY + pillH / 2, hudTextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local barX = px + pad
        local barY = panelY + math.Round(36 * ss)
        local barW = panelW - pad * 2
        local barH = math.Round(12 * ss)

        draw.RoundedBox(barH / 2, barX, barY, barW, barH, hudTrack)

        if level and stats and stats.xp then
            local nextLevel = FISHING.Levels[level.level + 1]
            if nextLevel then
                local span = math.max(1, nextLevel.xpRequired - level.xpRequired)
                local targetFrac = math.Clamp((stats.xp - level.xpRequired) / span, 0, 1)
                smoothXpFrac = smoothXpFrac + (targetFrac - smoothXpFrac) * FrameTime() * 4
                local fillW = barW * smoothXpFrac
                if fillW > 0 then
                    draw.RoundedBox(barH / 2, barX, barY, math.max(barH, fillW), barH, accent)
                end
                HudShadowText(string.Comma(stats.xp) .. " / " .. string.Comma(nextLevel.xpRequired) .. " XP", labelFont, barX + barW / 2, barY + barH / 2, hudTextPrimary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                draw.RoundedBox(barH / 2, barX, barY, barW, barH, accent)
                HudShadowText("MAX LEVEL", labelFont, barX + barW / 2, barY + barH / 2, hudTextPrimary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        HudShadowText("LMB cast     RMB bait     R shop", labelFont, cx, panelY + panelH - math.Round(12 * ss), hudMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

hook.Add("Fishing:ReelingStarted", "FishingRodReelHUD", function()
    reelingUntil = true
end)

hook.Add("Fishing:ReelingEnded", "FishingRodReelHUD", function()
    reelingUntil = nil
end)

hook.Add("Fishing:CatchConfetti", "FishingRodConfetti", function(rarity)
    local ss = ScrH() / 1080
    local cx = ScrW() / 2
    local panelY = ScrH() - math.Round(105 * ss)

    local counts = {
        common = 15, uncommon = 20, rare = 30,
        epic = 45, legendary = 60, mythic = 80,
    }
    SpawnConfetti(cx, panelY, counts[rarity] or 25)
end)

local lineSegments = 20
local lineArc = {}
for i = 2, lineSegments - 1 do
    lineArc[i] = math.sin((i - 1) / (lineSegments - 1) * math.pi)
end

function SWEP:SimulateLine(startPos, endPos)
    local sx, sy, sz = startPos:Unpack()
    local ex, ey, ez = endPos:Unpack()

    local sim = self.lineSim
    if not sim then
        sim = {x = {}, y = {}, z = {}, vz = {}, out = {}}
        for i = 1, lineSegments do
            sim.x[i], sim.y[i], sim.z[i], sim.vz[i] = sx, sy, sz, 0
            sim.out[i] = Vector(sx, sy, sz)
        end
        self.lineSim = sim
    end

    local xs, ys, zs, vz, out = sim.x, sim.y, sim.z, sim.vz, sim.out

    xs[1], ys[1], zs[1] = sx, sy, sz
    xs[lineSegments], ys[lineSegments], zs[lineSegments] = ex, ey, ez

    local dx, dy, dz = ex - sx, ey - sy, ez - sz
    local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
    local sagAmount = math.min(distance * 0.3, 50)

    local dt = FrameTime()
    local fall = 600 * dt

    for i = 2, lineSegments - 1 do
        local v = (vz[i] - fall) * 0.96
        vz[i] = v
        zs[i] = zs[i] + v * dt
    end

    local segmentLength = distance / lineSegments
    for iter = 1, 5 do
        for i = 1, lineSegments - 1 do
            local j = i + 1
            dx, dy, dz = xs[j] - xs[i], ys[j] - ys[i], zs[j] - zs[i]
            local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

            if dist > 0 then
                local correction = (segmentLength - dist) / dist * 0.5
                dx, dy, dz = dx * correction, dy * correction, dz * correction

                if i > 1 then
                    xs[i], ys[i], zs[i] = xs[i] - dx, ys[i] - dy, zs[i] - dz
                end
                if j < lineSegments then
                    xs[j], ys[j], zs[j] = xs[j] + dx, ys[j] + dy, zs[j] + dz
                end
            end
        end
    end

    for i = 2, lineSegments - 1 do
        zs[i] = zs[i] + lineArc[i] * sagAmount * 0.3
    end

    for i = 1, lineSegments do
        out[i]:SetUnpacked(xs[i], ys[i], zs[i])
    end

    return out
end

local lineMaterial = Material("cable/cable2")
local lineColor = Color(100, 50, 0)
local lineBobberOffset = Vector(0, 0, 5)

hook.Add("PostDrawTranslucentRenderables", "DrawLocalFishingLine", function(bDepth, bSkybox)
    if bSkybox then return end

    local localPlayer = LocalPlayer()
    if not IsValid(localPlayer) then return end

    local wep = localPlayer:GetActiveWeapon()
    if not IsValid(wep) or EntGetClass(wep) ~= "weapon_fishing_rod" then return end
    if not wep.GetFishing or not wep:GetFishing() then return end

    local bobber = wep:GetBobber()
    if not IsValid(bobber) then return end

    local startPos = wep:GetRodTipPos()
    local endPos = EntGetPos(bobber) + lineBobberOffset

    local points = wep:SimulateLine(startPos, endPos)

    if points and #points > 1 then
        cam.Start3D()
            render.SetMaterial(lineMaterial)
            for i = 1, #points - 1 do
                render.DrawBeam(
                    points[i],
                    points[i + 1],
                    2,
                    (i - 1) / #points,
                    i / #points,
                    lineColor
                )
            end
        cam.End3D()
    end
end)

local fishLabelEnts = {}
local fishLabelNextScan = 0
local fishLabelOffset = Vector(0, 0, 40)
local fishLabelNameCol = Color(255, 255, 255)
local fishLabelRarityCol = Color(255, 255, 255)

hook.Add("PostDrawTranslucentRenderables", "FishTestModelLabels", function(bDepth, bSkybox)
    if bDepth or bSkybox then return end

    local world = game.GetWorld()
    if not IsValid(world) or not world:GetNW2Bool("FishTestModelsActive") then return end

    local lp = LocalPlayer()
    if not IsValid(lp) then return end

    local ct = CurTime()
    if ct >= fishLabelNextScan then
        fishLabelNextScan = ct + 0.25
        local n = 0
        for _, ent in ipairs(ents.FindByClass("prop_dynamic_override")) do
            if ent:GetNW2Bool("FishTestEnt") then
                n = n + 1
                fishLabelEnts[n] = ent
                local rarity = ent:GetNW2String("FishRarity", "common")
                local rarityData = FISHING and FISHING.Rarities and FISHING.Rarities[rarity]
                ent.fishLabelName = ent:GetNW2String("FishLabel", "")
                ent.fishLabelRarity = rarity
                ent.fishLabelColor = rarityData and rarityData.color or color_white
            end
        end
        for i = #fishLabelEnts, n + 1, -1 do
            fishLabelEnts[i] = nil
        end
    end

    if #fishLabelEnts == 0 then return end

    local lpPos = EntGetPos(lp)
    local ang = lp:EyeAngles()
    ang.p = 0
    ang.r = 0
    ang:RotateAroundAxis(ang:Right(), 90)
    ang:RotateAroundAxis(ang:Up(), -90)

    for i = 1, #fishLabelEnts do
        local ent = fishLabelEnts[i]
        if not IsValid(ent) or not ent:GetNW2Bool("FishTestEnt") then continue end

        local pos = EntGetPos(ent) + fishLabelOffset
        local dist = lpPos:Distance(pos)
        if dist > 1500 then continue end

        local alpha = math.Clamp(1 - (dist / 1500), 0, 1) * 255
        if alpha <= 0 then continue end

        local name = ent.fishLabelName or ""
        local rarity = ent.fishLabelRarity or "common"
        local rc = ent.fishLabelColor or color_white

        fishLabelNameCol.r, fishLabelNameCol.g, fishLabelNameCol.b, fishLabelNameCol.a = rc.r, rc.g, rc.b, alpha
        fishLabelRarityCol.r, fishLabelRarityCol.g, fishLabelRarityCol.b, fishLabelRarityCol.a = rc.r, rc.g, rc.b, alpha * 0.7

        cam.Start3D2D(pos, ang, 0.15)
            draw.SimpleText(name, "DermaLarge", 0, 0, fishLabelNameCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(rarity, "DermaDefault", 0, 80, fishLabelRarityCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        cam.End3D2D()
    end
end)

