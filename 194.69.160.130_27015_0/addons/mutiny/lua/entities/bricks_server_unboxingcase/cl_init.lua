-- oink.industries
-- lua source: addons/mutiny/lua/entities/bricks_server_unboxingcase/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local mClamp = math.Clamp
local mSin = math.sin
local mCos = math.cos
local mFloor = math.floor

local BUILDUP = 2.2
local EGG_POP = 0.85

local matGlow = Material("sprites/light_glow02_add")
local matBeam = Material("sprites/physbeam")
local matRing = Material("effects/select_ring")
local matElectric = Material("trails/electric")
local matGradient = Material("gui/gradient")
local matSmoke = Material("particle/smokesprites_0001")

local bgColor = Color(13, 13, 13, 220)
local shadowColor = Color(0, 0, 0, 200)
local fallbackCol = Color(120, 180, 255)
local glitchR = Color(255, 40, 40)
local glitchG = Color(40, 255, 40)
local glitchB = Color(70, 70, 255)
local upNormal = Vector(0, 0, 1)
local gyroNormal = Vector(0, 0, 1)
local renderPos = Vector(0, 0, 0)
local groundPos = Vector(0, 0, 0)
local tailPos = Vector(0, 0, 0)
local beamPos = Vector(0, 0, 0)
local lightPos = Vector(0, 0, 0)
local scaleVec = Vector(1, 1, 1)
local scaleMatrix = Matrix()
local renderAng = Angle(0, 0, 0)
local crackSounds = { "ambient/energy/zap1.wav", "ambient/energy/zap3.wav", "ambient/energy/zap6.wav" }
local scratchA = Color(255, 255, 255)
local scratchB = Color(255, 255, 255)
local scratchWhite = Color(255, 255, 255)
local itemColor = Color(255, 255, 255, 255)
local smokeColor = Color(170, 170, 170, 90)

local function tintA(col, a)
    scratchA.r = col.r
    scratchA.g = col.g
    scratchA.b = col.b
    scratchA.a = a
    return scratchA
end

local function tintB(col, a)
    scratchB.r = col.r
    scratchB.g = col.g
    scratchB.b = col.b
    scratchB.a = a
    return scratchB
end

local function whiteA(a)
    scratchWhite.a = a
    return scratchWhite
end

local function smooth(t)
    return t * t * (3 - 2 * t)
end

local function glitchWindow(now)
    local g = mFloor(now * 6)
    return (g * 2654435761) % 97 < 14, g
end

function ENT:Initialize()
    self:SetRenderBounds(Vector(-380, -380, -40), Vector(380, 380, 1100))
end

function ENT:GetTiming()
    if self._burst then return self._burst end
    if not self:GetCaseSet() then return nil end

    local now = CurTime()
    local target = now + BUILDUP
    local animTime = self:GetCaseAnimTime()
    if animTime > 0 then
        target = math.min(target, animTime + 1.2)
    end

    local seqId, seqDur = self:LookupSequence("open")
    self._hasSeq = seqId >= 0 and (seqDur or 0) > 0.05
    self._lid = self._hasSeq and seqDur or (EGG_POP + 0.2)
    self._reveal = self._lid + 3.2
    self._popAt = self._hasSeq and 0 or EGG_POP
    self._riseAt = self._hasSeq and (self._lid * 0.8) or (EGG_POP + 0.15)
    self._groundZ = EntGetPos(self).z + math.min(self:OBBMins().z, 0)
    self._modelH = math.max(self:OBBMaxs().z - self:OBBMins().z, 12)

    local unboxingConfig = BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING
    local caseTable = unboxingConfig and unboxingConfig.Cases and unboxingConfig.Cases[self:GetCaseKey()]
    if caseTable then
        if caseTable.Color and istable(caseTable.Color) then
            self:SetNWVector("CaseColor", Color(caseTable.Color.r, caseTable.Color.g, caseTable.Color.b):ToVector())
        end
        self._modelIcon = caseTable.ModelIcon
        self._logoTries = 6
    end

    self._start = now
    self._burst = target
    return target
end

function ENT:ResolveWinning()
    if self._resolved then return end
    local key = self:GetWinningItemKey()
    if not key or key == "" then return end
    self._resolved = true
    self._tier = 0.3

    local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(key)
    self._cfg = cfg or false
    if not cfg then return end

    if cfg.Rarity then
        local info, idx = BRICKS_SERVER.Func.GetRarityInfo(cfg.Rarity)
        self._rarityInfo = info
        local rarities = BRICKS_SERVER.CONFIG.GENERAL.Rarities or {}
        local count = math.max(#rarities, 2)
        self._tier = mClamp(((idx or 1) - 1) / (count - 1), 0, 1)
        self._isGlitched = cfg.Rarity == "Glitched" or (info and info[2] == "Rainbow") or false
    end

    local rtext = cfg.Rarity or ""
    if string.match(key, "^BC_%d+S") then
        rtext = rtext ~= "" and (rtext .. "  |  StatTrak") or "StatTrak"
    end
    self._npRarity = rtext

    local crystal = self:GetNWString("BRS_Crystal", "")
    if crystal ~= "" and BRS_CRYSTALS and BRS_CRYSTALS.GetType(crystal) then
        self._crystal = crystal
    end
end

function ENT:GetFXColor()
    self:ResolveWinning()
    if self._rarityInfo then
        return BRICKS_SERVER.Func.GetRarityColor(self._rarityInfo) or fallbackCol
    end
    return fallbackCol
end

function ENT:GetExitFade(now, burst)
    local exitStart = burst + self._reveal - 0.95
    if now <= exitStart then return 1 end
    return 1 - mClamp((now - exitStart) / 0.9, 0, 1)
end

function ENT:DrawAnimatedCase(now, burst, basePos, bp, rp)
    local scale, shakeX, shakeY, wobble, sinkZ = 1, 0, 0, 0, 0

    if rp <= 0 then
        local sh = bp * bp * 1.9
        shakeX = mSin(now * 47) * sh
        shakeY = mCos(now * 53) * sh
        wobble = mSin(now * 31) * 2.6 * bp * bp
        scale = 1 + 0.03 * mSin(now * 13) * bp
    else
        local ts = rp * self._reveal
        if self._hasSeq then
            if ts < 0.3 then
                scale = 1 + 0.07 * (1 - ts / 0.3)
            end
            local ex = 1 - self:GetExitFade(now, burst)
            if ex > 0 then
                local sinkP = mClamp((ex - 0.25) / 0.7, 0, 1)
                sinkZ = smooth(sinkP) * ((self._modelH or 20) + 8)
                wobble = mSin(now * 26) * 2 * ex
                if sinkP >= 0.97 then return end
            end
        else
            if ts < EGG_POP then
                shakeX = mSin(now * 58) * 2.8
                shakeY = mCos(now * 63) * 2.8
                wobble = mSin(now * 40) * 4
                scale = 1 + 0.04 * mSin(now * 17)
                for i = 1, 3 do
                    local ct = i * 0.25
                    if ts > ct and ts < ct + 0.12 then
                        scale = scale + 0.08 * (1 - (ts - ct) / 0.12)
                    end
                end
            elseif ts < EGG_POP + 0.1 then
                scale = 1 + ((ts - EGG_POP) / 0.1) * 0.22
            else
                scale = math.max(1.22 * (1 - (ts - EGG_POP - 0.1) / 0.22), 0)
            end
        end
    end

    if scale <= 0.02 then return end

    renderPos.x = basePos.x + shakeX
    renderPos.y = basePos.y + shakeY
    renderPos.z = basePos.z - sinkZ

    local baseAng = EntGetAngles(self)
    renderAng.p = baseAng.p
    renderAng.y = baseAng.y + wobble
    renderAng.r = baseAng.r

    self:SetRenderOrigin(renderPos)
    self:SetRenderAngles(renderAng)

    if scale ~= 1 then
        scaleVec.x = scale
        scaleVec.y = scale
        scaleVec.z = scale
        scaleMatrix:Identity()
        scaleMatrix:Scale(scaleVec)
        self:EnableMatrix("RenderMultiply", scaleMatrix)
        self:DrawModel()
        self:DisableMatrix("RenderMultiply")
    else
        self:DrawModel()
    end

    self:SetRenderOrigin()
    self:SetRenderAngles()
end

function ENT:DrawBuildupFX(now, basePos, bp, col)
    local e = smooth(bp)
    local t = self._tier or 0.3
    local m = 0.7 + 0.7 * t
    local gz = self._groundZ or basePos.z
    groundPos.x = basePos.x
    groundPos.y = basePos.y
    groundPos.z = gz + 1.5
    local centerZ = gz + 12

    render.SetMaterial(matGlow)

    local discSize = (44 + 66 * e) * m
    render.DrawQuadEasy(groundPos, upNormal, discSize, discSize, tintA(col, (20 + 55 * e) * m), 0)

    local coreSize = (12 + 30 * e) * m * (1 + 0.12 * mSin(now * 9))
    renderPos.x = basePos.x
    renderPos.y = basePos.y
    renderPos.z = centerZ
    render.DrawSprite(renderPos, coreSize, coreSize, tintA(col, (40 + 120 * e) * m))

    local motes = 3 + mFloor(4 * t + 0.5)
    for i = 1, motes do
        local a = now * 2.2 + i * (6.2832 / motes)
        local rad = 34 - 24 * e
        renderPos.x = basePos.x + mCos(a) * rad
        renderPos.y = basePos.y + mSin(a) * rad
        renderPos.z = gz + 6 + 14 * e + mSin(now * 2 + i * 1.7) * 4
        local ms = 3 + mSin(now * 5 + i) * 1.2
        render.DrawSprite(renderPos, ms, ms, tintA(col, (35 + 130 * e) * m))
    end

    render.SetMaterial(matRing)
    local ringSize = (96 - 46 * e) * m
    render.DrawQuadEasy(groundPos, upNormal, ringSize, ringSize, tintA(col, (16 + 46 * e) * m), now * 25 % 360)

    if t >= 0.35 and bp > 0.22 then
        scratchB.r = math.min(255, 140 + col.r * 0.45)
        scratchB.g = math.min(255, 140 + col.g * 0.45)
        scratchB.b = math.min(255, 140 + col.b * 0.45)
        scratchB.a = 200 * bp

        local arcs = t >= 0.75 and 4 or 2
        render.SetMaterial(matElectric)
        for i = 1, arcs do
            if mSin(now * 16 + i * 37) > 0.3 then
                local sa = i * (6.2832 / arcs) + now * 0.7
                local sx = basePos.x + mCos(sa) * 34
                local sy = basePos.y + mSin(sa) * 34

                render.StartBeam(4)
                for seg = 0, 3 do
                    local f = seg / 3
                    local px = sx + (basePos.x - sx) * f
                    local py = sy + (basePos.y - sy) * f
                    local pz = (gz + 2) + (centerZ - gz - 2) * f
                    if seg > 0 and seg < 3 then
                        px = px + mSin(now * 41 + seg * 5 + i * 13) * 4
                        py = py + mCos(now * 37 + seg * 7 + i * 11) * 4
                        pz = pz + mSin(now * 45 + seg * 3 + i * 7) * 3
                    end
                    beamPos.x = px
                    beamPos.y = py
                    beamPos.z = pz
                    render.AddBeam(beamPos, 3.5, f * 2 + now * 3, scratchB)
                end
                render.EndBeam()
            end
        end
    end
end

function ENT:DrawSparks(now, col, fade)
    local sparks = self._sparks
    if not sparks then return end

    render.SetMaterial(matGlow)
    for i = 1, #sparks do
        local s = sparks[i]
        local age = now - s.born
        if age >= 0 and age < s.life then
            local frac = age / s.life
            renderPos.x = s.x + s.vx * age
            renderPos.y = s.y + s.vy * age
            renderPos.z = s.z + s.vz * age - 110 * age * age
            local sz = s.size * (1 - frac * 0.65)
            render.DrawSprite(renderPos, sz, sz, tintA(col, (1 - frac) * 235 * fade))
        end
    end
end

function ENT:DrawNameplate(now, ts, col, basePos, itemZ, fade)
    local cfg = self._cfg
    if not cfg then return end

    local a = mClamp((ts - (self._riseAt + 0.35)) / 0.3, 0, 1) * mClamp(3 * fade - 2, 0, 1)
    if a <= 0.02 then return end

    local name = cfg.Name or "Unknown"
    local rarityText = self._npRarity or ""
    local crystal = self._crystal
    local shownName = crystal and BRS_CRYSTALS.DisplayName(name, crystal) or name

    if not self._npNameW then
        surface.SetFont("JobCreator:34B")
        self._npNameW = surface.GetTextSize(shownName)
        surface.SetFont("JobCreator:22")
        self._npRarW = surface.GetTextSize(rarityText)
    end

    local boxW = math.max(self._npNameW, self._npRarW) + 72
    local boxH = rarityText ~= "" and 82 or 56

    renderPos.x = basePos.x
    renderPos.y = basePos.y
    renderPos.z = itemZ + 24 + 6 * a

    renderAng.p = 0
    renderAng.y = LocalPlayer():EyeAngles().y - 90
    renderAng.r = 90

    cam.Start3D2D(renderPos, renderAng, 0.09)
        surface.SetDrawColor(col.r, col.g, col.b, 77 * a)
        surface.SetMaterial(matGradient)
        surface.DrawTexturedRectRotated(0, 0, boxH, boxW, 90)

        draw.RoundedBox(10, -boxW / 2, -boxH / 2, boxW, boxH, tintA(bgColor, 220 * a))
        draw.RoundedBox(0, -boxW / 2, boxH / 2 - 3, boxW, 3, tintA(col, 255 * a))

        draw.SimpleText(shownName, "JobCreator:34B", 3, -boxH / 2 + 21, tintB(shadowColor, 200 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        if crystal then
            BRS_CRYSTALS.DrawPrefixedName(name, crystal, "JobCreator:34B", 0, -boxH / 2 + 18, whiteA(255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(name, "JobCreator:34B", 0, -boxH / 2 + 18, whiteA(255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        if rarityText ~= "" then
            draw.SimpleText(rarityText, "JobCreator:22", 2, boxH / 2 - 22, tintB(shadowColor, 200 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(rarityText, "JobCreator:22", 0, boxH / 2 - 24, tintA(col, 255 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    cam.End3D2D()
end

function ENT:DrawRevealFX(now, burst, basePos, rp, col)
    local ts = rp * self._reveal
    local fts = ts - self._popAt
    local t = self._tier or 0.3
    local fade = self:GetExitFade(now, burst)
    local gz = self._groundZ or basePos.z
    groundPos.x = basePos.x
    groundPos.y = basePos.y
    groundPos.z = gz + 1.5
    local itemZ = self._itemZ or (gz + 36)
    local itemUp = ts >= self._riseAt

    render.SetMaterial(matGlow)

    local flashM = 0.55 + 0.95 * t
    if fts >= 0 and fts < 0.35 then
        local f = 1 - fts / 0.35
        local grow = 1 - f
        renderPos.x = basePos.x
        renderPos.y = basePos.y
        renderPos.z = gz + 18
        render.DrawSprite(renderPos, (220 + 380 * grow) * flashM, (220 + 380 * grow) * flashM, tintA(col, 150 * f))
        render.DrawSprite(renderPos, (110 + 290 * grow) * flashM, (110 + 290 * grow) * flashM, whiteA(230 * f))
    end

    local ex = 1 - fade
    if ex > 0 and itemUp then
        local af = mClamp((1 - ex) * 1.6, 0, 1)

        render.SetMaterial(matBeam)
        renderPos.x = basePos.x
        renderPos.y = basePos.y
        renderPos.z = itemZ + 8
        tailPos.x = basePos.x
        tailPos.y = basePos.y
        tailPos.z = math.max(itemZ - 90, gz + 6)
        render.DrawBeam(tailPos, renderPos, 11, now * 2, now * 2 + 1, tintA(col, 130 * af))
        render.DrawBeam(tailPos, renderPos, 4, now * 3, now * 3 + 1, whiteA(170 * af))

        render.SetMaterial(matGlow)
        render.DrawSprite(renderPos, 30, 30, tintA(col, 120 * af))
        if ex > 0.78 then
            local wf = 1 - (ex - 0.78) / 0.22
            render.DrawSprite(renderPos, 26 + 80 * (1 - wf), 26 + 80 * (1 - wf), whiteA(230 * wf))
        end
    end

    local discSize = (95 - 35 * rp) * (0.7 + 0.7 * t)
    render.DrawQuadEasy(groundPos, upNormal, discSize, discSize, tintA(col, 65 * (1 - rp * 0.6) * fade), 0)

    if itemUp then
        local gAlpha = 85 * fade
        local backGlow = (40 + 18 * t) + mSin(now * 3) * 5
        if self._isGlitched then
            local jx = mSin(now * 29) * 3
            renderPos.x = basePos.x + jx + 3
            renderPos.y = basePos.y
            renderPos.z = itemZ
            render.DrawSprite(renderPos, backGlow, backGlow, tintA(glitchR, 60 * fade))
            renderPos.x = basePos.x - 3 - jx
            render.DrawSprite(renderPos, backGlow, backGlow, tintA(glitchG, 60 * fade))
            renderPos.x = basePos.x
            renderPos.z = itemZ + jx
            render.DrawSprite(renderPos, backGlow, backGlow, tintA(glitchB, 60 * fade))
        end
        renderPos.x = basePos.x
        renderPos.y = basePos.y
        renderPos.z = itemZ
        render.DrawSprite(renderPos, backGlow, backGlow, tintA(col, gAlpha))
    end

    render.SetMaterial(matRing)
    if fts >= 0 and fts < 0.6 then
        local sp = fts / 0.6
        local sz = (50 + 280 * sp) * flashM
        render.DrawQuadEasy(groundPos, upNormal, sz, sz, tintA(col, 220 * (1 - sp)), 0)
    end
    if t >= 0.5 and fts > 0.12 and fts < 0.75 then
        local sp = (fts - 0.12) / 0.63
        local sz = (40 + 200 * sp) * flashM
        render.DrawQuadEasy(groundPos, upNormal, sz, sz, whiteA(130 * (1 - sp)), 0)
    end
    if t >= 0.8 and fts > 0.24 and fts < 0.95 then
        local sp = (fts - 0.24) / 0.71
        local sz = (36 + 250 * sp) * flashM
        render.DrawQuadEasy(groundPos, upNormal, sz, sz, tintA(col, 150 * (1 - sp)), 0)
    end

    if t >= 0.8 and itemUp then
        local tilt = 0.62
        local spinA = now * 1.3
        local ringA = 70 * fade
        gyroNormal.x = mSin(tilt) * mCos(spinA)
        gyroNormal.y = mSin(tilt) * mSin(spinA)
        gyroNormal.z = mCos(tilt)
        renderPos.x = basePos.x
        renderPos.y = basePos.y
        renderPos.z = itemZ
        render.DrawQuadEasy(renderPos, gyroNormal, 46, 46, tintA(col, ringA), now * 80 % 360)
        gyroNormal.x = mSin(tilt) * mCos(spinA + 3.1416)
        gyroNormal.y = mSin(tilt) * mSin(spinA + 3.1416)
        render.DrawQuadEasy(renderPos, gyroNormal, 58, 58, whiteA(ringA * 0.6), -now * 60 % 360)
    end

    local beamFlicker = 1
    if self._isGlitched then
        local gw = glitchWindow(now)
        if gw then beamFlicker = 0.3 end
    end

    if t >= 0.3 and itemUp then
        render.SetMaterial(matBeam)
        tailPos.x = basePos.x
        tailPos.y = basePos.y
        tailPos.z = gz + 70 + 30 * t
        local bw = (10 + 10 * t) * (1 - rp * 0.4)
        render.DrawBeam(groundPos, tailPos, bw, now * 1.3, now * 1.3 + 1, tintA(col, 140 * (1 - rp * 0.3) * fade * beamFlicker))
        render.DrawBeam(groundPos, tailPos, bw * 0.35, now * 2.1, now * 2.1 + 1, whiteA(85 * (1 - rp * 0.3) * fade * beamFlicker))
    end

    if t >= 0.8 and itemUp then
        render.SetMaterial(matBeam)
        for k = 0, 1 do
            local hcol = k == 0 and tintA(col, 150 * fade) or whiteA(110 * fade)
            render.StartBeam(8)
            for seg = 0, 7 do
                local f = seg / 7
                local ha = now * 2.6 + k * 3.1416 + f * 4.4
                local hr = 16 * (1 - f * 0.45)
                beamPos.x = basePos.x + mCos(ha) * hr
                beamPos.y = basePos.y + mSin(ha) * hr
                beamPos.z = gz + 3 + (itemZ - gz + 12) * f
                render.AddBeam(beamPos, 2.6, f * 3 + now * 2, hcol)
            end
            render.EndBeam()
        end
    end

    if self._isGlitched and itemUp then
        scratchB.r = 220
        scratchB.g = 220
        scratchB.b = 255
        scratchB.a = 190 * fade * (beamFlicker < 1 and 1 or 0.55)

        render.SetMaterial(matElectric)
        for i = 1, 2 do
            if mSin(now * 21 + i * 43) > 0.15 then
                local sa = i * 3.1416 + now * 1.9
                local ex = basePos.x + mCos(sa) * 22
                local ey = basePos.y + mSin(sa) * 22
                local ez = itemZ + mSin(now * 13 + i * 5) * 10

                render.StartBeam(4)
                for seg = 0, 3 do
                    local f = seg / 3
                    local px = basePos.x + (ex - basePos.x) * f
                    local py = basePos.y + (ey - basePos.y) * f
                    local pz = itemZ + (ez - itemZ) * f
                    if seg > 0 and seg < 3 then
                        px = px + mSin(now * 51 + seg * 7 + i * 17) * 3
                        py = py + mCos(now * 47 + seg * 9 + i * 19) * 3
                        pz = pz + mSin(now * 55 + seg * 5 + i * 23) * 3
                    end
                    beamPos.x = px
                    beamPos.y = py
                    beamPos.z = pz
                    render.AddBeam(beamPos, 2.2, f * 2 + now * 4, scratchB)
                end
                render.EndBeam()
            end
        end
    end

    self:DrawSparks(now, col, fade)
    self:DrawSmoke(now)
    self:DrawNameplate(now, ts, col, basePos, itemZ, fade)
end

function ENT:Draw()
    local burst = self:GetTiming()
    if not burst then
        self:DrawModel()
        return
    end

    local now = CurTime()
    local basePos = EntGetPos(self)
    local bp, rp

    if now < burst then
        bp = mClamp((now - self._start) / math.max(burst - self._start, 0.01), 0, 1)
        rp = 0
    else
        bp = 1
        rp = mClamp((now - burst) / self._reveal, 0, 1)
    end

    self:DrawAnimatedCase(now, burst, basePos, bp, rp)

    if VecDistToSqr(EntGetPos(LocalPlayer()), basePos) >= BRICKS_SERVER.CONFIG.GENERAL["3D2D Display Distance"] then return end

    local col = self:GetFXColor()

    if rp <= 0 then
        self:DrawBuildupFX(now, basePos, bp, col)
    else
        self:DrawRevealFX(now, burst, basePos, rp, col)
    end
end

function ENT:SpawnSmoke(now, n)
    self._smoke = self._smoke or {}
    local basePos = EntGetPos(self)
    local gz = self._groundZ or basePos.z
    for i = 1, n do
        local a = math.Rand(0, 6.2832)
        local r = math.Rand(6, 18)
        table.insert(self._smoke, {
            x = basePos.x + mCos(a) * r,
            y = basePos.y + mSin(a) * r,
            z = gz + math.Rand(2, 8),
            vx = mCos(a) * math.Rand(8, 24),
            vy = mSin(a) * math.Rand(8, 24),
            vz = math.Rand(6, 16),
            born = now,
            life = math.Rand(0.9, 1.6),
            size = math.Rand(14, 24),
            roll = math.Rand(0, 360)
        })
    end
end

function ENT:DrawSmoke(now)
    local smoke = self._smoke
    if not smoke then return end

    local eyePos = EyePos()
    render.SetMaterial(matSmoke)
    for i = 1, #smoke do
        local s = smoke[i]
        local age = now - s.born
        if age >= 0 and age < s.life then
            local frac = age / s.life
            renderPos.x = s.x + s.vx * age
            renderPos.y = s.y + s.vy * age
            renderPos.z = s.z + s.vz * age
            local sz = s.size + age * 38
            smokeColor.a = (1 - frac) * 115
            local dir = eyePos - renderPos
            dir:Normalize()
            render.DrawQuadEasy(renderPos, dir, sz, sz, smokeColor, s.roll + age * 25)
        end
    end
end

function ENT:SpawnSparks(now, n, speedMin, speedMax)
    self._sparks = self._sparks or {}
    local basePos = EntGetPos(self)
    for i = 1, n do
        local dx = math.Rand(-1, 1)
        local dy = math.Rand(-1, 1)
        local dz = math.Rand(0.5, 1.6)
        local spd = math.Rand(speedMin, speedMax)
        table.insert(self._sparks, {
            x = basePos.x,
            y = basePos.y,
            z = (self._groundZ or basePos.z) + 14,
            vx = dx * spd,
            vy = dy * spd,
            vz = dz * spd,
            born = now,
            life = math.Rand(0.55, 1.25),
            size = math.Rand(3, 8)
        })
    end
end

function ENT:PrepareAccessoryRewardPreview()
    local ent = self.winningItemEnt
    if not IsValid(ent) or not self._cfg or self._cfg.Type ~= "Accessory" then return end
    if self._accessoryPreviewEnt == ent and self._accessoryPreviewUsesPose then return end
    self._accessoryPreviewEnt = ent
    self._accessoryPreviewUsesPose = true
    self._accessoryPreviewScale = nil
    self._accessoryPreviewCenter = nil
    self._itemScale = nil
    ent:SetModelScale(1, 0)
    ent:ResetSequence(0)
    ent:SetCycle(0)
    ent:SetPlaybackRate(0)
    ent:SetupBones()
    local sequence = ent:GetSequenceInfo(0)
    local mn, mx = ent:GetModelBounds()
    if sequence and isvector(sequence.bbmin) and isvector(sequence.bbmax) then
        local size = sequence.bbmax - sequence.bbmin
        if size.x >= 0 and size.y >= 0 and size.z >= 0 and size:LengthSqr() > 0.000001 then
            mn, mx = sequence.bbmin, sequence.bbmax
        end
    end
    local extent = math.max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z)
    if extent <= 0.001 or extent >= 100000 or extent ~= extent then return end
    self._accessoryPreviewScale = mClamp(22 / extent, 0.001, 100)
    self._accessoryPreviewCenter = (mn + mx) * 0.5
    self._accessoryPreviewMins, self._accessoryPreviewMaxs = mn, mx
end

function ENT:UpdateRewardPreviewTransform(anchor, angles, pulse)
    local ent = self.winningItemEnt
    local baseScale = self._accessoryPreviewEnt == ent and self._accessoryPreviewScale
    local scale = pulse * (baseScale or 1)
    ent:SetAngles(angles)
    if baseScale then
        local correction = self._accessoryPreviewCenter * scale
        correction:Rotate(angles)
        ent:SetPos(anchor - correction)
    else
        ent:SetPos(anchor)
    end
    if baseScale or math.abs(scale - (self._itemScale or 0)) > 0.003 then
        self._itemScale = scale
        local matrix = Matrix()
        matrix:Scale(Vector(scale, scale, scale))
        ent:EnableMatrix("RenderMultiply", matrix)
        if baseScale then
            ent:SetRenderBounds(self._accessoryPreviewMins * scale, self._accessoryPreviewMaxs * scale)
        end
    end
end

function ENT:Think()
    local burst = self:GetTiming()
    if not burst then return end

    local now = CurTime()
    local basePos = EntGetPos(self)
    local grz = self._groundZ or basePos.z
    local bp = mClamp((now - self._start) / math.max(burst - self._start, 0.01), 0, 1)
    local isReveal = now >= burst

    self:ResolveWinning()
    local t = self._tier or 0.3

    if not self.CaseLogo and self._modelIcon and (self._logoTries or 0) > 0 and now >= (self._logoNext or 0) then
        self._logoNext = now + 0.5
        self._logoTries = self._logoTries - 1
        local this = self
        BRICKS_SERVER.Func.GetImage(self._modelIcon, function(mat)
            if IsValid(this) then
                this.CaseLogo = mat
            end
        end)
    end

    if not isReveal then
        if not self._chargeSnd then
            self._chargeSnd = CreateSound(self, "ambient/machines/combine_shield_touch_loop1.wav")
            self._chargeSnd:PlayEx(0.2, 60)
        end
        self._chargeSnd:ChangePitch(60 + 150 * bp * bp, 0.05)
        self._chargeSnd:ChangeVolume(0.22 + 0.5 * t * bp, 0.05)

        if t >= 0.35 then
            if bp > 0.4 and not self._crackle1 then
                self._crackle1 = true
                self:EmitSound("ambient/energy/spark1.wav", 66, 100, 0.5)
            end
            if bp > 0.7 and not self._crackle2 then
                self._crackle2 = true
                self:EmitSound("ambient/energy/spark6.wav", 68, 110, 0.55)
            end
            if bp > 0.92 and not self._crackle3 then
                self._crackle3 = true
                self:EmitSound("ambient/energy/spark3.wav", 70, 120, 0.6)
            end
        end
    else
        local ts = now - burst

        if not self._unlockDone then
            self._unlockDone = true
            if self._chargeSnd then
                self._chargeSnd:Stop()
            end
            if self._hasSeq then
                self:EmitSound("doors/latchunlocked1.wav", 72, 100, 0.9)
            end
        end

        local exitEx = 1 - self:GetExitFade(now, burst)
        if exitEx > 0 and not self._exitStarted then
            self._exitStarted = true
            self:EmitSound("weapons/physcannon/superphys_launch1.wav", 72, 118, 0.65)
            self:SpawnSparks(now, 10, 40, 90)
        end
        if self._hasSeq and exitEx >= 0.25 and not self._sinkStarted then
            self._sinkStarted = true
            local ed = EffectData()
            ed:SetOrigin(Vector(basePos.x, basePos.y, grz + 2))
            ed:SetNormal(upNormal)
            ed:SetScale(60)
            util.Effect("ThumperDust", ed)
            self:EmitSound("ambient/machines/thumper_hit.wav", 70, 95, 0.55)
            self:SpawnSmoke(now, 10)
        end

        if not self._hasSeq then
            for i = (self._cracked or 0) + 1, 3 do
                if ts > i * 0.25 then
                    self._cracked = i
                    self:EmitSound(crackSounds[i], 68, 95 + i * 10, 0.5)
                    self:SpawnSparks(now, 4, 30, 70)
                end
            end
        end

        if ts >= self._popAt and not self._burstDone then
            self._burstDone = true

            if t >= 0.55 then
                local ed = EffectData()
                ed:SetOrigin(Vector(basePos.x, basePos.y, grz + 18))
                util.Effect("cball_explode", ed)
            end

            if t < 0.35 then
                self:EmitSound("ambient/energy/zap5.wav", 70, 112, 0.6)
            else
                self:EmitSound("ambient/levels/labs/electric_explosion1.wav", 78, 108, 0.85)
            end
            if t >= 0.75 then
                self:EmitSound("ambient/levels/labs/electric_explosion5.wav", 82, 95, 1)
            end

            self:SpawnSparks(now, 12 + mFloor(34 * t), 60, 120 + 80 * t)
        end

        local cfg = self._cfg

        if cfg and ts >= self._riseAt then
            if not self._dingDone then
                self._dingDone = true
                self:EmitSound("garrysmod/content_downloaded.wav", 70, 108, 0.45 + 0.35 * t)
            end

            if not IsValid(self.winningItemEnt) and cfg.Model then
                self.winningItemEnt = ClientsideModel(cfg.Model)

                if IsValid(self.winningItemEnt) then
                    self.winningItemEnt:SetRenderMode(RENDERMODE_TRANSALPHA)
                    local key = self:GetWinningItemKey()
                    if string.StartWith(key, "ITEM_") then
                        local devConfigTable = BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes[cfg.Type or ""]
                        if devConfigTable and devConfigTable.ModelDisplay then
                            devConfigTable.ModelDisplay(self.winningItemEnt, cfg.ReqInfo)
                        end
                    end

                    if not BRICKS_SERVER.CONFIG.UNBOXING["Disable Item Halos"] and cfg.Rarity then
                        BRICKS_SERVER.TEMP.UnboxRewardEnts[cfg.Rarity] = BRICKS_SERVER.TEMP.UnboxRewardEnts[cfg.Rarity] or {}
                        table.insert(BRICKS_SERVER.TEMP.UnboxRewardEnts[cfg.Rarity], self.winningItemEnt)
                    end
                end
            end

            if IsValid(self.winningItemEnt) then
                self:PrepareAccessoryRewardPreview()
                local it = ts - self._riseAt
                local riseT = mClamp(it / 1.4, 0, 1)
                local h = 12 + 26 * smooth(riseT) + mSin(now * 1.8) * 1.6
                local fade = self:GetExitFade(now, burst)
                local ex = 1 - fade

                h = h + ex * math.sqrt(ex) * 1000

                if ex > 0 then
                    self._sparks = self._sparks or {}
                    if not self._nextTrail or now >= self._nextTrail then
                        self._nextTrail = now + 0.03
                        table.insert(self._sparks, {
                            x = basePos.x + math.Rand(-6, 6),
                            y = basePos.y + math.Rand(-6, 6),
                            z = grz + h,
                            vx = math.Rand(-25, 25),
                            vy = math.Rand(-25, 25),
                            vz = math.Rand(-60, -20),
                            born = now,
                            life = math.Rand(0.35, 0.6),
                            size = math.Rand(3, 6)
                        })
                    end
                end

                local ox, oy, oz = 0, 0, 0
                if self._isGlitched then
                    local gw, g = glitchWindow(now)
                    if gw then
                        ox = (g * 13) % 9 - 4
                        oy = (g * 7) % 9 - 4
                        oz = (g * 5) % 7 - 3
                        if not self._lastGlitchSnd or now - self._lastGlitchSnd > 0.45 then
                            self._lastGlitchSnd = now
                            self:EmitSound("weapons/physcannon/energy_disintegrate4.wav", 62, 140 + (g % 40), 0.3)
                        end
                    end
                end

                renderPos.x = basePos.x + ox
                renderPos.y = basePos.y + oy
                renderPos.z = grz + h + oz
                self._itemYaw = ((self._itemYaw or 0) + FrameTime() * (65 + 320 * ex)) % 360
                renderAng.p = 0
                renderAng.y = self._itemYaw
                renderAng.r = 0
                itemColor.a = 255 * mClamp((0.95 - ex) / 0.25, 0, 1)
                self.winningItemEnt:SetColor(itemColor)

                local s
                if it < 0.4 then
                    s = 0.45 + (it / 0.4) * 0.75
                elseif it < 0.65 then
                    s = 1.2 - ((it - 0.4) / 0.25) * 0.2
                else
                    s = 1
                end
                s = s * (1 - ex * 0.35)

                self:UpdateRewardPreviewTransform(renderPos, renderAng, s)

                self._itemZ = grz + h
            end
        end

        local interval = 0.22 - 0.12 * t
        if ts >= self._popAt and (not self._nextTrickle or now >= self._nextTrickle) then
            self._nextTrickle = now + interval
            self:SpawnSparks(now, 1, 25, 60)
        end
    end

    local dl = DynamicLight(self:EntIndex())
    if dl then
        local col = self:GetFXColor()
        lightPos.x = basePos.x
        lightPos.y = basePos.y
        lightPos.z = grz + 18
        dl.pos = lightPos
        dl.r = col.r
        dl.g = col.g
        dl.b = col.b
        if not isReveal then
            dl.brightness = (0.5 + 2 * bp) * (0.6 + 0.7 * t)
            dl.size = (80 + 150 * bp) * (0.7 + 0.6 * t)
        else
            local fts = now - burst - self._popAt
            local flash = (fts >= 0 and fts < 0.4) and (1 - fts / 0.4) or 0
            dl.brightness = (1.8 + 4.5 * flash) * (0.6 + 0.7 * t) * self:GetExitFade(now, burst)
            dl.size = 220 + 220 * flash
        end
        dl.decay = 1000
        dl.dietime = now + 0.2
    end

    local sparks = self._sparks
    if sparks then
        for i = #sparks, 1, -1 do
            if now - sparks[i].born >= sparks[i].life then
                table.remove(sparks, i)
            end
        end
    end

    local smoke = self._smoke
    if smoke then
        for i = #smoke, 1, -1 do
            if now - smoke[i].born >= smoke[i].life then
                table.remove(smoke, i)
            end
        end
    end

    self:FrameAdvance()
    self:SetNextClientThink(now)
    return true
end

function ENT:OnRemove()
    if self._chargeSnd then
        self._chargeSnd:Stop()
        self._chargeSnd = nil
    end
    if IsValid(self.winningItemEnt) then
        self.winningItemEnt:Remove()
    end
    self._sparks = nil
end

local whiteVector = Vector( 1, 1, 1 )
matproxy.Add({
    name = "CaseColor",
    init = function( self, mat, values )
    	self.ResultTo = values.resultvar
    end,
	bind = function( self, mat, ent )
		if not IsValid(ent) then return end
		local caseColor = ent:GetNWVector( "CaseColor", false )
		if( caseColor and isvector( caseColor ) ) then
			mat:SetVector( self.ResultTo, caseColor )
		else
			mat:SetVector( self.ResultTo, whiteVector )
		end
   end
})

matproxy.Add({
    name = "KeyColor",
    init = function( self, mat, values )
    	self.ResultTo = values.resultvar
    end,
	bind = function( self, mat, ent )
		if not IsValid(ent) then return end
		local keyColor = ent:GetNWVector( "KeyColor", false )
		if( keyColor and isvector( keyColor ) ) then
			mat:SetVector( self.ResultTo, keyColor )
		else
			mat:SetVector( self.ResultTo, whiteVector )
		end
   end
})

local originalMat = Material( "materials/sterling/brickwall_lootbox_logo" )
matproxy.Add({
    name = "CaseLogo",
    init = function( self, mat, values )
    	self.ResultTo = values.resultvar
    end,
	bind = function( self, mat, ent )
		if( ent.CaseLogo ) then
			mat:SetTexture( self.ResultTo, ent.CaseLogo:GetTexture( "$basetexture" ) )
		else
			mat:SetTexture( self.ResultTo, originalMat:GetTexture( "$basetexture" ) )
		end
   end
})

