-- oink.industries
-- lua source: addons/mutiny/lua/chifumas/core/overhead.lua
hook.Remove("PostPlayerDraw", "DarkRP_ChatIndicator")

local BASE = 0.25
local TIERS = {0.75, 1, 1.25, 1.5, 2, 2.5, 3, 4, 5, 6, 7}
local tierCount = #TIERS
local round = math.Round
local nameFonts, jobFonts, tagFonts = {}, {}, {}
local widthCache, tallCache = {}, {}

for i = 1, tierCount do
    local t = TIERS[i]
    nameFonts[i] = "MUTINY.Overhead.Name." .. i
    jobFonts[i] = "MUTINY.Overhead.Job." .. i
    tagFonts[i] = "MUTINY.Overhead.Tag." .. i
    surface.CreateFont(nameFonts[i], {font = "Open Sans SemiBold", size = round(18 * t), weight = 500, extended = true, antialias = true})
    surface.CreateFont(jobFonts[i], {font = "Open Sans SemiBold", size = round(16 * t), weight = 500, extended = true, antialias = true})
    surface.CreateFont(tagFonts[i], {font = "Open Sans SemiBold", size = round(10.5 * t), weight = 500, extended = true, antialias = true})
    widthCache[nameFonts[i]] = {}
    widthCache[jobFonts[i]] = {}
    widthCache[tagFonts[i]] = {}
end

local personMat, badgeMat, leafMat, iconsRequested

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntLookupAttachment = EntMeta.LookupAttachment
local EntGetAttachment = EntMeta.GetAttachment
local EntGetNWInt = EntMeta.GetNWInt
local EntGetColor4Part = EntMeta.GetColor4Part
local EntIsDormant = EntMeta.IsDormant
local PlyGetVehicle = PlyMeta.GetVehicle
local PlyIsTyping = PlyMeta.IsTyping
local PlyIsSpeaking = PlyMeta.IsSpeaking
local PlyVoiceVolume = PlyMeta.VoiceVolume
local PlyTeam = PlyMeta.Team
local isValid = IsValid
local playerGetAll = player.GetAll
local ipairs = ipairs
local disableClipping = DisableClipping
local start3d2d = cam.Start3D2D
local end3d2d = cam.End3D2D
local curTime = CurTime
local scrH = ScrH
local sin = math.sin
local tan = math.tan
local rad = math.rad
local ceil = math.ceil
local clamp = math.Clamp
local max = math.max
local surfaceSetFont = surface.SetFont
local surfaceGetTextSize = surface.GetTextSize
local surfaceSetTextPos = surface.SetTextPos
local surfaceSetTextColor = surface.SetTextColor
local surfaceDrawText = surface.DrawText
local surfaceSetMaterial = surface.SetMaterial
local surfaceSetDrawColor = surface.SetDrawColor
local surfaceDrawTexturedRect = surface.DrawTexturedRect
local roundedBox = draw.RoundedBox
local overheadLift = Vector(0, 0, 11)
local teamInfo = team.GetAllTeams()
local teamDefaultColor = Color(255, 255, 100, 255)
local renderPlayers = {}
local localPly = LocalPlayer()
local eyeIdCache = {}
local tierOf = setmetatable({}, {__mode = "k"})
local drawAngle = Angle(0, 0, 90)
local playerIsGov = false

local statusText = {"Wanted", "Damage banned", "Gagged", "Chat muted", "Spy", "New player"}
local statusOn = {false, false, false, false, false, false}
local pillRed = Color(205, 50, 50, 235)
local pillCol = {pillRed, pillRed, pillRed, pillRed, Color(222, 160, 48, 235), Color(46, 160, 84, 235)}
local bubbleCol = Color(13, 13, 13, 200)
local dotCol = Color(255, 255, 255, 255)
local barCol = Color(255, 255, 255, 255)

local function textWidth(font, text)
    local cache = widthCache[font]
    local w = cache[text]
    if not w then
        surfaceSetFont(font)
        local h
        w, h = surfaceGetTextSize(text)
        cache[text] = w
        tallCache[font] = h
    end
    return w
end

local function fontTall(font)
    local h = tallCache[font]
    if not h then
        surfaceSetFont(font)
        local _
        _, h = surfaceGetTextSize("W")
        tallCache[font] = h
    end
    return h
end

local liftCache = {}
local function liftColor(c)
    local key = c.r * 65536 + c.g * 256 + c.b
    local out = liftCache[key]
    if out then return out end
    local l = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
    if l >= 125 then
        out = Color(c.r, c.g, c.b)
    else
        local t = (125 - l) / (255 - l)
        out = Color(round(c.r + (255 - c.r) * t), round(c.g + (255 - c.g) * t), round(c.b + (255 - c.b) * t))
    end
    liftCache[key] = out
    return out
end

local function shadowText(text, font, x, y, r, g, b, o)
    surfaceSetFont(font)
    surfaceSetTextColor(0, 0, 0, 200)
    surfaceSetTextPos(ceil(x + o), ceil(y + o))
    surfaceDrawText(text)
    surfaceSetTextColor(r, g, b, 255)
    surfaceSetTextPos(ceil(x), ceil(y))
    surfaceDrawText(text)
end

local function shadowIcon(mat, x, y, s, o, r, g, b)
    if not mat then return end
    surfaceSetMaterial(mat)
    surfaceSetDrawColor(0, 0, 0, 120)
    surfaceDrawTexturedRect(x + o, y + o, s, s)
    surfaceSetDrawColor(r, g, b, 255)
    surfaceDrawTexturedRect(x, y, s, s)
end

local nextRenderUpdate = 0
hook.Add("Think", "MUTINY.HUD.GetRenderablePlayers", function()
    local now = curTime()
    if now < nextRenderUpdate then return end
    nextRenderUpdate = now + 0.1

    if not isValid(localPly) then
        localPly = LocalPlayer()
    end
    if not isValid(localPly) then return end

    local teamData = RPExtraTeams and RPExtraTeams[PlyTeam(localPly)]
    playerIsGov = teamData ~= nil and teamData.category == "Government"

    local count = 0
    local plypos = localPly:GetPos()

    for _, v in ipairs(playerGetAll()) do
        if v == localPly then continue end

        if plypos:DistToSqr(v:GetPos()) < 90000 or PlyIsSpeaking(v) then
            count = count + 1
            renderPlayers[count] = v
        end
    end

    for i = count + 1, #renderPlayers do
        renderPlayers[i] = nil
    end
end)

hook.Add("PostDrawTranslucentRenderables", "MUTINY.HUD.DrawOverheads", function(bDrawingDepth, bDrawingSkybox)
    if bDrawingDepth or bDrawingSkybox then return end
    if renderPlayers[1] == nil then return end

    if not isValid(localPly) then
        localPly = LocalPlayer()
    end
    if not isValid(localPly) then return end

    if not iconsRequested then
        iconsRequested = true
        PIXEL.GetImgur("mty_ovh_person", function(mat) personMat = mat end)
        PIXEL.GetImgur("mty_ovh_badge", function(mat) badgeMat = mat end)
        PIXEL.GetImgur("mty_ovh_leaf", function(mat) leafMat = mat end)
    end

    local plyInVehicle = localPly:InVehicle()

    if plyInVehicle then
        local veh = PlyGetVehicle(localPly)
        if isValid(veh) then
            local parent = veh:GetParent()
            if isValid(parent) and parent:GetClass() == "ent_poker_game" then
                return
            end
        end
    end

    local oldClip = disableClipping(true)
    local drawYaw = localPly:EyeAngles().y - 90
    if plyInVehicle then
        drawYaw = drawYaw + PlyGetVehicle(localPly):GetAngles().y
    end
    drawAngle.y = drawYaw
    local eyePos = EyePos()
    local eyeDir = EyeVector()
    local eyeDot = eyePos:Dot(eyeDir)
    local now = curTime()
    local pxScale = scrH() * BASE / (2 * tan(rad(max(localPly:GetFOV(), 10)) * 0.5) * 0.75)
    local disguised = disguisedPlayersHUD

    for _, v in ipairs(renderPlayers) do
        if not isValid(v) or EntIsDormant(v) then continue end
        if v:Health() < 1 then continue end
        local _, _, _, colA = EntGetColor4Part(v)
        if colA < 100 or v:GetNoDraw() then continue end
        if GANGTURF and GANGTURF.ShouldHidePlayer and GANGTURF:ShouldHidePlayer(v) then continue end

        local mdl = v:GetModel()
        local eyeId = eyeIdCache[mdl]
        if eyeId == nil then
            eyeId = EntLookupAttachment(v, "eyes")
            if eyeId and eyeId > 0 then
                eyeIdCache[mdl] = eyeId
            end
        end
        local eyes = eyeId and eyeId > 0 and EntGetAttachment(v, eyeId)
        local pos = (eyes and eyes.Pos or v:EyePos()) + overheadLift

        if pos:Dot(eyeDir) - eyeDot < -64 then continue end

        local px = pxScale / max(pos:Distance(eyePos), 1)
        local ti = tierOf[v]
        local f = ti and TIERS[ti]
        if not f or f < px * 0.9 or f > px * 1.4 then
            ti = tierCount
            for i = 1, tierCount do
                if TIERS[i] >= px * 0.97 then
                    ti = i
                    break
                end
            end
            tierOf[v] = ti
            f = TIERS[ti]
        end

        if (v.chifumas_banCheck or 0) <= now then
            v.chifumas_banCheck = now + 0.25
            v.chifumas_dmgBan = EntGetNWInt(v, "dmgbanEndTime", 0)
            v.chifumas_gagBan = EntGetNWInt(v, "gagbanEndTime", 0)
            v.chifumas_muteBan = EntGetNWInt(v, "mutebanEndTime", 0)
            v.chifumas_new = v:GetNW2Bool("MutinyNew", false)
        end

        local name = v:Name()
        local jobName = v:getDarkRPVar("job") or "Unknown"
        local wanted = v:getDarkRPVar("wanted") and true or false
        local nameFont, jobFont, tagFont = nameFonts[ti], jobFonts[ti], tagFonts[ti]

        statusOn[1] = wanted
        statusOn[2] = v.chifumas_dmgBan > 0
        statusOn[3] = v.chifumas_gagBan > 0
        statusOn[4] = v.chifumas_muteBan > 0
        statusOn[5] = playerIsGov and disguised ~= nil and disguised[v] == true
        statusOn[6] = v.chifumas_new

        start3d2d(pos, drawAngle, BASE / f)

        local y = 0
        local pillCount, pillTotal = 0, 0
        local padX = 6 * f
        for i = 1, 6 do
            if statusOn[i] then
                pillCount = pillCount + 1
                pillTotal = pillTotal + textWidth(tagFont, statusText[i]) + padX * 2
            end
        end

        if pillCount > 0 then
            local rowH, gap = 15 * f, 4 * f
            local tagH = fontTall(tagFont)
            local x = -(pillTotal + gap * (pillCount - 1)) * 0.5
            y = -rowH
            for i = 1, 6 do
                if statusOn[i] then
                    local text = statusText[i]
                    local w = textWidth(tagFont, text) + padX * 2
                    local spy = i == 5
                    roundedBox(rowH * 0.5, x, y, w, rowH, pillCol[i])
                    surfaceSetFont(tagFont)
                    if spy then
                        surfaceSetTextColor(24, 18, 6, 255)
                    else
                        surfaceSetTextColor(255, 255, 255, 255)
                    end
                    surfaceSetTextPos(ceil(x + padX), ceil(y + (rowH - tagH) * 0.5))
                    surfaceDrawText(text)
                    x = x + w + gap
                end
            end
            y = y - 5 * f
        end

        local teamData = teamInfo[PlyTeam(v)]
        local jobColor = liftColor(teamData and teamData.Color or teamDefaultColor)
        local jobW = textWidth(jobFont, jobName)
        local jobH = fontTall(jobFont)
        local iconS = 14 * f
        local jx = -(jobW + iconS + 5 * f) * 0.5
        y = y - jobH
        shadowIcon(badgeMat, jx, y + (jobH - iconS) * 0.5, iconS, 0.6 * f, 255, 255, 255)
        shadowText(jobName, jobFont, jx + iconS + 5 * f, y, jobColor.r, jobColor.g, jobColor.b, f)

        y = y - 2 * f
        local nameW = textWidth(nameFont, name)
        local nameH = fontTall(nameFont)
        iconS = 15 * f
        local nx = -(nameW + iconS + 5 * f) * 0.5
        y = y - nameH
        local nr, ng, nb = 255, 255, 255
        if wanted then
            nr, ng, nb = 240, 72, 72
        end
        if v.chifumas_new and leafMat then
            shadowIcon(leafMat, nx, y + (nameH - iconS) * 0.5, iconS, 0.6 * f, 92, 214, 128)
        else
            shadowIcon(personMat, nx, y + (nameH - iconS) * 0.5, iconS, 0.6 * f, nr, ng, nb)
        end
        shadowText(name, nameFont, nx + iconS + 5 * f, y, nr, ng, nb, f)

        local speaking = PlyIsSpeaking(v)
        if speaking or PlyIsTyping(v) then
            local bw, bh = 32 * f, 16 * f
            local by = y - 6 * f - bh
            roundedBox(bh * 0.5, -bw * 0.5, by, bw, bh, bubbleCol)
            local cy = by + bh * 0.5
            if speaking then
                local vol = PlyVoiceVolume(v)
                local barW, barGap = 2.4 * f, 2.2 * f
                local bx = -(4 * barW + 3 * barGap) * 0.5
                for i = 0, 3 do
                    local amp = clamp(vol * (0.5 + 0.5 * sin(now * 13 + i * 2.1)) * (i == 1 and 1.15 or i == 2 and 1 or 0.8), 0, 1)
                    local h = barW + (10.5 * f - barW) * amp
                    roundedBox(barW * 0.5, bx + i * (barW + barGap), cy - h * 0.5, barW, h, barCol)
                end
            else
                local r = 2.1 * f
                for i = 0, 2 do
                    local p = sin(now * 7 - i * 0.9) * 0.5 + 0.5
                    dotCol.a = 95 + 160 * p
                    roundedBox(r, (i - 1) * 7 * f - r, cy - p * 1.3 * f - r, r * 2, r * 2, dotCol)
                end
            end
        end

        end3d2d()
    end

    disableClipping(oldClip)
end)

