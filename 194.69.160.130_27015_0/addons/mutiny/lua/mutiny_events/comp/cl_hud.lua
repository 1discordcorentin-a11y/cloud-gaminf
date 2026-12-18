-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/comp/cl_hud.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local EntAlive = EntMeta.Alive
local EntHealth = EntMeta.Health
local VecDistToSqr = VecMeta.DistToSqr
local EntEyeAngles = EntMeta.EyeAngles
local PlyChatPrint = PlyMeta.ChatPrint
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local pairs = pairs
local ipairs = ipairs
local CurTime = CurTime
local ScrW, ScrH = ScrW, ScrH
local math_floor = math.floor
local math_max = math.max
local math_min = math.min
local math_Clamp = math.Clamp
local draw_RoundedBox = draw.RoundedBox
local draw_SimpleText = draw.SimpleText
local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawRect = surface.DrawRect

hook.Remove("HUDPaint", "MutinyComp_HUD")
hook.Remove("HUDPaint", "MutinyComp_SpectatorHUD")
hook.Remove("HUDPaint", "MutinyComp_SpectatorESP")
hook.Remove("HUDPaint", "MutinyComp_BombCarrierOverhead")
hook.Remove("HUDPaint", "MutinyComp_BombFlash")
hook.Remove("HUDPaint", "MutinyComp_BombPlantedNotify")
hook.Remove("HUDPaint", "MutinyComp_MatchFoundAlways")
hook.Remove("PostDrawTranslucentRenderables", "MutinyComp_BombSites3D")
hook.Remove("PreDrawHalos", "MutinyComp_TeammateGlow")
hook.Remove("PreDrawHalos", "MutinyComp_DroppedBombGlow")
hook.Remove("PlayerBindPress", "MutinyComp_SpectatorControls")
hook.Remove("PreDrawPlayerHands", "MutinyComp_HideSpectatorHands")
hook.Remove("PreDrawViewModel", "MutinyComp_HideSpectatorViewModel")
hook.Remove("PrePlayerDraw", "MutinyComp_CloakSpectator")
hook.Remove("HUDShouldDraw", "MutinyComp_HideHUDForSpectators")
hook.Remove("CalcView", "MutinyComp_BombShake")
hook.Remove("MutinyComp.ModeChanged", "MutinyComp_HUDHookManager")
hook.Remove("PlayerDisconnected", "MutinyComp_CleanupAvatars")

local hudEnabled = true
local avatarContainer = nil
local playerAvatarPanels = {}
local beamMat = Material("cable/redlaser")
local glowMat = Material("sprites/light_glow02_add")
local skullMat = Material("xenin/party/skull.png", "smooth")
local gradientDownMat = Material("gui/gradient_down")

local cachedDroppedBombs = {}
local function UpdateDroppedBombCache()
    cachedDroppedBombs = {}
    for _, ent in ipairs(ents.GetAll()) do
        if IsValid(ent) and ent:GetNWBool("MutinyComp_DroppedBomb", false) then
            table.insert(cachedDroppedBombs, ent)
        end
    end
end

hook.Add("OnEntityCreated", "MutinyComp_TrackDroppedBombs", function(ent)
    timer.Simple(0.5, function()
        if IsValid(ent) and ent:GetNWBool("MutinyComp_DroppedBomb", false) then
            local found = false
            for _, e in ipairs(cachedDroppedBombs) do
                if e == ent then found = true break end
            end
            if not found then
                table.insert(cachedDroppedBombs, ent)
            end
        end
    end)
end)

hook.Add("EntityRemoved", "MutinyComp_TrackDroppedBombs", function(ent)
    for i = #cachedDroppedBombs, 1, -1 do
        if cachedDroppedBombs[i] == ent then
            table.remove(cachedDroppedBombs, i)
            break
        end
    end
end)

hook.Add("InitPostEntity", "MutinyComp_InitBombCache", UpdateDroppedBombCache)

timer.Create("MutinyComp_DroppedBombCacheRefresh", 1, 0, function()
    if not MutinyComp or not MutinyComp.State then return end
    if MutinyComp.State.roundActive and not MutinyComp.State.bombPlanted then
        UpdateDroppedBombCache()
    end
end)
local rosterCache = { attackers = {}, defenders = {} }
local function UpdateRosterCache()
    local att, def = rosterCache.attackers, rosterCache.defenders
    local na, nd = 0, 0
    for _, ply in player.Iterator() do
        local team = MutinyComp.GetPlayerCompTeam(ply)
        if team == "attackers" then
            na = na + 1
            att[na] = ply
        elseif team == "defenders" then
            nd = nd + 1
            def[nd] = ply
        end
    end
    for i = #att, na + 1, -1 do att[i] = nil end
    for i = #def, nd + 1, -1 do def[i] = nil end
end

local bombMat = Material("icon16/bomb.png", "smooth")

local function GetPlayerMoney(ply)
    if not IsValid(ply) then return 800 end
    return MutinyComp.PlayerMoney[ply:EntIndex()] or 800
end

local function GetAvatarContainer()
    if not IsValid(avatarContainer) then
        avatarContainer = vgui.Create("DPanel")
        avatarContainer:SetPos(0, 0)
        avatarContainer:SetSize(ScrW(), ScrH())
        avatarContainer:SetMouseInputEnabled(false)
        avatarContainer:SetKeyboardInputEnabled(false)
        avatarContainer.Paint = function() end
        playerAvatarPanels = {}
    end
    return avatarContainer
end

local function GetOrCreateAvatar(ply, x, y, size)
    if not IsValid(ply) then return nil end
    local steamid = ply:SteamID64()
    local container = GetAvatarContainer()

    if not playerAvatarPanels[steamid] or not IsValid(playerAvatarPanels[steamid]) then
        local avatar = vgui.Create("AvatarImage", container)
        avatar:SetSize(math.Round(size or 28), math.Round(size or 28))
        avatar:SetPlayer(ply, 64)
        playerAvatarPanels[steamid] = avatar
    end

    local avatar = playerAvatarPanels[steamid]
    local screenX, screenY = MutinyHUD.ToScreen(x, y)
    local screenSize = MutinyHUD.ScaleVal(size or 28)
    avatar:SetPos(math.Round(screenX), math.Round(screenY))
    avatar:SetSize(math.Round(screenSize), math.Round(screenSize))
    avatar:SetVisible(true)

    return avatar
end

local function HideAllAvatars()
    for _, avatar in pairs(playerAvatarPanels) do
        if IsValid(avatar) then
            avatar:SetVisible(false)
        end
    end
end

local function FormatTime(seconds)
    seconds = math.max(0, math.floor(seconds))
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function DrawPlayerCard(x, y, ply, isAttacker, isAlive, showMoney)
    local ss = ScrH() / 1080
    local cardW, cardH = 40 * ss, 40 * ss
    local teamColor = isAttacker and MutinyComp.Colors.attackers or MutinyComp.Colors.defenders
    local bgColor = isAlive and ColorAlpha(teamColor, 100) or ColorAlpha(Color(30, 30, 30), 220)
    local borderColor = isAlive and teamColor or Color(60, 60, 60)

    draw.RoundedBox(4 * ss, x, y, cardW, cardH, bgColor)
    draw.RoundedBox(0, x, y + cardH - 2 * ss, cardW, 2 * ss, borderColor)

    if IsValid(ply) then
        local avatar = GetOrCreateAvatar(ply, x + 2 * ss, y + 2 * ss, cardW - 4 * ss)

        if not isAlive then
            if avatar then avatar:SetVisible(false) end
            draw.RoundedBox(4 * ss, x + 2 * ss, y + 2 * ss, cardW - 4 * ss, cardH - 4 * ss, Color(40, 40, 40, 200))
            surface.SetMaterial(skullMat)
            surface.SetDrawColor(255, 255, 255, 230)
            local skullSize = cardW - 8 * ss
            surface.DrawTexturedRect(x + 4 * ss, y + 4 * ss, skullSize, skullSize)
        end

        if showMoney and isAlive then
            local money = GetPlayerMoney(ply)
            local moneyText = "$" .. money
            MutinyComp.ShadowText(moneyText, "MutinyComp.TextSmall", x + cardW/2, y + cardH + 5 * ss, MutinyComp.Colors.money, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
    end
end

local function DrawTeamPlayersHUD()
    if MutinyComp.MatchFoundTime then
        HideAllAvatars()
        return
    end

    if not MutinyComp.IsInTeam() then
        HideAllAvatars()
        return
    end

    local team = MutinyComp.GetLocalTeam()
    if team == "spectators" or team == "none" then
        if not MutinyComp.State.roundActive then
            HideAllAvatars()
            return
        end
    end

    HideAllAvatars()

    if not MutinyHUD.Begin("comp.roundheader") then return end

    local ss = ScrH() / 1080
    local scrW = ScrW()
    local centerX = scrW / 2
    local topY = 10 * ss

    local freezeTimeLeft = (MutinyComp.State.frozenUntil or 0) - CurTime()
    local showFreeze = freezeTimeLeft > 0 and MutinyComp.State.roundActive

    local timerW, timerH = 90 * ss, 55 * ss
    local timerX = centerX - timerW / 2

    draw.RoundedBox(8 * ss, timerX, topY, timerW, timerH, ColorAlpha(MutinyComp.Colors.background, 240))

    local timeLeft = math.max(0, MutinyComp.State.roundEndTime - CurTime())
    local timeColor = MutinyComp.Colors.text

    if not MutinyComp.State.roundActive then
        MutinyComp.ShadowText("--:--", "MutinyComp.HUDLarge", centerX, topY + 18 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        local currentRound = MutinyComp.State.currentRound or 1
        local maxRounds = MutinyComp.State.maxRounds or 12
        local roundText = "Round " .. currentRound .. "/" .. maxRounds
        MutinyComp.ShadowText(roundText, "MutinyComp.TextSmall", centerX, topY + 42 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    elseif MutinyComp.State.gameFrozen then
        local pulse = math.sin(CurTime() * 3) * 0.3 + 0.7
        MutinyComp.ShadowText("PAUSED", "MutinyComp.Header", centerX, topY + 18 * ss, ColorAlpha(MutinyComp.Colors.warning, 255 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText("Waiting for admin", "MutinyComp.TextSmall", centerX, topY + 42 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    elseif showFreeze then
        local freezeCol = (team == "attackers" or team == "defenders") and MutinyComp.GetTeamColor(team) or MutinyComp.Colors.primary
        timeColor = freezeCol
        MutinyComp.ShadowText(math.ceil(freezeTimeLeft), "MutinyComp.HUDLarge", centerX, topY + 18 * ss, timeColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText("FREEZE", "MutinyComp.TextSmall", centerX, topY + 42 * ss, freezeCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    elseif MutinyComp.State.bombPlanted then
        local pulse = math.sin(CurTime() * 8) * 0.4 + 0.6
        timeColor = ColorAlpha(MutinyComp.Colors.warning, 255 * pulse)

        local iconSize = 28 * ss
        surface.SetMaterial(bombMat)
        surface.SetDrawColor(MutinyComp.Colors.warning.r, MutinyComp.Colors.warning.g, MutinyComp.Colors.warning.b, 255 * pulse)
        surface.DrawTexturedRect(centerX - iconSize/2, topY + 8 * ss, iconSize, iconSize)

        MutinyComp.ShadowText("PLANTED", "MutinyComp.TextSmall", centerX, topY + 42 * ss, MutinyComp.Colors.warning, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        if timeLeft <= 10 then
            timeColor = MutinyComp.Colors.error
        end
        MutinyComp.ShadowText(FormatTime(timeLeft), "MutinyComp.HUDLarge", centerX, topY + 18 * ss, timeColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        local currentRound = MutinyComp.State.currentRound or 1
        local maxRounds = MutinyComp.State.maxRounds or 12
        local roundText = "Round " .. currentRound .. "/" .. maxRounds
        MutinyComp.ShadowText(roundText, "MutinyComp.TextSmall", centerX, topY + 42 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local attackers = rosterCache.attackers
    local defenders = rosterCache.defenders
    local localTeam = MutinyComp.GetLocalTeam()

    local cardSize = 40 * ss
    local cardSpacing = 10 * ss
    local scoreBoxW = 50 * ss
    local scoreBoxH = timerH

    local attX = timerX - scoreBoxW - 10 * ss
    draw.RoundedBox(8 * ss, attX, topY, scoreBoxW, scoreBoxH, ColorAlpha(MutinyComp.Colors.attackers, 100))
    MutinyComp.ShadowText(tostring(MutinyComp.State.score.attackers or 0), "MutinyComp.HUDLarge", attX + scoreBoxW/2, topY + scoreBoxH/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local showAttMoney = (localTeam == "attackers" or localTeam == "spectators")
    for i, ply in ipairs(attackers) do
        local cardX = attX - (i * (cardSize + cardSpacing))
        local isAlive = IsValid(ply) and not MutinyComp.IsPlayerCompDead(ply)
        DrawPlayerCard(cardX, topY + 11 * ss, ply, true, isAlive, showAttMoney)
    end

    local defX = timerX + timerW + 10 * ss
    draw.RoundedBox(8 * ss, defX, topY, scoreBoxW, scoreBoxH, ColorAlpha(MutinyComp.Colors.defenders, 100))
    MutinyComp.ShadowText(tostring(MutinyComp.State.score.defenders or 0), "MutinyComp.HUDLarge", defX + scoreBoxW/2, topY + scoreBoxH/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local showDefMoney = (localTeam == "defenders" or localTeam == "spectators")
    for i, ply in ipairs(defenders) do
        local cardX = defX + scoreBoxW + cardSpacing + ((i - 1) * (cardSize + cardSpacing))
        local isAlive = IsValid(ply) and not MutinyComp.IsPlayerCompDead(ply)
        DrawPlayerCard(cardX, topY + 11 * ss, ply, false, isAlive, showDefMoney)
    end

    MutinyHUD.End()
end

local function DrawSeriesHUD()
    local series = MutinyComp.SeriesState
    if not series or not series.active then return end

    local localTeam = MutinyComp.GetLocalTeam()
    if localTeam == "none" and not MutinyComp.State.matchActive then return end

    if not MutinyHUD.Begin("comp.seriesbar") then return end

    local ss = ScrH() / 1080
    local centerX = ScrW() / 2

    local barW = 320 * ss
    local barH = 26 * ss
    local barX = centerX - barW / 2
    local barY = (MutinyComp.State.bombPlanted and 112 or 72) * ss

    draw.RoundedBox(6 * ss, barX, barY, barW, barH, ColorAlpha(MutinyComp.Colors.background, 220))
    draw.RoundedBox(0, barX, barY, barW, 2 * ss, ColorAlpha(MutinyComp.Colors.warning, 160))

    local gameLabel = "GAME " .. math.min((series.currentGame or 0) + 1, series.totalGames or 1) .. "/" .. (series.totalGames or 1)
    if series.status == "voting" then
        local pulse = math.sin(CurTime() * 4) * 0.3 + 0.7
        gameLabel = "MAP VOTE"
        MutinyComp.ShadowText(gameLabel, "MutinyComp.TextTiny", barX + 10 * ss, barY + barH / 2, ColorAlpha(MutinyComp.Colors.warning, 255 * pulse), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    else
        MutinyComp.ShadowText(gameLabel, "MutinyComp.TextTiny", barX + 10 * ss, barY + barH / 2, MutinyComp.Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local scoreText = (series.nameA or "Team A") .. "  " .. (series.winsA or 0) .. " - " .. (series.winsB or 0) .. "  " .. (series.nameB or "Team B")
    MutinyComp.ShadowText(scoreText, "MutinyComp.TextSmall", centerX + 24 * ss, barY + barH / 2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    MutinyHUD.End()
end

local function DrawBottomHUD()
    if not MutinyComp.State.roundActive then return end
    if not MutinyComp.IsInTeam() then return end

    local team = MutinyComp.GetLocalTeam()
    if team == "spectators" then return end
    if MutinyComp.IsPlayerCompDead(LocalPlayer()) then return end

    if not MutinyHUD.Begin("comp.bottompanel") then return end

    local ss = ScrH() / 1080
    local scrW, scrH = ScrW(), ScrH()
    local centerX = scrW / 2

    local buyTimeLeft = math.max(0, MutinyComp.State.buyTimeEnd - CurTime())
    local showBuyHint = buyTimeLeft > 0

    local panelW = 180 * ss
    local panelH = showBuyHint and 80 * ss or 50 * ss
    local panelX = centerX - panelW / 2
    local panelY = scrH - panelH - 15 * ss

    draw.RoundedBox(8 * ss, panelX, panelY, panelW, panelH, ColorAlpha(MutinyComp.Colors.background, 230))

    local teamColor = MutinyComp.GetTeamColor(team)
    local teamName = string.upper(MutinyComp.GetTeamDisplayName(team))
    if #teamName > 20 then
        teamName = string.sub(teamName, 1, 18) .. "..."
    end

    draw.RoundedBox(0, panelX, panelY, 3 * ss, panelH, teamColor)
    draw.RoundedBox(0, panelX + panelW - 3 * ss, panelY, 3 * ss, panelH, teamColor)

    if showBuyHint then
        MutinyComp.ShadowText(teamName, "MutinyComp.TextSmall", centerX, panelY + 12 * ss, teamColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText("$" .. GetPlayerMoney(LocalPlayer()), "MutinyComp.Header", centerX, panelY + 32 * ss, MutinyComp.Colors.money, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local barW = panelW - 16 * ss
        local progress = buyTimeLeft / MutinyComp.Config.BuyTime
        draw.RoundedBox(2 * ss, panelX + 8 * ss, panelY + 50 * ss, barW, 3 * ss, MutinyComp.Colors.backgroundLight)
        draw.RoundedBox(2 * ss, panelX + 8 * ss, panelY + 50 * ss, barW * progress, 3 * ss, MutinyComp.Colors.money)

        local pulse = math.sin(CurTime() * 4) * 0.3 + 0.7
        local hintColor = buyTimeLeft <= 5 and ColorAlpha(MutinyComp.Colors.warning, 255 * pulse) or MutinyComp.Colors.textMuted
        MutinyComp.ShadowText("Press B to buy (" .. math.ceil(buyTimeLeft) .. "s)", "MutinyComp.TextSmall", centerX, panelY + 68 * ss, hintColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        MutinyComp.ShadowText(teamName, "MutinyComp.TextSmall", centerX, panelY + 12 * ss, teamColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText("$" .. GetPlayerMoney(LocalPlayer()), "MutinyComp.Header", centerX, panelY + 32 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    MutinyHUD.End()
end

local function DrawActionBar()
    if not MutinyComp.Actions.isPlanting and not MutinyComp.Actions.isDefusing then return end

    if not MutinyHUD.Begin("comp.actionbar") then return end

    local ss = ScrH() / 1080
    local scrW, scrH = ScrW(), ScrH()

    local barW = 280 * ss
    local barH = 25 * ss
    local barX = scrW / 2 - barW / 2
    local barY = scrH / 2 + 70 * ss

    local progress = MutinyComp.Actions.isPlanting and MutinyComp.Actions.plantProgress or MutinyComp.Actions.defuseProgress
    local actionText = MutinyComp.Actions.isPlanting and "PLANTING..." or "DEFUSING..."
    local actionColor = MutinyComp.Actions.isPlanting and MutinyComp.Colors.warning or MutinyComp.Colors.success

    draw.RoundedBox(8 * ss, barX - 10 * ss, barY - 30 * ss, barW + 20 * ss, barH + 40 * ss, ColorAlpha(MutinyComp.Colors.background, 230))

    MutinyComp.ShadowText(actionText, "MutinyComp.Text", scrW / 2, barY - 12 * ss, actionColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    draw.RoundedBox(4 * ss, barX, barY, barW, barH, MutinyComp.Colors.backgroundLight)
    if progress > 0 then
        draw.RoundedBox(4 * ss, barX, barY, barW * math.min(1, progress), barH, actionColor)
    end

    local pctText = math.floor(progress * 100) .. "%"
    MutinyComp.ShadowText(pctText, "MutinyComp.TextSmall", scrW / 2, barY + barH / 2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    MutinyHUD.End()
end

local function DrawBombSiteMarkers2D()
    if not MutinyComp.State.roundActive then return end
    if not MutinyComp.IsInTeam() then return end

    local ss = ScrH() / 1080
    local lp = LocalPlayer()
    local team = MutinyComp.GetLocalTeam()
    local hasBomb = team == "attackers" and lp:HasWeapon("weapon_csgo_c4")
    local lpPos = EntGetPos(lp)

    for i, site in ipairs(MutinyComp.BombSites) do
        local dist = lpPos:Distance(site.pos)
        local screenPos = site.pos:ToScreen()

        if screenPos.visible then
            if dist < 400 then continue end

            local distMeters = math.Round(dist / 52.49)
            local siteColor = team == "attackers" and MutinyComp.Colors.attackers or MutinyComp.Colors.defenders
            local siteName = site.name or ("Site " .. string.char(64 + i))

            local pulseScale = 1 + math.sin(CurTime() * 3) * 0.15
            local markerSize = 10 * ss * pulseScale

            surface.SetDrawColor(siteColor.r, siteColor.g, siteColor.b, 60)
            draw.NoTexture()
            draw.Circle(screenPos.x, screenPos.y - 50 * ss, markerSize * 1.8, 24)

            surface.SetDrawColor(0, 0, 0, 200)
            draw.Circle(screenPos.x, screenPos.y - 50 * ss, markerSize, 24)

            surface.SetDrawColor(siteColor.r, siteColor.g, siteColor.b, 255)
            draw.Circle(screenPos.x, screenPos.y - 50 * ss, markerSize - 2 * ss, 24)

            local text = siteName .. " - " .. distMeters .. "m"
            surface.SetFont("MutinyComp.TextSmall")
            local tw = surface.GetTextSize(text)

            draw.RoundedBox(4 * ss, screenPos.x - tw/2 - 8 * ss, screenPos.y - 35 * ss, tw + 16 * ss, 22 * ss, ColorAlpha(MutinyComp.Colors.background, 200))
            MutinyComp.ShadowText(text, "MutinyComp.TextSmall", screenPos.x, screenPos.y - 24 * ss, siteColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            local ang = math.atan2(screenPos.y - ScrH() / 2, screenPos.x - ScrW() / 2)
            local radius = math.min(ScrW(), ScrH()) * 0.42

            local edgeX = ScrW() / 2 + math.cos(ang) * radius
            local edgeY = ScrH() / 2 + math.sin(ang) * radius

            local siteColor = team == "attackers" and MutinyComp.Colors.attackers or MutinyComp.Colors.defenders
            local siteName = site.name or string.char(64 + i)

            surface.SetDrawColor(siteColor.r, siteColor.g, siteColor.b, 220)
            draw.NoTexture()
            draw.Circle(edgeX, edgeY, 12 * ss, 24)

            draw.SimpleText(siteName, "MutinyComp.TextSmall", edgeX, edgeY, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

local function DrawBombMarker()
    if not MutinyComp.State.roundActive then return end
    if not MutinyComp.State.bombPlanted then return end

    local team = MutinyComp.GetLocalTeam()
    if team ~= "defenders" then return end

    local bombPos = MutinyComp.State.bombPos
    if not bombPos then return end

    local dist = EntGetPos(LocalPlayer()):Distance(bombPos)
    if dist > 500 then return end

    local screenPos = bombPos:ToScreen()
    if not screenPos.visible then return end

    local ss = ScrH() / 1080
    local pulse = math.sin(CurTime() * 6) * 0.3 + 0.7

    if dist <= 100 then
        MutinyComp.ShadowText("Hold E to defuse", "MutinyComp.Text", screenPos.x, screenPos.y - 20 * ss, ColorAlpha(MutinyComp.Colors.success, 255 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        MutinyComp.ShadowText("BOMB", "MutinyComp.TextSmall", screenPos.x, screenPos.y, ColorAlpha(MutinyComp.Colors.warning, 255 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function DrawDroppedBombIndicator()
    if not MutinyComp.State.roundActive then return end
    if MutinyComp.State.bombPlanted then return end

    local team = MutinyComp.GetLocalTeam()
    if team ~= "attackers" and team ~= "spectators" then return end

    local ss = ScrH() / 1080
    local lpPos = EntGetPos(LocalPlayer())

    for _, ent in ipairs(cachedDroppedBombs) do
        if not IsValid(ent) then continue end

        local bombPos = EntGetPos(ent) + Vector(0, 0, 30)
        local dist = lpPos:Distance(bombPos)
        local screenPos = bombPos:ToScreen()

        local pulse = math.sin(CurTime() * 4) * 0.3 + 0.7
        local bounce = math.sin(CurTime() * 2) * 5 * ss

        if screenPos.visible then
            local markerY = screenPos.y - 35 * ss + bounce

            draw.RoundedBox(4 * ss, screenPos.x - 52 * ss, markerY - 9 * ss, 104 * ss, 22 * ss, ColorAlpha(MutinyComp.Colors.background, 220))
            draw.RoundedBox(0, screenPos.x - 52 * ss, markerY - 9 * ss, 104 * ss, 2 * ss, ColorAlpha(MutinyComp.Colors.warning, 255 * pulse))

            MutinyComp.ShadowText("BOMB DROPPED", "MutinyComp.TextTiny", screenPos.x, markerY, ColorAlpha(MutinyComp.Colors.warning, 255 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if dist <= 100 then
                MutinyComp.ShadowText("Press E to pickup", "MutinyComp.TextTiny", screenPos.x, markerY + 16 * ss, ColorAlpha(MutinyComp.Colors.success, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                local distMeters = math.Round(dist / 52.49)
                draw.SimpleText(distMeters .. "m", "MutinyComp.TextTiny", screenPos.x, markerY + 16 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        else
            local ang = math.atan2(screenPos.y - ScrH() / 2, screenPos.x - ScrW() / 2)
            local radius = math.min(ScrW(), ScrH()) * 0.38

            local edgeX = ScrW() / 2 + math.cos(ang) * radius
            local edgeY = ScrH() / 2 + math.sin(ang) * radius

            draw.RoundedBox(6 * ss, edgeX - 35 * ss, edgeY - 12 * ss, 70 * ss, 24 * ss, ColorAlpha(MutinyComp.Colors.background, 200))
            surface.SetDrawColor(MutinyComp.Colors.warning.r, MutinyComp.Colors.warning.g, MutinyComp.Colors.warning.b, 255 * pulse)
            draw.NoTexture()
            draw.Circle(edgeX, edgeY, 8 * ss, 16)

            draw.SimpleText("C4", "MutinyComp.TextSmall", edgeX, edgeY, Color(0, 0, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

local function DrawSpectatorInfo()
    if not MutinyComp.State.roundActive then return end

    local ply = LocalPlayer()
    if MutinyComp.IsPlayerCompDead(ply) then return end
    if MutinyComp.GetLocalTeam() == "spectators" then return end
    if EntAlive(ply) then return end
    if ply:GetObserverMode() == OBS_MODE_NONE then return end

    local target = ply:GetObserverTarget()
    if not IsValid(target) then return end
    if not target:IsPlayer() then return end

    if not MutinyHUD.Begin("comp.spectatorinfo") then return end

    local ss = ScrH() / 1080
    local scrW, scrH = ScrW(), ScrH()

    local panelW = 220 * ss
    local panelH = 45 * ss
    local panelX = scrW / 2 - panelW / 2
    local panelY = scrH - panelH - 90 * ss

    draw.RoundedBox(8 * ss, panelX, panelY, panelW, panelH, ColorAlpha(MutinyComp.Colors.background, 220))

    MutinyComp.ShadowText("SPECTATING", "MutinyComp.TextSmall", panelX + panelW / 2, panelY + 10 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    MutinyComp.ShadowText(target:Nick(), "MutinyComp.Text", panelX + panelW / 2, panelY + 28 * ss, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    MutinyHUD.End()
end

if not draw.Circle then
    function draw.Circle(x, y, radius, seg)
        local cir = {}
        table.insert(cir, { x = x, y = y, u = 0, v = 0 })
        for i = 0, seg do
            local a = math.rad((i / seg) * -360)
            table.insert(cir, { x = x + math.sin(a) * radius, y = y + math.cos(a) * radius, u = 0, v = 0 })
        end
        local a = math.rad(0)
        table.insert(cir, { x = x + math.sin(a) * radius, y = y + math.cos(a) * radius, u = 0, v = 0 })
        surface.DrawPoly(cir)
    end
end

local function HUDPaint_Main()
    if not hudEnabled then return end

    DrawTeamPlayersHUD()
    DrawSeriesHUD()
    DrawBottomHUD()
    DrawActionBar()
    DrawBombSiteMarkers2D()
    DrawBombMarker()
    DrawDroppedBombIndicator()
    DrawSpectatorInfo()
end

local bombSiteCache = {}
local bombSiteCacheRef = nil

local function BuildBombSiteCache()
    bombSiteCache = {}
    local sites = MutinyComp.BombSites
    for i, site in ipairs(sites) do
        local tr = util.TraceLine({
            start = site.pos + Vector(0, 0, 50),
            endpos = site.pos - Vector(0, 0, 500),
            filter = LocalPlayer()
        })
        local groundPos = tr.Hit and tr.HitPos or site.pos

        local segments = 48
        local radius = site.radius
        local cosT, sinT = {}, {}
        for k = 0, segments + 1 do
            local angle = (k / segments) * math.pi * 2
            cosT[k] = math.cos(angle)
            sinT[k] = math.sin(angle)
        end

        local circleVerts = {}
        circleVerts[1] = { x = 0, y = 0, u = 0, v = 0 }
        for j = 0, segments do
            circleVerts[#circleVerts + 1] = { x = cosT[j] * radius, y = sinT[j] * radius, u = 0, v = 0 }
        end

        local outerRadius = radius
        local innerRadius = radius - 8
        local outlineQuads = {}
        for j = 0, segments do
            outlineQuads[#outlineQuads + 1] = {
                { x = cosT[j] * outerRadius, y = sinT[j] * outerRadius, u = 0, v = 0 },
                { x = cosT[j + 1] * outerRadius, y = sinT[j + 1] * outerRadius, u = 0, v = 0 },
                { x = cosT[j + 1] * innerRadius, y = sinT[j + 1] * innerRadius, u = 0, v = 0 },
                { x = cosT[j] * innerRadius, y = sinT[j] * innerRadius, u = 0, v = 0 }
            }
        end

        local pulseQuads = {}
        for j = 0, segments do
            pulseQuads[#pulseQuads + 1] = {
                { x = 0, y = 0, u = 0, v = 0 },
                { x = 0, y = 0, u = 0, v = 0 },
                { x = 0, y = 0, u = 0, v = 0 },
                { x = 0, y = 0, u = 0, v = 0 }
            }
        end

        bombSiteCache[i] = {
            groundPos = groundPos,
            cosT = cosT,
            sinT = sinT,
            circleVerts = circleVerts,
            outlineQuads = outlineQuads,
            pulseQuads = pulseQuads,
            segments = segments
        }
    end
    bombSiteCacheRef = sites
end

local function PostDraw_BombSites3D()
    if not MutinyComp.State.roundActive then return end
    if not MutinyComp.IsInTeam() then return end

    if bombSiteCacheRef ~= MutinyComp.BombSites then
        BuildBombSiteCache()
    end

    local lp = LocalPlayer()
    local team = MutinyComp.GetLocalTeam()
    local hasBomb = team == "attackers" and lp:HasWeapon("weapon_csgo_c4")
    local lpPos = EntGetPos(lp)

    for i, site in ipairs(MutinyComp.BombSites) do
        local dist = lpPos:Distance(site.pos)
        if dist > 2000 then continue end

        local cache = bombSiteCache[i]
        local groundPos = cache.groundPos
        local siteColor = team == "attackers" and MutinyComp.Colors.attackers or MutinyComp.Colors.defenders
        local siteName = site.name or ("Site " .. string.char(64 + i))

        local alphaFade = math.Clamp(1 - (dist / 2000), 0.2, 1)
        local pulseTime = CurTime() * 2
        local pulseAlpha = 0.5 + math.sin(pulseTime) * 0.3

        render.SetMaterial(beamMat)
        render.DrawBeam(
            groundPos,
            groundPos + Vector(0, 0, 400),
            30,
            0,
            1,
            ColorAlpha(siteColor, 100 * alphaFade)
        )

        render.SetMaterial(glowMat)
        render.DrawSprite(groundPos + Vector(0, 0, 400), 150 * alphaFade, 150 * alphaFade, ColorAlpha(siteColor, 150 * alphaFade))

        local ang = Angle(0, 0, 0)
        cam.Start3D2D(groundPos + Vector(0, 0, 1), ang, 1)
            surface.SetDrawColor(siteColor.r, siteColor.g, siteColor.b, 80 * alphaFade)
            draw.NoTexture()

            surface.DrawPoly(cache.circleVerts)

            surface.SetDrawColor(siteColor.r, siteColor.g, siteColor.b, 200 * alphaFade)
            local outlineQuads = cache.outlineQuads
            for j = 1, #outlineQuads do
                surface.DrawPoly(outlineQuads[j])
            end

            local segments = cache.segments
            local cosT = cache.cosT
            local sinT = cache.sinT
            local pulseRadius = site.radius * (1 + math.sin(pulseTime) * 0.1)
            local pulseInner = pulseRadius - 4
            surface.SetDrawColor(siteColor.r, siteColor.g, siteColor.b, 150 * pulseAlpha * alphaFade)

            local pulseQuads = cache.pulseQuads
            for j = 0, segments do
                local quad = pulseQuads[j + 1]
                local v1 = quad[1]
                local v2 = quad[2]
                local v3 = quad[3]
                local v4 = quad[4]
                v1.x = cosT[j] * pulseRadius
                v1.y = sinT[j] * pulseRadius
                v2.x = cosT[j + 1] * pulseRadius
                v2.y = sinT[j + 1] * pulseRadius
                v3.x = cosT[j + 1] * pulseInner
                v3.y = sinT[j + 1] * pulseInner
                v4.x = cosT[j] * pulseInner
                v4.y = sinT[j] * pulseInner
                surface.DrawPoly(quad)
            end
        cam.End3D2D()

        local textPos = groundPos + Vector(0, 0, 250)
        local floatOffset = math.sin(CurTime() * 1.5 + i) * 8

        cam.Start3D2D(textPos + Vector(0, 0, floatOffset), Angle(0, EntEyeAngles(LocalPlayer()).y - 90, 90), 0.4)
            surface.SetDrawColor(0, 0, 0, 180 * alphaFade)
            draw.RoundedBox(8, -150, -25, 300, 50, Color(0, 0, 0, 180 * alphaFade))

            draw.SimpleText(siteName, "MutinyComp.Header", 0, -5, ColorAlpha(siteColor, 255 * alphaFade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if hasBomb and dist <= site.radius then
                draw.SimpleText("Hold E to plant", "MutinyComp.TextSmall", 0, 15, ColorAlpha(MutinyComp.Colors.success, 255 * alphaFade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            elseif hasBomb then
                local distMeters = math.Round(dist / 52.49)
                draw.SimpleText(distMeters .. "m", "MutinyComp.TextSmall", 0, 15, ColorAlpha(MutinyComp.Colors.textMuted, 255 * alphaFade), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        cam.End3D2D()
    end
end

concommand.Add("mutinycomp_togglehud", function()
    hudEnabled = not hudEnabled
    PlyChatPrint(LocalPlayer(), "{red MUTINY Battles |} HUD " .. (hudEnabled and "{green enabled}" or "{orange disabled}"))
end)

local teammateGlowMat = Material("sprites/light_glow02_add")

local function PreDrawHalos_TeammateGlow()
    if not MutinyComp.State.roundActive then return end
    if not MutinyComp.IsInTeam() then return end

    local localTeam = MutinyComp.GetLocalTeam()
    if localTeam == "spectators" then return end

    local teammates = {}
    local teamColor = MutinyComp.GetTeamColor(localTeam)

    local roster = localTeam == "attackers" and rosterCache.attackers or rosterCache.defenders
    for _, ply in ipairs(roster) do
        if ply == LocalPlayer() then continue end
        if not IsValid(ply) then continue end
        if MutinyComp.IsPlayerCompDead(ply) then continue end
        table.insert(teammates, ply)
    end

    if #teammates > 0 then
        halo.Add(teammates, teamColor, 2, 2, 2, true, true)
    end
end

local function PreDrawHalos_DroppedBombGlow()
    if not MutinyComp.State.roundActive then return end
    if not MutinyComp.IsInTeam() then return end
    if MutinyComp.State.bombPlanted then return end

    local localTeam = MutinyComp.GetLocalTeam()
    if localTeam ~= "attackers" then return end

    local validBombs = {}
    for _, ent in ipairs(cachedDroppedBombs) do
        if IsValid(ent) then
            table.insert(validBombs, ent)
        end
    end

    if #validBombs > 0 then
        local pulse = math.sin(CurTime() * 4) * 0.3 + 0.7
        halo.Add(validBombs, ColorAlpha(MutinyComp.Colors.warning, 255 * pulse), 3, 3, 2, true, true)
    end
end

local function DrawBombCarrierOverhead()
    if not MutinyComp.State.roundActive then return end
    if not MutinyComp.IsInTeam() then return end
    if MutinyComp.State.bombPlanted then return end

    local localTeam = MutinyComp.GetLocalTeam()
    if localTeam ~= "attackers" and localTeam ~= "spectators" then return end

    local ss = ScrH() / 1080

    for _, ply in ipairs(rosterCache.attackers) do
        if not IsValid(ply) then continue end
        if ply == LocalPlayer() then continue end
        if MutinyComp.IsPlayerCompDead(ply) then continue end
        if not ply:HasWeapon("weapon_csgo_c4") then continue end

        local headPos = EntGetPos(ply) + Vector(0, 0, ply:OBBMaxs().z + 20)
        local screenPos = headPos:ToScreen()

        if screenPos.visible then
            local pulse = math.sin(CurTime() * 3) * 0.2 + 0.8
            local boxW, boxH = 50 * ss, 22 * ss

            draw.RoundedBox(6 * ss, screenPos.x - boxW/2, screenPos.y - boxH/2, boxW, boxH, ColorAlpha(MutinyComp.Colors.background, 220))
            draw.RoundedBox(0, screenPos.x - boxW/2, screenPos.y - boxH/2, boxW, 2 * ss, ColorAlpha(MutinyComp.Colors.warning, 255 * pulse))
            MutinyComp.ShadowText("BOMB", "MutinyComp.TextSmall", screenPos.x, screenPos.y, ColorAlpha(MutinyComp.Colors.warning, 255 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end

local specAvatars = {}

local function GetSpecAvatar(ply, x, y, size)
    if not IsValid(ply) then return nil end
    local steamid = ply:SteamID64()

    if not specAvatars[steamid] or not IsValid(specAvatars[steamid]) then
        local avatar = vgui.Create("AvatarImage")
        avatar:SetSize(math.Round(size), math.Round(size))
        avatar:SetPlayer(ply, 64)
        avatar:SetPaintedManually(true)
        avatar:SetMouseInputEnabled(false)
        specAvatars[steamid] = avatar
    end

    return specAvatars[steamid]
end

local function DrawSpectatorHUD()
    if not MutinyComp.State.roundActive then return end

    local ply = LocalPlayer()
    local localTeam = MutinyComp.GetLocalTeam()
    local isAdminSpectator = (localTeam == "spectators")
    local isDeadPlayer = MutinyComp.IsPlayerCompDead(ply)
    if not isAdminSpectator and not isDeadPlayer then return end

    local ss = ScrH() / 1080
    local scrW, scrH = ScrW(), ScrH()

    local attackers = rosterCache.attackers
    local defenders = rosterCache.defenders

    local panelW = 320 * ss
    local panelY = 100 * ss
    local panelX = 15 * ss
    local rowH = 44 * ss
    local headerH = 45 * ss

    local showAttackers = isAdminSpectator or localTeam == "attackers"
    local showDefenders = isAdminSpectator or localTeam == "defenders"

    if not showAttackers and not showDefenders then return end

    if showAttackers and MutinyHUD.Begin("comp.spectatorleft") then
    local panelH = headerH + (#attackers * rowH) + 10 * ss

    draw.RoundedBoxEx(12 * ss, panelX, panelY, panelW, panelH, ColorAlpha(MutinyComp.Colors.background, 245), true, true, true, true)

    surface.SetMaterial(gradientDownMat)
    surface.SetDrawColor(MutinyComp.Colors.attackers.r, MutinyComp.Colors.attackers.g, MutinyComp.Colors.attackers.b, 5)
    surface.DrawTexturedRect(panelX, panelY, panelW, panelH)

    draw.RoundedBoxEx(12 * ss, panelX, panelY, panelW, headerH, ColorAlpha(MutinyComp.Colors.attackers, 30), true, true, false, false)
    draw.RoundedBox(0, panelX, panelY + headerH - 2 * ss, panelW, 2 * ss, ColorAlpha(MutinyComp.Colors.attackers, 100))

    local aliveAtt = 0
    for _, ply in ipairs(attackers) do if IsValid(ply) and not MutinyComp.IsPlayerCompDead(ply) then aliveAtt = aliveAtt + 1 end end

    MutinyComp.ShadowText(string.upper(MutinyComp.GetTeamDisplayName("attackers")), "MutinyComp.Text", panelX + 15 * ss, panelY + headerH/2 - 4 * ss, MutinyComp.Colors.attackers, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(aliveAtt .. "/" .. #attackers .. " alive", "MutinyComp.TextSmall", panelX + panelW - 15 * ss, panelY + headerH/2 - 4 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    local rowY = panelY + headerH + 5 * ss
    for _, ply in ipairs(attackers) do
        if not IsValid(ply) then continue end

        local isAlive = not MutinyComp.IsPlayerCompDead(ply)
        local bgColor = isAlive and ColorAlpha(MutinyComp.Colors.attackers, 25) or ColorAlpha(Color(40, 40, 40), 150)
        local cardX = panelX + 8 * ss
        local cardW = panelW - 16 * ss

        draw.RoundedBox(8 * ss, cardX, rowY, cardW, rowH - 4 * ss, bgColor)

        local avatarSize = rowH - 12 * ss
        local avatar = GetSpecAvatar(ply, cardX + 6 * ss, rowY + 4 * ss, avatarSize)
        if avatar then
            avatar:SetPos(math.Round(cardX + 6 * ss), math.Round(rowY + 4 * ss))
            avatar:SetSize(math.Round(avatarSize), math.Round(avatarSize))
            avatar:PaintManual()
        end

        if not isAlive then
            surface.SetMaterial(skullMat)
            surface.SetDrawColor(255, 255, 255, 200)
            surface.DrawTexturedRect(cardX + 6 * ss, rowY + 4 * ss, avatarSize, avatarSize)
        end

        local nameColor = isAlive and MutinyComp.Colors.text or MutinyComp.Colors.textMuted
        local nickX = cardX + avatarSize + 14 * ss
        draw.SimpleText(string.sub(ply:Nick(), 1, 16), "MutinyComp.TextSmall", nickX, rowY + rowH/2 - 8 * ss, nameColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if isAlive then
            local hp = EntHealth(ply)
            local barW = 60 * ss
            local barH = 6 * ss
            local barX = nickX
            local barY = rowY + rowH/2 + 4 * ss

            draw.RoundedBox(3 * ss, barX, barY, barW, barH, Color(30, 30, 30))
            local hpWidth = math.Clamp(hp / 100, 0, 1) * barW
            local hpColor = hp > 66 and MutinyComp.Colors.success or (hp > 33 and MutinyComp.Colors.warning or MutinyComp.Colors.error)
            draw.RoundedBox(3 * ss, barX, barY, hpWidth, barH, hpColor)

            draw.SimpleText(hp, "MutinyComp.TextSmall", barX + barW + 6 * ss, barY + barH/2, hpColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            local rightX = cardX + cardW - 8 * ss
            local topRowY = rowY + 8 * ss
            local bottomRowY = rowY + 24 * ss

            local money = GetPlayerMoney(ply)
            draw.SimpleText("$" .. money, "MutinyComp.TextSmall", rightX, topRowY, MutinyComp.Colors.money, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

            local indicatorX = rightX
            if ply:HasWeapon("weapon_csgo_c4") then
                local pulse = math.sin(CurTime() * 4) * 0.3 + 0.7
                draw.RoundedBox(4 * ss, indicatorX - 24 * ss, bottomRowY - 6 * ss, 24 * ss, 14 * ss, ColorAlpha(MutinyComp.Colors.warning, 200 * pulse))
                draw.SimpleText("C4", "MutinyComp.TextSmall", indicatorX - 12 * ss, bottomRowY, Color(0, 0, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                indicatorX = indicatorX - 28 * ss
            end

            if ply:Armor() > 0 then
                draw.RoundedBox(4 * ss, indicatorX - 24 * ss, bottomRowY - 6 * ss, 24 * ss, 14 * ss, ColorAlpha(MutinyComp.Colors.primary, 80))
                draw.SimpleText(ply:Armor(), "MutinyComp.TextSmall", indicatorX - 12 * ss, bottomRowY, MutinyComp.Colors.primary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        else
            draw.RoundedBox(4 * ss, cardX + cardW - 50 * ss, rowY + rowH/2 - 8 * ss, 42 * ss, 16 * ss, ColorAlpha(MutinyComp.Colors.error, 60))
            draw.SimpleText("DEAD", "MutinyComp.TextSmall", cardX + cardW - 29 * ss, rowY + rowH/2, MutinyComp.Colors.error, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        rowY = rowY + rowH
    end

    MutinyHUD.End()
    end

    if showDefenders and MutinyHUD.Begin("comp.spectatorright") then
    local panelX = scrW - panelW - 15 * ss
    local panelH = headerH + (#defenders * rowH) + 10 * ss

    draw.RoundedBoxEx(12 * ss, panelX, panelY, panelW, panelH, ColorAlpha(MutinyComp.Colors.background, 245), true, true, true, true)

    surface.SetMaterial(gradientDownMat)
    surface.SetDrawColor(MutinyComp.Colors.defenders.r, MutinyComp.Colors.defenders.g, MutinyComp.Colors.defenders.b, 5)
    surface.DrawTexturedRect(panelX, panelY, panelW, panelH)

    draw.RoundedBoxEx(12 * ss, panelX, panelY, panelW, headerH, ColorAlpha(MutinyComp.Colors.defenders, 30), true, true, false, false)
    draw.RoundedBox(0, panelX, panelY + headerH - 2 * ss, panelW, 2 * ss, ColorAlpha(MutinyComp.Colors.defenders, 100))

    local aliveDef = 0
    for _, ply in ipairs(defenders) do if IsValid(ply) and not MutinyComp.IsPlayerCompDead(ply) then aliveDef = aliveDef + 1 end end

    MutinyComp.ShadowText(string.upper(MutinyComp.GetTeamDisplayName("defenders")), "MutinyComp.Text", panelX + 15 * ss, panelY + headerH/2 - 4 * ss, MutinyComp.Colors.defenders, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(aliveDef .. "/" .. #defenders .. " alive", "MutinyComp.TextSmall", panelX + panelW - 15 * ss, panelY + headerH/2 - 4 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    local rowY = panelY + headerH + 5 * ss
    for _, ply in ipairs(defenders) do
        if not IsValid(ply) then continue end

        local isAlive = not MutinyComp.IsPlayerCompDead(ply)
        local bgColor = isAlive and ColorAlpha(MutinyComp.Colors.defenders, 25) or ColorAlpha(Color(40, 40, 40), 150)
        local cardX = panelX + 8 * ss
        local cardW = panelW - 16 * ss

        draw.RoundedBox(8 * ss, cardX, rowY, cardW, rowH - 4 * ss, bgColor)

        local avatarSize = rowH - 12 * ss
        local avatar = GetSpecAvatar(ply, cardX + 6 * ss, rowY + 4 * ss, avatarSize)
        if avatar then
            avatar:SetPos(math.Round(cardX + 6 * ss), math.Round(rowY + 4 * ss))
            avatar:SetSize(math.Round(avatarSize), math.Round(avatarSize))
            avatar:PaintManual()
        end

        if not isAlive then
            surface.SetMaterial(skullMat)
            surface.SetDrawColor(255, 255, 255, 200)
            surface.DrawTexturedRect(cardX + 6 * ss, rowY + 4 * ss, avatarSize, avatarSize)
        end

        local nameColor = isAlive and MutinyComp.Colors.text or MutinyComp.Colors.textMuted
        local nickX = cardX + avatarSize + 14 * ss
        draw.SimpleText(string.sub(ply:Nick(), 1, 16), "MutinyComp.TextSmall", nickX, rowY + rowH/2 - 8 * ss, nameColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if isAlive then
            local hp = EntHealth(ply)
            local barW = 80 * ss
            local barH = 6 * ss
            local barX = nickX
            local barY = rowY + rowH/2 + 4 * ss

            draw.RoundedBox(3 * ss, barX, barY, barW, barH, Color(30, 30, 30))
            local hpWidth = math.Clamp(hp / 100, 0, 1) * barW
            local hpColor = hp > 66 and MutinyComp.Colors.success or (hp > 33 and MutinyComp.Colors.warning or MutinyComp.Colors.error)
            draw.RoundedBox(3 * ss, barX, barY, hpWidth, barH, hpColor)

            draw.SimpleText(hp, "MutinyComp.TextSmall", barX + barW + 8 * ss, barY + barH/2, hpColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            if ply:Armor() > 0 then
                draw.RoundedBox(4 * ss, cardX + cardW - 55 * ss, rowY + 6 * ss, 22 * ss, 18 * ss, ColorAlpha(MutinyComp.Colors.primary, 80))
                draw.SimpleText(ply:Armor(), "MutinyComp.TextSmall", cardX + cardW - 44 * ss, rowY + 14 * ss, MutinyComp.Colors.primary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            local money = GetPlayerMoney(ply)
            draw.SimpleText("$" .. money, "MutinyComp.TextSmall", cardX + cardW - 10 * ss, rowY + rowH/2 + 6 * ss, MutinyComp.Colors.money, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        else
            draw.RoundedBox(4 * ss, cardX + cardW - 50 * ss, rowY + rowH/2 - 8 * ss, 42 * ss, 16 * ss, ColorAlpha(MutinyComp.Colors.error, 60))
            draw.SimpleText("DEAD", "MutinyComp.TextSmall", cardX + cardW - 29 * ss, rowY + rowH/2, MutinyComp.Colors.error, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        rowY = rowY + rowH
    end

    MutinyHUD.End()
    end

    if not MutinyHUD.Begin("comp.spectatorinfo") then return end

    local specPanelW = 380 * ss
    local specPanelH = 70 * ss
    local specPanelX = scrW/2 - specPanelW/2
    local specPanelY = scrH - specPanelH - 100 * ss

    draw.RoundedBox(12 * ss, specPanelX, specPanelY, specPanelW, specPanelH, ColorAlpha(MutinyComp.Colors.background, 240))

    local spectatorColor = MutinyComp.Colors.spectators or Color(255, 200, 100)
    draw.RoundedBoxEx(12 * ss, specPanelX, specPanelY, specPanelW, 3 * ss, spectatorColor, true, true, false, false)

    local ply = LocalPlayer()
    local target = ply:GetObserverTarget()
    local obsMode = ply:GetObserverMode()

    local modeText = "Free"
    if obsMode == OBS_MODE_IN_EYE then modeText = "1st Person"
    elseif obsMode == OBS_MODE_CHASE then modeText = "3rd Person"
    elseif obsMode == OBS_MODE_ROAMING then modeText = "Free"
    end

    if IsValid(target) and target:IsPlayer() then
        local targetTeam = MutinyComp.GetPlayerCompTeam(target)
        local targetColor = MutinyComp.GetTeamColor(targetTeam)

        local avatarSize = 44 * ss
        local avatarX = specPanelX + 12 * ss
        local avatarY = specPanelY + 13 * ss
        local avatar = GetSpecAvatar(target, avatarX, avatarY, avatarSize)
        if avatar then
            draw.RoundedBox(4 * ss, avatarX - 2 * ss, avatarY - 2 * ss, avatarSize + 4 * ss, avatarSize + 4 * ss, targetColor)
            avatar:SetPos(math.Round(avatarX), math.Round(avatarY))
            avatar:SetSize(math.Round(avatarSize), math.Round(avatarSize))
            avatar:SetVisible(true)
            avatar:PaintManual()
        end

        local infoX = avatarX + avatarSize + 12 * ss

        MutinyComp.ShadowText(target:Nick(), "MutinyComp.Text", infoX, specPanelY + 22 * ss, MutinyComp.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        draw.RoundedBox(4 * ss, infoX, specPanelY + 33 * ss, 95 * ss, 18 * ss, ColorAlpha(targetColor, 60))
        draw.SimpleText(string.upper(targetTeam), "MutinyComp.TextSmall", infoX + 47 * ss, specPanelY + 42 * ss, targetColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if not MutinyComp.IsPlayerCompDead(target) then
            local hp = EntHealth(target)
            local barX = infoX
            local barY = specPanelY + 52 * ss
            local barW = 90 * ss
            local barH = 8 * ss

            draw.RoundedBox(4 * ss, barX, barY, barW, barH, Color(30, 30, 30))
            local hpWidth = math.Clamp(hp / 100, 0, 1) * barW
            local hpColor = hp > 66 and MutinyComp.Colors.success or (hp > 33 and MutinyComp.Colors.warning or MutinyComp.Colors.error)
            draw.RoundedBox(4 * ss, barX, barY, hpWidth, barH, hpColor)

            draw.SimpleText(hp, "MutinyComp.TextSmall", barX + barW + 6 * ss, barY + barH/2, hpColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            if target:Armor() > 0 then
                draw.SimpleText(target:Armor(), "MutinyComp.TextSmall", barX + barW + 30 * ss, barY + barH/2, MutinyComp.Colors.primary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end

        local rightX = specPanelX + specPanelW - 12 * ss

        draw.RoundedBox(4 * ss, rightX - 70 * ss, specPanelY + 12 * ss, 70 * ss, 18 * ss, ColorAlpha(MutinyComp.Colors.backgroundLight, 150))
        draw.SimpleText(modeText, "MutinyComp.TextSmall", rightX - 35 * ss, specPanelY + 21 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        draw.SimpleText("M1/M2", "MutinyComp.TextSmall", rightX - 95 * ss, specPanelY + 40 * ss, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("Switch", "MutinyComp.TextSmall", rightX - 95 * ss, specPanelY + 52 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        draw.SimpleText("SPACE", "MutinyComp.TextSmall", rightX - 35 * ss, specPanelY + 40 * ss, Color(150, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("View", "MutinyComp.TextSmall", rightX - 35 * ss, specPanelY + 52 * ss, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        MutinyComp.ShadowText("SPECTATING", "MutinyComp.Text", specPanelX + 20 * ss, specPanelY + specPanelH/2, spectatorColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText("Free roaming", "MutinyComp.Text", scrW/2, specPanelY + specPanelH/2, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        draw.RoundedBox(4 * ss, specPanelX + specPanelW - 82 * ss, specPanelY + specPanelH/2 - 9 * ss, 70 * ss, 18 * ss, ColorAlpha(MutinyComp.Colors.backgroundLight, 150))
        draw.SimpleText(modeText, "MutinyComp.TextSmall", specPanelX + specPanelW - 47 * ss, specPanelY + specPanelH/2, MutinyComp.Colors.textMuted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    MutinyHUD.End()
end

local lastSpecSwitch = 0

local function GetSpectatablePlayers()
    local players = {}
    local localPly = LocalPlayer()
    local localTeam = MutinyComp.GetLocalTeam()
    local isAdminSpectator = (localTeam == "spectators")
    local isDeadPlayer = MutinyComp.IsPlayerCompDead(localPly)

    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and not MutinyComp.IsPlayerCompDead(ply) and ply ~= localPly then
            local team = MutinyComp.GetPlayerCompTeam(ply)
            if team == "attackers" or team == "defenders" then
                if isAdminSpectator then
                    table.insert(players, ply)
                elseif isDeadPlayer and team == localTeam then
                    table.insert(players, ply)
                end
            end
        end
    end
    return players
end

local function SwitchSpectateTarget(direction)
    if CurTime() - lastSpecSwitch < 0.2 then return end
    lastSpecSwitch = CurTime()

    local ply = LocalPlayer()
    local currentTarget = ply:GetObserverTarget()
    local players = GetSpectatablePlayers()

    if #players == 0 then return end

    local currentIndex = 1
    for i, p in ipairs(players) do
        if p == currentTarget then
            currentIndex = i
            break
        end
    end

    local newIndex = currentIndex + direction
    if newIndex < 1 then newIndex = #players end
    if newIndex > #players then newIndex = 1 end

    local newTarget = players[newIndex]
    if IsValid(newTarget) then
        net.Start("MutinyComp.SpectatePlayer")
        net.WriteInt(newTarget:UserID(), 16)
        net.SendToServer()
    end
end

local function CycleSpectateMode()
    if CurTime() - lastSpecSwitch < 0.2 then return end
    lastSpecSwitch = CurTime()

    local ply = LocalPlayer()
    local mode = ply:GetObserverMode()
    local localTeam = MutinyComp.GetLocalTeam()
    local isAdminSpectator = (localTeam == "spectators")

    if not isAdminSpectator then
        local players = GetSpectatablePlayers()
        if #players == 0 then
            return
        end
    end

    local newMode
    if mode == OBS_MODE_IN_EYE then
        newMode = OBS_MODE_CHASE
    elseif mode == OBS_MODE_CHASE then
        if isAdminSpectator then
            newMode = OBS_MODE_ROAMING
        else
            newMode = OBS_MODE_IN_EYE
        end
    else
        newMode = OBS_MODE_IN_EYE
    end

    net.Start("MutinyComp.SpectateMode")
    net.WriteInt(newMode, 8)
    net.SendToServer()
end

local function PlayerBindPress_SpectatorControls(ply, bind, pressed)
    if not pressed then return end
    if not MutinyComp.State.roundActive then return end

    local isSpectateBind = bind == "+attack" or bind == "+attack2" or bind == "+jump"
    if not isSpectateBind then return end

    local localTeam = MutinyComp.GetLocalTeam()
    local isAdminSpectator = (localTeam == "spectators")
    local isDeadPlayer = MutinyComp.IsPlayerCompDead(ply)

    if not isAdminSpectator and not isDeadPlayer then return end

    if isDeadPlayer and not isAdminSpectator then
        local players = GetSpectatablePlayers()
        if #players == 0 then
            return true
        end
    end

    if bind == "+attack" then
        SwitchSpectateTarget(1)
        return true
    elseif bind == "+attack2" then
        SwitchSpectateTarget(-1)
        return true
    elseif bind == "+jump" then
        CycleSpectateMode()
        return true
    end
end

local espBg = Color(0, 0, 0)
local espTeam = Color(0, 0, 0)
local espBlack = Color(0, 0, 0)
local espHp = Color(0, 0, 0)
local espArmor = Color(0, 0, 0)
local espWep = Color(0, 0, 0)

local function SetScratch(c, base, a)
    c.r = base.r
    c.g = base.g
    c.b = base.b
    c.a = a
    return c
end

local function DrawESPTarget(target, targetTeam, ply, localPos, ss)
    if not IsValid(target) then return end
    if target == ply then return end
    if MutinyComp.IsPlayerCompDead(target) then return end

    local headPos = EntGetPos(target) + Vector(0, 0, 80)
    local screenPos = headPos:ToScreen()
    local dist = localPos:Distance(EntGetPos(target))

    if dist > 5000 then return end

    local alpha = math.Clamp(255 - (dist / 25), 80, 255)
    local teamColor = MutinyComp.GetTeamColor(targetTeam)

    local name = target:Nick()
    surface.SetFont("MutinyComp.TextSmall")
    local textW, textH = surface.GetTextSize(name)

    local tagW = textW + 24 * ss
    local tagH = textH + 10 * ss

    local tagX = screenPos.x - tagW / 2
    local tagY = screenPos.y - tagH / 2

    draw.RoundedBox(6 * ss, tagX, tagY, tagW, tagH, SetScratch(espBg, MutinyComp.Colors.background, alpha * 0.9))
    SetScratch(espTeam, teamColor, alpha)
    draw.RoundedBox(0, tagX, tagY, tagW, 2 * ss, espTeam)

    MutinyComp.ShadowText(name, "MutinyComp.TextSmall", screenPos.x, screenPos.y, espTeam, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local barW = 70 * ss
    local barH = 5 * ss
    local barX = screenPos.x - barW / 2
    local barY = tagY + tagH + 6 * ss

    local hp = EntHealth(target)
    local hpPercent = math.Clamp(hp / 100, 0, 1)
    local hpColor = hp > 66 and MutinyComp.Colors.success or (hp > 33 and MutinyComp.Colors.warning or MutinyComp.Colors.error)

    espBlack.a = alpha * 0.8
    draw.RoundedBox(2 * ss, barX, barY, barW, barH, espBlack)
    draw.RoundedBox(2 * ss, barX, barY, barW * hpPercent, barH, SetScratch(espHp, hpColor, alpha))

    local armor = target:Armor()
    if armor > 0 then
        local armorY = barY + barH + 3 * ss
        local armorPercent = math.Clamp(armor / 100, 0, 1)

        draw.RoundedBox(2 * ss, barX, armorY, barW, barH, espBlack)
        draw.RoundedBox(2 * ss, barX, armorY, barW * armorPercent, barH, SetScratch(espArmor, MutinyComp.Colors.primary, alpha))
    end

    local wep = target:GetActiveWeapon()
    if IsValid(wep) then
        local wepName = wep:GetPrintName() or wep:GetClass()
        local wepY = armor > 0 and (barY + barH * 2 + 10 * ss) or (barY + barH + 8 * ss)
        draw.SimpleText(wepName, "MutinyComp.TextSmall", screenPos.x, wepY, SetScratch(espWep, MutinyComp.Colors.textMuted, alpha * 0.8), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end
end

local function DrawSpectatorESP()
    if not MutinyComp.State.roundActive then return end

    local ply = LocalPlayer()
    local localTeam = MutinyComp.GetLocalTeam()
    local isAdminSpectator = (localTeam == "spectators")
    local isDeadPlayer = MutinyComp.IsPlayerCompDead(ply)

    if not isAdminSpectator and not isDeadPlayer then return end

    local ss = ScrH() / 1080
    local localPos = EntGetPos(ply)

    if isDeadPlayer and not isAdminSpectator then
        local list = localTeam == "attackers" and rosterCache.attackers or rosterCache.defenders
        for _, target in ipairs(list) do
            DrawESPTarget(target, localTeam, ply, localPos, ss)
        end
        return
    end

    for _, target in ipairs(rosterCache.attackers) do
        DrawESPTarget(target, "attackers", ply, localPos, ss)
    end
    for _, target in ipairs(rosterCache.defenders) do
        DrawESPTarget(target, "defenders", ply, localPos, ss)
    end
end

local function ShouldHideSpectatorViewModel(ply)
    local lp = LocalPlayer()
    if not IsValid(lp) then return false end

    local localTeam = MutinyComp.GetLocalTeam()
    local isSpectating = (localTeam == "spectators") or MutinyComp.IsPlayerCompDead(lp)
    if not isSpectating then return false end

    if lp:GetObserverMode() == OBS_MODE_IN_EYE and IsValid(lp:GetObserverTarget()) then
        return false
    end

    return true
end

local function PreDraw_HideSpectatorHands(hands, vm, ply, wep)
    if not MutinyComp.State.roundActive then return end

    if ShouldHideSpectatorViewModel(ply) then
        return true
    end
end

local function PreDraw_HideSpectatorViewModel(vm, ply, wep)
    if not MutinyComp.State.roundActive then return end

    if ShouldHideSpectatorViewModel(ply) then
        return true
    end
end

local function PrePlayerDraw_CloakSpectator(ply)
    if not MutinyComp.State.roundActive then return end

    if ply == LocalPlayer() then
        local localTeam = MutinyComp.GetLocalTeam()
        local isSpectating = (localTeam == "spectators") or MutinyComp.IsPlayerCompDead(ply)

        if isSpectating then
            return true
        end
    end
end

local hideElements = {
    ["CHudHealth"] = true,
    ["CHudBattery"] = true,
    ["CHudAmmo"] = true,
    ["CHudSecondaryAmmo"] = true,
    ["CHudWeaponSelection"] = true,
    ["CHudDamageIndicator"] = true,
    ["CHudCrosshair"] = true,
    ["CHudHistoryResource"] = true,
    ["CHudZoom"] = true,
    ["CHudSquadStatus"] = true,
    ["CHudPoisonDamageIndicator"] = true,
    ["CHudSuitPower"] = true,
}

local function HUDShouldDraw_HideForSpectators(name)
    if not MutinyComp.State.roundActive then return end

    local ply = LocalPlayer()
    local localTeam = MutinyComp.GetLocalTeam()
    local isSpectating = (localTeam == "spectators") or MutinyComp.IsPlayerCompDead(ply)

    if isSpectating and hideElements[name] then
        return false
    end
end

MutinyComp.IsSpectating = function()
    if not MutinyComp.State.enabled then return false end
    if not MutinyComp.State.roundActive then return false end

    local ply = LocalPlayer()
    local localTeam = MutinyComp.GetLocalTeam()
    return (localTeam == "spectators") or MutinyComp.IsPlayerCompDead(ply)
end

local bombShakeIntensity = 0
local bombShakeEndTime = 0
local bombFlashAlpha = 0

net.Receive("MutinyComp.BombExplode", function()
    local pos = net.ReadVector()
    local ply = LocalPlayer()
    local dist = EntGetPos(ply):Distance(pos)

    local maxShakeDist = 3000
    local intensity = math.Clamp(1 - (dist / maxShakeDist), 0, 1)

    if intensity > 0 then
        bombShakeIntensity = intensity * 15
        bombShakeEndTime = CurTime() + 2.5
        bombFlashAlpha = intensity * 200

        if dist < 1500 then
            ply:EmitSound("ambient/explosions/explode_9.wav", 100, 100, intensity)
        end
    end
end)

local function CalcView_BombShake(ply, origin, angles, fov)
    if CurTime() > bombShakeEndTime then return end

    local timeLeft = bombShakeEndTime - CurTime()
    local fadeIntensity = bombShakeIntensity * (timeLeft / 2.5)

    local shakeX = math.sin(CurTime() * 35) * fadeIntensity
    local shakeY = math.cos(CurTime() * 28) * fadeIntensity * 0.7
    local shakeZ = math.sin(CurTime() * 42) * fadeIntensity * 0.5

    return {
        origin = origin,
        angles = Angle(angles.p + shakeX, angles.y + shakeY, angles.r + shakeZ),
        fov = fov
    }
end

local function HUDPaint_BombFlash()
    if bombFlashAlpha <= 0 then return end

    bombFlashAlpha = math.Approach(bombFlashAlpha, 0, FrameTime() * 150)

    surface.SetDrawColor(255, 200, 100, bombFlashAlpha)
    surface.DrawRect(0, 0, ScrW(), ScrH())
end

local function HUDPaint_BombPlantedNotify()
    if not MutinyComp.State.bombPlantedTime then return end
    if not MutinyComp.IsInTeam() then return end

    local elapsed = CurTime() - MutinyComp.State.bombPlantedTime
    if elapsed > 6 then return end

    local ss = ScrH() / 1080
    local scrW = ScrW()
    local alpha = 255
    if elapsed > 5 then
        alpha = 255 * (1 - (elapsed - 5))
    end

    local panelW, panelH = 200 * ss, 35 * ss
    local panelX = scrW / 2 - panelW / 2
    local panelY = 75 * ss

    draw.RoundedBox(8 * ss, panelX, panelY, panelW, panelH, Color(0, 0, 0, alpha * 0.85))
    draw.RoundedBox(0, panelX, panelY, panelW, 3 * ss, ColorAlpha(MutinyComp.Colors.warning, alpha))

    local pulse = math.sin(CurTime() * 6) * 0.2 + 0.8
    draw.SimpleText("BOMB PLANTED", "MutinyComp.Text", scrW / 2, panelY + panelH / 2 + 2 * ss, ColorAlpha(MutinyComp.Colors.warning, alpha * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function HUDPaint_MatchFound()
    if not MutinyComp.MatchFoundTime then return end

    local elapsed = CurTime() - MutinyComp.MatchFoundTime
    if elapsed > 5 then
        MutinyComp.MatchFoundTime = nil
        MutinyComp.MatchFoundArena = nil
        return
    end

    local ss = ScrH() / 1080
    local scrW, scrH = ScrW(), ScrH()
    local alpha = 255
    if elapsed > 4 then
        alpha = 255 * (1 - (elapsed - 4))
    end

    local panelW, panelH = 320 * ss, 100 * ss
    local panelX = scrW / 2 - panelW / 2
    local panelY = 15 * ss

    draw.RoundedBox(12 * ss, panelX, panelY, panelW, panelH, Color(20, 20, 20, alpha * 0.95))
    draw.RoundedBox(0, panelX, panelY, panelW, 4 * ss, ColorAlpha(MutinyComp.Colors.success, alpha))

    local pulse = math.sin(CurTime() * 6) * 0.2 + 0.8

    draw.SimpleText("MATCH FOUND", "MutinyComp.Header", scrW / 2, panelY + 28 * ss, ColorAlpha(MutinyComp.Colors.success, alpha * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local arenaName = MutinyComp.MatchFoundArena or "Arena"
    draw.SimpleText(arenaName, "MutinyComp.Text", scrW / 2, panelY + 52 * ss, ColorAlpha(MutinyComp.Colors.text, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local countdown = math.ceil(5 - elapsed)
    if countdown > 0 then
        draw.SimpleText("Starting in " .. countdown .. "...", "MutinyComp.TextSmall", scrW / 2, panelY + 78 * ss, ColorAlpha(MutinyComp.Colors.textMuted, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local hudHooksActive = false

local function AddHUDHooks()
    if hudHooksActive then return end
    hudHooksActive = true

    UpdateRosterCache()
    timer.Create("MutinyComp_RosterCacheRefresh", 0.25, 0, UpdateRosterCache)

    hook.Add("HUDPaint", "MutinyComp_HUD", HUDPaint_Main)
    hook.Add("HUDPaint", "MutinyComp_SpectatorHUD", DrawSpectatorHUD)
    hook.Add("HUDPaint", "MutinyComp_SpectatorESP", DrawSpectatorESP)
    hook.Add("HUDPaint", "MutinyComp_BombCarrierOverhead", DrawBombCarrierOverhead)
    hook.Add("HUDPaint", "MutinyComp_BombFlash", HUDPaint_BombFlash)
    hook.Add("HUDPaint", "MutinyComp_BombPlantedNotify", HUDPaint_BombPlantedNotify)
    hook.Add("PostDrawTranslucentRenderables", "MutinyComp_BombSites3D", PostDraw_BombSites3D)
    hook.Add("PreDrawHalos", "MutinyComp_TeammateGlow", PreDrawHalos_TeammateGlow)
    hook.Add("PreDrawHalos", "MutinyComp_DroppedBombGlow", PreDrawHalos_DroppedBombGlow)
    hook.Add("PlayerBindPress", "MutinyComp_SpectatorControls", PlayerBindPress_SpectatorControls)
    hook.Add("PreDrawPlayerHands", "MutinyComp_HideSpectatorHands", PreDraw_HideSpectatorHands)
    hook.Add("PreDrawViewModel", "MutinyComp_HideSpectatorViewModel", PreDraw_HideSpectatorViewModel)
    hook.Add("PrePlayerDraw", "MutinyComp_CloakSpectator", PrePlayerDraw_CloakSpectator)
    hook.Add("HUDShouldDraw", "MutinyComp_HideHUDForSpectators", HUDShouldDraw_HideForSpectators)
    hook.Add("CalcView", "MutinyComp_BombShake", CalcView_BombShake)
end

local function RemoveHUDHooks()
    if not hudHooksActive then return end
    hudHooksActive = false

    timer.Remove("MutinyComp_RosterCacheRefresh")

    hook.Remove("HUDPaint", "MutinyComp_HUD")
    hook.Remove("HUDPaint", "MutinyComp_SpectatorHUD")
    hook.Remove("HUDPaint", "MutinyComp_SpectatorESP")
    hook.Remove("HUDPaint", "MutinyComp_BombCarrierOverhead")
    hook.Remove("HUDPaint", "MutinyComp_BombFlash")
    hook.Remove("HUDPaint", "MutinyComp_BombPlantedNotify")
    hook.Remove("PostDrawTranslucentRenderables", "MutinyComp_BombSites3D")
    hook.Remove("PreDrawHalos", "MutinyComp_TeammateGlow")
    hook.Remove("PreDrawHalos", "MutinyComp_DroppedBombGlow")
    hook.Remove("PlayerBindPress", "MutinyComp_SpectatorControls")
    hook.Remove("PreDrawPlayerHands", "MutinyComp_HideSpectatorHands")
    hook.Remove("PreDrawViewModel", "MutinyComp_HideSpectatorViewModel")
    hook.Remove("PrePlayerDraw", "MutinyComp_CloakSpectator")
    hook.Remove("HUDShouldDraw", "MutinyComp_HideHUDForSpectators")
    hook.Remove("CalcView", "MutinyComp_BombShake")

    HideAllAvatars()
end

hook.Add("MutinyComp.ModeChanged", "MutinyComp_HUDHookManager", function(mode)
    if mode ~= MutinyComp.Modes.DISABLED then
        AddHUDHooks()
    else
        RemoveHUDHooks()
    end
end)

gameevent.Listen("player_disconnect")
hook.Add("player_disconnect", "MutinyComp_CleanupAvatars", function(data)
    local steamid = util.SteamIDTo64(data.networkid or "")
    local avatar = playerAvatarPanels[steamid]
    if avatar then
        if IsValid(avatar) then avatar:Remove() end
        playerAvatarPanels[steamid] = nil
    end
end)

hook.Add("HUDPaint", "MutinyComp_MatchFoundAlways", HUDPaint_MatchFound)

MutinyComp.MatchEndData = nil
MutinyComp.MatchEndShowTime = 0
MutinyComp.MatchEndDuration = 12

local function CreateMatchEndStatsPanel(data)
    if IsValid(MutinyComp.MatchEndPanel) then
        MutinyComp.MatchEndPanel:Remove()
    end

    local ss = ScrH() / 1080
    local scrW, scrH = ScrW(), ScrH()
    local panelW = math.min(math.Round(950 * ss), scrW * 0.85)
    local panelH = math.min(math.Round(600 * ss), scrH * 0.75)

    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(panelW, panelH)
    frame:Center()
    frame:SetTitle("")
    frame:MakePopup()
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.3)

    frame.Paint = function(self, w, h)
        MutinyComp.DrawBlur(0, 0, w, h, 4)
        draw.RoundedBox(12 * ss, 0, 0, w, h, MutinyComp.Colors.background)
    end

    MutinyComp.MatchEndPanel = frame

    local headerSection = vgui.Create("DPanel", frame)
    headerSection:Dock(TOP)
    headerSection:SetTall(math.Round(100 * ss))
    headerSection:DockMargin(0, 0, 0, 0)
    headerSection.Paint = function(self, w, h)
        draw.RoundedBoxEx(12 * ss, 0, 0, w, h, MutinyComp.Colors.navbar, true, true, false, false)

        local winningTeamId = data.winningTeam == 1 and "attackers" or "defenders"
        local titleText = string.upper(MutinyComp.GetTeamDisplayName(winningTeamId)) .. " WIN"
        local titleColor = data.winningTeam == 1 and MutinyComp.Colors.attackers or MutinyComp.Colors.defenders

        draw.RoundedBoxEx(12 * ss, 0, 0, w, 4 * ss, titleColor, true, true, false, false)

        draw.SimpleText(titleText, "MutinyComp.Title", w/2, 35 * ss, titleColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local scoreText = data.team1Score .. " - " .. data.team2Score
        draw.SimpleText(scoreText, "MutinyComp.HUDLarge", w/2, 72 * ss, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local mvpPanel = vgui.Create("DPanel", frame)
    mvpPanel:Dock(TOP)
    mvpPanel:SetTall(math.Round(70 * ss))
    mvpPanel:DockMargin(math.Round(15 * ss), math.Round(15 * ss), math.Round(15 * ss), 0)
    mvpPanel.Paint = function(self, w, h)
        draw.RoundedBox(8 * ss, 0, 0, w, h, ColorAlpha(MutinyComp.Colors.warning, 25))
        draw.RoundedBoxEx(8 * ss, 0, 0, 4 * ss, h, MutinyComp.Colors.warning, true, false, true, false)

        local pulse = math.sin(CurTime() * 3) * 0.2 + 0.8
        draw.SimpleText("MATCH MVP", "MutinyComp.TextSmall", 70 * ss, 18 * ss, ColorAlpha(MutinyComp.Colors.warning, 255 * pulse), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(data.mvpName or "Unknown", "MutinyComp.Header", 70 * ss, 45 * ss, MutinyComp.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Score: " .. (data.mvpScore or 0), "MutinyComp.Text", w - 20 * ss, h/2, MutinyComp.Colors.textMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    if data.mvpSteamID64 and data.mvpSteamID64 ~= "" then
        local avatarContainer = vgui.Create("DPanel", mvpPanel)
        avatarContainer:SetPos(math.Round(12 * ss), math.Round(11 * ss))
        avatarContainer:SetSize(math.Round(48 * ss), math.Round(48 * ss))
        avatarContainer.Paint = function(self, w, h)
            draw.RoundedBox(6 * ss, 0, 0, w, h, MutinyComp.Colors.warning)
        end

        local avatar = vgui.Create("AvatarImage", avatarContainer)
        avatar:SetPos(math.Round(3 * ss), math.Round(3 * ss))
        avatar:SetSize(math.Round(42 * ss), math.Round(42 * ss))
        avatar:SetSteamID(data.mvpSteamID64, 64)
    end

    local headerPanel = vgui.Create("DPanel", frame)
    headerPanel:Dock(TOP)
    headerPanel:SetTall(math.Round(32 * ss))
    headerPanel:DockMargin(math.Round(15 * ss), math.Round(15 * ss), math.Round(15 * ss), 0)
    headerPanel.Paint = function(self, w, h)
        draw.RoundedBox(6 * ss, 0, 0, w, h, MutinyComp.Colors.backgroundLight)

        local cols = {
            {pct = 0.05, text = "", align = TEXT_ALIGN_CENTER},
            {pct = 0.22, text = "PLAYER", align = TEXT_ALIGN_LEFT},
            {pct = 0.38, text = "K", align = TEXT_ALIGN_CENTER},
            {pct = 0.44, text = "D", align = TEXT_ALIGN_CENTER},
            {pct = 0.50, text = "A", align = TEXT_ALIGN_CENTER},
            {pct = 0.57, text = "ADR", align = TEXT_ALIGN_CENTER},
            {pct = 0.65, text = "HS%", align = TEXT_ALIGN_CENTER},
            {pct = 0.73, text = "FK", align = TEXT_ALIGN_CENTER},
            {pct = 0.80, text = "PL", align = TEXT_ALIGN_CENTER},
            {pct = 0.87, text = "DF", align = TEXT_ALIGN_CENTER},
            {pct = 0.95, text = "ELO", align = TEXT_ALIGN_CENTER}
        }

        for _, col in ipairs(cols) do
            draw.SimpleText(col.text, "MutinyComp.TextSmall", w * col.pct, h/2, MutinyComp.Colors.textMuted, col.align, TEXT_ALIGN_CENTER)
        end
    end

    local scroll = vgui.Create("XeninUI.ScrollPanel", frame)
    scroll:Dock(FILL)
    scroll:DockMargin(math.Round(15 * ss), math.Round(8 * ss), math.Round(15 * ss), math.Round(15 * ss))

    local sortedPlayers = {}
    for _, p in ipairs(data.players or {}) do
        table.insert(sortedPlayers, p)
    end
    table.sort(sortedPlayers, function(a, b)
        if a.team ~= b.team then
            return a.team == "attackers"
        end
        return (a.kills or 0) > (b.kills or 0)
    end)

    local rowH = math.Round(48 * ss)
    local lastTeam = nil
    for i, playerData in ipairs(sortedPlayers) do
        if lastTeam ~= nil and lastTeam ~= playerData.team then
            local separator = vgui.Create("DPanel", scroll)
            separator:Dock(TOP)
            separator:SetTall(math.Round(12 * ss))
            separator:DockMargin(0, math.Round(4 * ss), 0, math.Round(4 * ss))
            separator.Paint = function(self, w, h)
                surface.SetDrawColor(MutinyComp.Colors.border)
                surface.DrawRect(w * 0.1, h/2, w * 0.8, 1)
            end
        end
        lastTeam = playerData.team

        local row = vgui.Create("DPanel", scroll)
        row:Dock(TOP)
        row:SetTall(rowH)
        row:DockMargin(0, math.Round(2 * ss), 0, 0)

        local isMVP = playerData.steamid64 == data.mvpSteamID64
        local teamColor = playerData.team == "attackers" and MutinyComp.Colors.attackers or MutinyComp.Colors.defenders
        local ratingChange = data.ratingChanges and data.ratingChanges[playerData.steamid64] or 0

        row.Paint = function(self, w, h)
            local bgColor = MutinyComp.Colors.backgroundLight
            if isMVP then
                bgColor = ColorAlpha(MutinyComp.Colors.warning, 35)
            end
            draw.RoundedBox(6 * ss, 0, 0, w, h, bgColor)
            draw.RoundedBoxEx(6 * ss, 0, 0, 4 * ss, h, teamColor, true, false, true, false)

            if isMVP then
                draw.SimpleText("★", "MutinyComp.Text", w * 0.05, h/2, MutinyComp.Colors.warning, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            local nameX = w * 0.12
            draw.SimpleText(playerData.name or "Unknown", "MutinyComp.Text", nameX, h/2, MutinyComp.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            draw.SimpleText(playerData.kills or 0, "MutinyComp.Text", w * 0.38, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(playerData.deaths or 0, "MutinyComp.Text", w * 0.44, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(playerData.assists or 0, "MutinyComp.Text", w * 0.50, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(playerData.adr or 0, "MutinyComp.Text", w * 0.57, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText((playerData.hsPercent or 0) .. "%", "MutinyComp.Text", w * 0.65, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(playerData.firstKills or 0, "MutinyComp.Text", w * 0.73, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(playerData.bombPlants or 0, "MutinyComp.Text", w * 0.80, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(playerData.bombDefuses or 0, "MutinyComp.Text", w * 0.87, h/2, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            local ratingColor = ratingChange >= 0 and MutinyComp.Colors.success or MutinyComp.Colors.error
            local ratingText = (ratingChange >= 0 and "+" or "") .. ratingChange
            draw.SimpleText(ratingText, "MutinyComp.Text", w * 0.95, h/2, ratingColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        if playerData.steamid64 and playerData.steamid64 ~= "" then
            local avatarBg = vgui.Create("DPanel", row)
            avatarBg:SetPos(math.Round(12 * ss), math.Round(6 * ss))
            avatarBg:SetSize(math.Round(36 * ss), math.Round(36 * ss))
            avatarBg.Paint = function(self, w, h)
                draw.RoundedBox(4 * ss, 0, 0, w, h, teamColor)
            end

            local avatar = vgui.Create("AvatarImage", avatarBg)
            avatar:SetPos(math.Round(2 * ss), math.Round(2 * ss))
            avatar:SetSize(math.Round(32 * ss), math.Round(32 * ss))
            avatar:SetSteamID(playerData.steamid64, 64)
        end
    end

    timer.Simple(MutinyComp.MatchEndDuration, function()
        if IsValid(MutinyComp.MatchEndPanel) then
            MutinyComp.MatchEndPanel:AlphaTo(0, 0.5, 0, function()
                if IsValid(MutinyComp.MatchEndPanel) then
                    MutinyComp.MatchEndPanel:Remove()
                end
            end)
        end
    end)
end

net.Receive("MutinyComp.MatchEndStats", function()
    local data = net.ReadTable()
    if data and data.mvpName then
        timer.Simple(2, function()
            CreateMatchEndStatsPanel(data)
        end)
    end
end)

