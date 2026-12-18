-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/comp/cl_core.lua
local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntAlive = EntMeta.Alive
local EntGetNWString = EntMeta.GetNWString
local EntGetNWVector = EntMeta.GetNWVector
local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local PlyChatPrint = PlyMeta.ChatPrint
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local pairs = pairs
local ipairs = ipairs
local CurTime = CurTime

MutinyComp = MutinyComp or {}
MutinyComp.UI = MutinyComp.UI or {}

function MutinyComp.LerpColor(t, a, b)
    return Color(
        Lerp(t, a.r, b.r),
        Lerp(t, a.g, b.g),
        Lerp(t, a.b, b.b),
        Lerp(t, a.a or 255, b.a or 255)
    )
end

MutinyComp.BombSites = {}
MutinyComp.PlayerMoney = {}
MutinyComp.LocalTeam = "none"
MutinyComp.InQueue = false
MutinyComp.Party = nil
MutinyComp.Stats = {}
MutinyComp.Leaderboard = {}
MutinyComp.QueueInfo = {}
MutinyComp.MatchHistory = {}

MutinyComp.State = {
    enabled = false,
    mode = 0,
    roundActive = false,
    bombPlanted = false,
    bombPos = nil,
    bombSiteName = nil,
    score = {attackers = 0, defenders = 0},
    roundEndTime = 0,
    bombPlantTime = 0,
    frozenUntil = 0,
    buyTimeEnd = 0,
    currentRound = 0,
    maxRounds = 12,
    isCompetitive = false,
    gameFrozen = false,
    customTeamNames = {attackers = "", defenders = ""}
}

MutinyComp.Actions = {
    isPlanting = false,
    plantProgress = 0,
    isDefusing = false,
    defuseProgress = 0
}

local function InitFonts()
    if not XeninUI then return false end

    local ss = ScrH() / 1080
    XeninUI:CreateFont("MutinyComp.Title", math.Round(28 * ss))
    XeninUI:CreateFont("MutinyComp.Header", math.Round(22 * ss))
    XeninUI:CreateFont("MutinyComp.Text", math.Round(16 * ss))
    XeninUI:CreateFont("MutinyComp.TextSmall", math.Round(14 * ss))
    XeninUI:CreateFont("MutinyComp.TextTiny", math.Round(12 * ss))
    XeninUI:CreateFont("MutinyComp.HUD", math.Round(20 * ss))
    XeninUI:CreateFont("MutinyComp.HUDLarge", math.Round(32 * ss))
    XeninUI:CreateFont("MutinyComp.Tab", math.Round(18 * ss))
    return true
end

if not InitFonts() then
    hook.Add("InitPostEntity", "MutinyComp_InitFonts", function()
        timer.Simple(0, function()
            if not InitFonts() then
                timer.Create("MutinyComp_WaitForXeninUI", 0.5, 20, function()
                    if InitFonts() then
                        timer.Remove("MutinyComp_WaitForXeninUI")
                    end
                end)
            end
        end)
    end)
end

MutinyComp.Colors = {
    background = Color(22, 22, 22),
    backgroundLight = Color(32, 32, 32),
    navbar = Color(26, 26, 26),
    primary = Color(59, 130, 246),
    accent = Color(99, 102, 241),
    attackers = Color(239, 68, 68),
    defenders = Color(59, 130, 246),
    spectators = Color(234, 179, 8),
    success = Color(34, 197, 94),
    warning = Color(245, 158, 11),
    error = Color(239, 68, 68),
    info = Color(59, 130, 246),
    text = Color(255, 255, 255),
    textMuted = Color(156, 163, 175),
    textDark = Color(107, 114, 128),
    money = Color(34, 197, 94),
    border = Color(45, 45, 45)
}

function MutinyComp.GetTeamColor(team)
    return MutinyComp.Colors[team] or MutinyComp.Colors.textMuted
end

function MutinyComp.GetTeamDisplayName(team)
    local customNames = MutinyComp.State.customTeamNames
    if customNames then
        if team == "attackers" and customNames.attackers and customNames.attackers ~= "" then
            return customNames.attackers
        elseif team == "defenders" and customNames.defenders and customNames.defenders ~= "" then
            return customNames.defenders
        end
    end
    if team == "attackers" then
        return "Terrorists"
    elseif team == "defenders" then
        return "Counter-Terrorists"
    end
    return team
end

MutinyComp.PlayerStates = MutinyComp.PlayerStates or {}

function MutinyComp.GetPlayerCompTeam(p)
    if not IsValid(p) then return "none" end
    local st = MutinyComp.PlayerStates[p:SteamID64()]
    if st then return st.team end
    return EntGetNWString(p, "MutinyComp_Team", "none")
end

function MutinyComp.IsPlayerCompDead(p)
    if not IsValid(p) then return false end
    local st = MutinyComp.PlayerStates[p:SteamID64()]
    if st then return st.dead == true end
    return p:GetNWBool("MutinyComp_Dead", false)
end

net.Receive("MutinyComp.PlayerSync", function()
    local sid = net.ReadString()
    local teamName = net.ReadString()
    local dead = net.ReadBool()

    MutinyComp.PlayerStates[sid] = {team = teamName, dead = dead}

    local lp = LocalPlayer()
    if IsValid(lp) and lp:SteamID64() == sid then
        MutinyComp.LocalTeam = teamName
        if teamName == "none" then
            MutinyComp.MySpawnPos = nil
        end
    end
end)

net.Receive("MutinyComp.SpawnPosSync", function()
    MutinyComp.MySpawnPos = net.ReadVector()
end)

function MutinyComp.GetLocalTeam()
    return MutinyComp.GetPlayerCompTeam(LocalPlayer())
end

function MutinyComp.IsInTeam()
    return MutinyComp.GetLocalTeam() ~= "none"
end

function MutinyComp.IsCompetitiveMode()
    return MutinyComp.State.mode == MutinyComp.Modes.COMPETITIVE
end

function MutinyComp.IsAdminMode()
    return MutinyComp.State.mode == MutinyComp.Modes.ADMIN
end

function MutinyComp.IsDisabled()
    return MutinyComp.State.mode == MutinyComp.Modes.DISABLED
end

function MutinyComp.ShadowText(text, font, x, y, col, alignX, alignY, offset)
    offset = offset or 1
    draw.SimpleText(text, font, x + offset, y + offset, Color(0, 0, 0, 180), alignX, alignY)
    draw.SimpleText(text, font, x, y, col, alignX, alignY)
end

local blurMat = Material("pp/blurscreen")
function MutinyComp.DrawBlur(x, y, w, h, amount)
    amount = amount or 3
    surface.SetDrawColor(255, 255, 255)
    surface.SetMaterial(blurMat)

    for i = 1, amount do
        blurMat:SetFloat("$blur", (i / amount) * 4)
        blurMat:Recompute()
        render.UpdateScreenEffectTexture()

        render.SetScissorRect(x, y, x + w, y + h, true)
        surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
        render.SetScissorRect(0, 0, 0, 0, false)
    end
end

net.Receive("MutinyComp.UpdateUI", function()
    local data = net.ReadTable()

    local oldMode = MutinyComp.State.mode

    MutinyComp.State.enabled = data.enabled
    MutinyComp.State.mode = data.mode
    MutinyComp.State.roundActive = data.roundActive
    MutinyComp.State.bombPlanted = data.bombPlanted
    MutinyComp.State.score = data.score
    MutinyComp.State.roundEndTime = data.roundEndTime
    MutinyComp.State.bombPlantTime = data.bombPlantTime
    MutinyComp.State.frozenUntil = data.frozenUntil
    MutinyComp.State.buyTimeEnd = data.buyTimeEnd
    MutinyComp.State.currentRound = data.currentRound
    MutinyComp.State.maxRounds = data.maxRounds or 12
    MutinyComp.State.isCompetitive = data.isCompetitive
    MutinyComp.State.isOvertime = data.isOvertime or false

    if data.gameFrozen ~= nil then
        MutinyComp.State.gameFrozen = data.gameFrozen
    end
    if data.matchActive ~= nil then
        MutinyComp.State.matchActive = data.matchActive
    end
    if data.customTeamNames then
        MutinyComp.State.customTeamNames = data.customTeamNames
    end

    if oldMode ~= data.mode then
        hook.Run("MutinyComp.ModeChanged", data.mode)
    end

    local lp = LocalPlayer()
    if IsValid(lp) then
        MutinyComp.LocalTeam = MutinyComp.GetLocalTeam()
        if MutinyComp.LocalTeam ~= "none" then
            MutinyComp.RemoveAllPets()
        end
    end
end)

MutinyComp.SeriesState = MutinyComp.SeriesState or {active = false}
MutinyComp.AdminState = MutinyComp.AdminState or nil

net.Receive("MutinyComp.SeriesUpdate", function()
    MutinyComp.SeriesState = net.ReadTable() or {active = false}
    hook.Run("MutinyComp.SeriesUpdated")
end)

net.Receive("MutinyComp.AdminState", function()
    MutinyComp.AdminState = net.ReadTable()
    hook.Run("MutinyComp.AdminStateUpdated")
end)

net.Receive("MutinyComp.ModeUpdate", function()
    local mode = net.ReadInt(8)
    local matchActive = net.ReadBool()

    MutinyComp.State.mode = mode
    MutinyComp.State.enabled = mode ~= MutinyComp.Modes.DISABLED
    MutinyComp.State.matchActive = matchActive

    if mode ~= MutinyComp.Modes.COMPETITIVE then
        MutinyComp.InQueue = false
    end

    hook.Run("MutinyComp.ModeChanged", mode)
end)

net.Receive("MutinyComp.UpdateBombSites", function()
    MutinyComp.BombSites = net.ReadTable()
end)

net.Receive("MutinyComp.UpdateMoney", function()
    local entIndex = net.ReadUInt(8)
    local amount = net.ReadInt(32)
    MutinyComp.PlayerMoney[entIndex] = amount
end)

MutinyComp.MoneyNotifications = {}

net.Receive("MutinyComp.MoneyNotification", function()
    local amount = net.ReadInt(32)
    local reason = net.ReadString()

    local notification = {
        amount = amount,
        reason = reason,
        startTime = CurTime(),
        duration = 3
    }
    table.insert(MutinyComp.MoneyNotifications, notification)

    if amount > 0 then
        surface.PlaySound("buttons/button15.wav")
    end
end)

hook.Add("HUDPaint", "MutinyComp_MoneyNotifications", function()
    if not MutinyComp.State.enabled then return end
    if not MutinyComp.MoneyNotifications then return end

    local now = CurTime()

    for i = #MutinyComp.MoneyNotifications, 1, -1 do
        local notif = MutinyComp.MoneyNotifications[i]
        if now - notif.startTime > notif.duration then
            table.remove(MutinyComp.MoneyNotifications, i)
        end
    end

    if not MutinyHUD.Begin("comp.moneyticker") then return end

    local ss = ScrH() / 1080
    local scrW, scrH = ScrW(), ScrH()
    local y = scrH * 0.3

    for i = #MutinyComp.MoneyNotifications, 1, -1 do
        local notif = MutinyComp.MoneyNotifications[i]
        local elapsed = now - notif.startTime

        local alpha = 255
        if elapsed > notif.duration - 0.5 then
            alpha = 255 * (1 - (elapsed - (notif.duration - 0.5)) / 0.5)
        end

        local color = notif.amount >= 0 and Color(100, 255, 100, alpha) or Color(255, 100, 100, alpha)
        local sign = notif.amount >= 0 and "+" or ""
        local text = sign .. "$" .. notif.amount

        if notif.reason and notif.reason ~= "" then
            text = text .. " (" .. notif.reason .. ")"
        end

        draw.SimpleText(text, "MutinyComp.Text", scrW - 20 * ss, y, color, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        y = y + 30 * ss
    end

    MutinyHUD.End()
end)

net.Receive("MutinyComp.BombPlanted", function()
    local pos = net.ReadVector()
    local planterName = net.ReadString()

    MutinyComp.State.bombPlanted = true
    MutinyComp.State.bombPos = pos
    MutinyComp.State.bombPlanterName = planterName
    MutinyComp.State.bombPlantedTime = CurTime()
end)

net.Receive("MutinyComp.PlantProgress", function()
    MutinyComp.Actions.isPlanting = net.ReadBool()
    MutinyComp.Actions.plantProgress = net.ReadFloat()
end)

net.Receive("MutinyComp.DefuseProgress", function()
    MutinyComp.Actions.isDefusing = net.ReadBool()
    MutinyComp.Actions.defuseProgress = net.ReadFloat()
end)

net.Receive("MutinyComp.ActionCancelled", function()
    MutinyComp.Actions.isPlanting = false
    MutinyComp.Actions.plantProgress = 0
    MutinyComp.Actions.isDefusing = false
    MutinyComp.Actions.defuseProgress = 0
end)

hook.Add("PlayerDeath", "MutinyComp_ResetActionsOnDeath", function(victim, inflictor, attacker)
    if victim == LocalPlayer() then
        MutinyComp.Actions.isPlanting = false
        MutinyComp.Actions.plantProgress = 0
        MutinyComp.Actions.isDefusing = false
        MutinyComp.Actions.defuseProgress = 0
    end
end)

hook.Add("PlayerSpawn", "MutinyComp_ResetActionsOnSpawn", function(ply)
    if ply == LocalPlayer() then
        MutinyComp.Actions.isPlanting = false
        MutinyComp.Actions.plantProgress = 0
        MutinyComp.Actions.isDefusing = false
        MutinyComp.Actions.defuseProgress = 0
    end
end)

net.Receive("MutinyComp.UpdateQueue", function()
    MutinyComp.QueueInfo = net.ReadTable()

    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local localSteamID = lp:SteamID64()
    MutinyComp.InQueue = false

    if MutinyComp.QueueInfo.inQueue then
        for _, info in ipairs(MutinyComp.QueueInfo.inQueue) do
            if info.steamid == localSteamID then
                MutinyComp.InQueue = true
                break
            end
        end
    end

    hook.Run("MutinyComp.QueueUpdated")
end)

net.Receive("MutinyComp.SendStats", function()
    MutinyComp.Stats = net.ReadTable()
    hook.Run("MutinyComp.StatsUpdated")
end)

net.Receive("MutinyComp.SendLeaderboard", function()
    local count = net.ReadUInt(8)
    MutinyComp.Leaderboard = {}

    for i = 1, count do
        table.insert(MutinyComp.Leaderboard, {
            steamid = net.ReadString(),
            name = net.ReadString(),
            elo = net.ReadUInt(16),
            wins = net.ReadUInt(16),
            losses = net.ReadUInt(16),
            rank = net.ReadString()
        })
    end

    hook.Run("MutinyComp.LeaderboardUpdated")
end)

net.Receive("MutinyComp.SendMatchHistory", function()
    local count = net.ReadUInt(8)
    MutinyComp.MatchHistory = {}

    for i = 1, count do
        table.insert(MutinyComp.MatchHistory, {
            date = net.ReadString(),
            result = net.ReadString(),
            teamScore = net.ReadUInt(8),
            enemyScore = net.ReadUInt(8),
            eloChange = net.ReadInt(16),
            arena = net.ReadString()
        })
    end

    hook.Run("MutinyComp.MatchHistoryUpdated")
end)

net.Receive("MutinyComp.UpdateParty", function()
    local partyData = net.ReadTable()

    if partyData.id then
        MutinyComp.Party = partyData
    else
        MutinyComp.Party = nil
    end

    hook.Run("MutinyComp.PartyUpdated")
end)

net.Receive("MutinyComp.PartyInvite", function()
    local leaderName = net.ReadString()
    local partyId = net.ReadString()

    MutinyComp.ShowPartyInvite(leaderName, partyId)
end)

net.Receive("MutinyComp.OpenMenu", function()
    MutinyComp.OpenMainMenu()
end)

net.Receive("MutinyComp.OpenAdminMenu", function()
    local data = net.ReadTable()
    MutinyDelivery.Require("comp.admin", function()
        MutinyComp.OpenAdminMenu(data)
    end)
end)

net.Receive("MutinyComp.QueueTimer", function()
    local timeLeft = net.ReadFloat()
    if timeLeft > 0 then
        MutinyComp.QueueTimeLeft = timeLeft
        MutinyComp.QueueStartTime = CurTime()
    else
        MutinyComp.QueueTimeLeft = 0
        MutinyComp.QueueStartTime = nil
    end
    hook.Run("MutinyComp.QueueTimerUpdated")
end)

net.Receive("MutinyComp.MatchFound", function()
    local arenaName = net.ReadString()
    MutinyComp.QueueTimeLeft = 0
    MutinyComp.QueueStartTime = nil
    MutinyComp.MatchFoundTime = CurTime()
    MutinyComp.MatchFoundArena = arenaName
    surface.PlaySound("buttons/button14.wav")
    hook.Run("MutinyComp.MatchFound", arenaName)
end)

net.Receive("MutinyComp.Overtime", function()
    MutinyComp.State.isOvertime = true
    surface.PlaySound("buttons/button9.wav")
end)

hook.Add("KeyPress", "MutinyComp_Actions", function(ply, key)
    if ply ~= LocalPlayer() then return end
    if not MutinyComp.State.roundActive then return end

    if key == IN_USE then
        local team = MutinyComp.GetLocalTeam()

        if team == "attackers" and ply:HasWeapon("weapon_csgo_c4") and not MutinyComp.State.bombPlanted then
            for i, site in ipairs(MutinyComp.BombSites) do
                if EntGetPos(ply):Distance(site.pos) <= site.radius then
                    net.Start("MutinyComp.PlantBomb")
                    net.WriteInt(i, 8)
                    net.SendToServer()
                    break
                end
            end
        elseif team == "defenders" and MutinyComp.State.bombPlanted then
            net.Start("MutinyComp.DefuseBomb")
            net.SendToServer()
        end
    end
end)

local buyMenuCooldown = 0
hook.Add("PlayerButtonDown", "MutinyComp_BuyMenu", function(ply, button)
    if ply ~= LocalPlayer() then return end
    if button ~= KEY_B then return end
    if CurTime() < buyMenuCooldown then return end

    buyMenuCooldown = CurTime() + 0.5

    if MutinyComp.State.roundActive then
        if CurTime() >= MutinyComp.State.buyTimeEnd then
            PlyChatPrint(LocalPlayer(), "{red MUTINY Battles |} {orange Buy time has ended!}")
            return
        end

        local spawnPos = MutinyComp.MySpawnPos or EntGetNWVector(LocalPlayer(), "MutinyComp_SpawnPos", nil)
        if spawnPos and EntGetPos(LocalPlayer()):Distance(spawnPos) > MutinyComp.Config.BuyZoneRadius then
            PlyChatPrint(LocalPlayer(), "{red MUTINY Battles |} {orange You are too far from spawn to buy!}")
            return
        end

        if IsValid(MutinyComp.UI.BuyMenu) then
            MutinyComp.UI.BuyMenu:Remove()
        else
            MutinyComp.OpenBuyMenu()
        end
    end
end)

hook.Add("PlayerButtonDown", "MutinyComp_DropBomb", function(ply, button)
    if ply ~= LocalPlayer() then return end
    if button ~= KEY_G then return end

    if MutinyComp.State.roundActive and MutinyComp.GetLocalTeam() == "attackers" then
        if ply:HasWeapon("weapon_csgo_c4") and not MutinyComp.State.bombPlanted then
            net.Start("MutinyComp.DropBomb")
            net.SendToServer()
        end
    end
end)

local dropWeaponCooldown = 0
hook.Add("PlayerButtonDown", "MutinyComp_DropWeapon", function(ply, button)
    if ply ~= LocalPlayer() then return end
    if button ~= KEY_Q then return end
    if CurTime() < dropWeaponCooldown then return end

    if not MutinyComp.State.roundActive then return end

    local team = MutinyComp.GetLocalTeam()
    if team ~= "attackers" and team ~= "defenders" then return end

    if not EntAlive(ply) then return end

    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return end

    local class = wep:GetClass()
    local nonDroppable = {
        ["weapon_csgo_knife"] = true,
        ["weapon_csgo_knife_t"] = true,
        ["weapon_knife"] = true,
        ["weapon_csgo_c4"] = true,
        ["m9k_usp"] = true
    }

    if nonDroppable[class] then return end

    dropWeaponCooldown = CurTime() + 0.5
    net.Start("MutinyComp.DropWeapon")
    net.SendToServer()
end)

hook.Add("InitPostEntity", "MutinyComp_Init", function()
    timer.Simple(2, function()
        MutinyComp.LocalTeam = MutinyComp.GetLocalTeam()
        net.Start("MutinyComp.GetStats")
        net.SendToServer()
    end)
end)

function MutinyComp.ShowPartyInvite(leaderName, partyId)
    surface.PlaySound("buttons/button9.wav")

    local ss = ScrH() / 1080
    local popup = vgui.Create("XeninUI.Frame")
    popup:SetSize(math.Round(400 * ss), math.Round(150 * ss))
    popup:SetPos(math.Round(ScrW() - 420 * ss), math.Round(80 * ss))
    popup:SetTitle("")
    popup:ShowCloseButton(false)
    if popup.SetDraggable then popup:SetDraggable(false) end
    popup:SetAlpha(0)
    popup:AlphaTo(255, 0.3)

    popup.Paint = function(pnl, w, h)
        local pss = ScrH() / 1080
        MutinyComp.DrawBlur(0, 0, w, h, 4)
        draw.RoundedBox(12 * pss, 0, 0, w, h, MutinyComp.Colors.background)
        draw.RoundedBox(0, 0, 0, w, 4 * pss, MutinyComp.Colors.primary)

        MutinyComp.ShadowText("PARTY INVITE", "MutinyComp.Header", w/2, 30 * pss, MutinyComp.Colors.primary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        MutinyComp.ShadowText("From: " .. leaderName, "MutinyComp.Text", w/2, 55 * pss, MutinyComp.Colors.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local btnContainer = vgui.Create("Panel", popup)
    btnContainer:SetPos(math.Round(30 * ss), math.Round(90 * ss))
    btnContainer:SetSize(math.Round(340 * ss), math.Round(40 * ss))

    local acceptBtn = vgui.Create("XeninUI.ButtonV2", btnContainer)
    acceptBtn:SetPos(0, 0)
    acceptBtn:SetSize(math.Round(160 * ss), math.Round(40 * ss))
    acceptBtn:SetText("ACCEPT")
    acceptBtn:SetRoundness(math.Round(6 * ss))
    acceptBtn:SetSolidColor(MutinyComp.Colors.success)
    acceptBtn.Font = "MutinyComp.Text"
    acceptBtn.DoClick = function()
        net.Start("MutinyComp.AcceptInvite")
        net.WriteString(partyId)
        net.SendToServer()
        popup:AlphaTo(0, 0.2, 0, function()
            if IsValid(popup) then popup:Remove() end
        end)
    end

    local declineBtn = vgui.Create("XeninUI.ButtonV2", btnContainer)
    declineBtn:SetPos(math.Round(180 * ss), 0)
    declineBtn:SetSize(math.Round(160 * ss), math.Round(40 * ss))
    declineBtn:SetText("DECLINE")
    declineBtn:SetRoundness(math.Round(6 * ss))
    declineBtn:SetSolidColor(MutinyComp.Colors.error)
    declineBtn.Font = "MutinyComp.Text"
    declineBtn.DoClick = function()
        net.Start("MutinyComp.DeclineInvite")
        net.WriteString(partyId)
        net.SendToServer()
        popup:AlphaTo(0, 0.2, 0, function()
            if IsValid(popup) then popup:Remove() end
        end)
    end

    timer.Simple(30, function()
        if IsValid(popup) then
            popup:AlphaTo(0, 0.3, 0, function()
                if IsValid(popup) then popup:Remove() end
            end)
        end
    end)
end

function MutinyComp.RemoveAllPets()
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply.DPets_Spawned) then
            ply.DPets_Spawned:Remove()
            ply.DPets_Spawned = nil
        end
    end
end

net.Receive("MutinyComp.PlaySound", function()
    local sound = net.ReadString()
    surface.PlaySound(sound)
end)

net.Receive("MutinyComp.CustomTeamNames", function()
    MutinyComp.State.customTeamNames = {
        attackers = net.ReadString(),
        defenders = net.ReadString()
    }
end)

net.Receive("MutinyComp.GameFrozen", function()
    MutinyComp.State.gameFrozen = net.ReadBool()
end)

MutinyComp.ActivePings = MutinyComp.ActivePings or {}

local PING = {}
PING.__index = PING

function PING:Create(data)
    local ping = setmetatable({}, PING)
    ping.pos = data.pos
    ping.playerNick = data.playerNick
    ping.playerColor = data.playerColor or Color(255, 255, 255)
    ping.isDeath = data.isDeath or false
    ping.startTime = CurTime()
    ping.duration = ping.isDeath and 8 or 5
    ping.alpha = 0
    ping.beamHeight = 0
    ping.animDuration = 0.15

    if not ping.isDeath then
        surface.PlaySound("buttons/button15.wav")
    end

    return ping
end

function PING:Think()
    local timeElapsed = CurTime() - self.startTime
    local timeLeft = self.duration - timeElapsed

    if timeElapsed < self.animDuration then
        local progress = timeElapsed / self.animDuration
        self.alpha = Lerp(progress, 0, 255)
        self.beamHeight = Lerp(progress, 0, 100)
    elseif timeLeft < 0.5 then
        self.alpha = Lerp(timeLeft * 2, 0, 255)
    else
        self.alpha = 255
    end

    return timeElapsed < self.duration
end

function PING:GetDistance()
    return EntGetPos(LocalPlayer()):Distance(self.pos)
end

function PING:Draw2D()
    local ss = ScrH() / 1080
    local screenPos = self.pos:ToScreen()
    if not screenPos.visible then return end

    local distance = math.Round(self:GetDistance() / 52.49)
    local text = self.playerNick .. " " .. distance .. "m"

    surface.SetFont("MutinyComp.TextSmall")
    local tw, th = surface.GetTextSize(text)

    local textY = screenPos.y - 55 * ss

    draw.RoundedBox(4 * ss, screenPos.x - tw/2 - 4 * ss, textY - 2 * ss, tw + 8 * ss, th + 4 * ss, Color(0, 0, 0, self.alpha * 0.7))
    draw.SimpleText(text, "MutinyComp.TextSmall", screenPos.x, textY, Color(255, 255, 255, self.alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

    local markerSize = 14 * ss
    local color = self.isDeath and Color(255, 70, 70) or Color(255, 200, 50)

    draw.NoTexture()
    surface.SetDrawColor(color.r, color.g, color.b, self.alpha * 0.3)
    MutinyComp.DrawCircle(screenPos.x, screenPos.y, markerSize * 1.5, 32)

    surface.SetDrawColor(0, 0, 0, self.alpha * 0.8)
    MutinyComp.DrawCircle(screenPos.x, screenPos.y, markerSize, 32)

    surface.SetDrawColor(color.r, color.g, color.b, self.alpha)
    MutinyComp.DrawCircle(screenPos.x, screenPos.y, markerSize - 2 * ss, 32)

    if self.isDeath then
        surface.SetDrawColor(255, 255, 255, self.alpha)
        local s = 4 * ss
        surface.DrawLine(screenPos.x - s, screenPos.y - s, screenPos.x + s, screenPos.y + s)
        surface.DrawLine(screenPos.x - s, screenPos.y + s, screenPos.x + s, screenPos.y - s)
    else
        draw.SimpleText("!", "MutinyComp.TextSmall", screenPos.x, screenPos.y, Color(255, 255, 255, self.alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local matPingBeam = Material("sprites/laserbeam")

function PING:Draw3D()
    render.SetMaterial(matPingBeam)
    local beamColor = self.isDeath and Color(255, 70, 70, self.alpha * 0.4) or Color(255, 200, 50, self.alpha * 0.4)

    render.DrawBeam(self.pos, self.pos + Vector(0, 0, self.beamHeight), 4, 0, 1, beamColor)
end

function MutinyComp.DrawCircle(x, y, radius, seg)
    local cir = {}
    table.insert(cir, { x = x, y = y, u = 0, v = 0 })
    for i = 0, seg do
        local a = math.rad((i / seg) * -360)
        table.insert(cir, { x = x + math.sin(a) * radius, y = y + math.cos(a) * radius, u = 0, v = 0 })
    end
    table.insert(cir, { x = x + math.sin(0) * radius, y = y + math.cos(0) * radius, u = 0, v = 0 })
    surface.DrawPoly(cir)
end

net.Receive("MutinyComp.Ping", function()
    local pos = net.ReadVector()
    local playerNick = net.ReadString()
    local playerColor = net.ReadColor()
    local isDeath = net.ReadBool()
    local ping = PING:Create({
        pos = pos,
        playerNick = playerNick,
        playerColor = playerColor,
        isDeath = isDeath
    })
    table.insert(MutinyComp.ActivePings, ping)
end)

local pingCooldown = 0
hook.Add("PlayerButtonDown", "MutinyComp_Ping", function(ply, button)
    if ply ~= LocalPlayer() then return end
    if button ~= KEY_H then return end
    if not MutinyComp.IsInTeam() then return end

    local team = MutinyComp.GetLocalTeam()
    if team ~= "attackers" and team ~= "defenders" then return end

    if CurTime() < pingCooldown then return end
    pingCooldown = CurTime() + 1

    local tr = PlyGetEyeTrace(LocalPlayer())
    if not tr.Hit then return end

    net.Start("MutinyComp.PingRequest")
    net.WriteVector(tr.HitPos)
    net.SendToServer()
end)

hook.Add("HUDPaint", "MutinyComp_DrawPings", function()
    for i = #MutinyComp.ActivePings, 1, -1 do
        local ping = MutinyComp.ActivePings[i]
        if not ping:Think() then
            table.remove(MutinyComp.ActivePings, i)
        else
            ping:Draw2D()
        end
    end
end)

hook.Add("PostDrawTranslucentRenderables", "MutinyComp_DrawPings3D", function()
    for _, ping in ipairs(MutinyComp.ActivePings) do
        ping:Draw3D()
    end
end)

hook.Add("XeninInventory.CanUseInventory", "MutinyComp_BlockInventoryClient", function(ply)
    if MutinyComp.IsInTeam and MutinyComp.IsInTeam() then
        return false
    end
end)

function MutinyComp.IsParticipant()
    if not MutinyComp.State.enabled then return false end
    if not IsValid(LocalPlayer()) then return false end
    return MutinyComp.IsInTeam()
end

local hiddenPanels = {}
local function SetPanelHidden(pnl, hide)
    if not IsValid(pnl) then return end
    if hide then
        if pnl:IsVisible() then
            pnl:SetVisible(false)
            hiddenPanels[pnl] = true
        end
    elseif hiddenPanels[pnl] then
        pnl:SetVisible(true)
        hiddenPanels[pnl] = nil
    end
end

timer.Create("MutinyComp_ExternalUIGuard", 0.5, 0, function()
    local participant = MutinyComp.IsParticipant()
    MutinyComp.MatchActive = participant

    for pnl in pairs(hiddenPanels) do
        if not IsValid(pnl) then
            hiddenPanels[pnl] = nil
        end
    end

    if participant then
        if istable(F4Menu) and IsValid(F4Menu.Frame) and F4Menu.Frame:IsVisible() then
            F4Menu.Frame:Hide()
        end
    end

    local lp = LocalPlayer()
    if IsValid(lp) then
        SetPanelHidden(lp.partyTeamDisplay, participant)
    end
    if istable(NUKEDEFUSAL) then
        SetPanelHidden(NUKEDEFUSAL.EncryptedPanel, participant)
        SetPanelHidden(NUKEDEFUSAL.CountdownPanel, participant)
        SetPanelHidden(NUKEDEFUSAL.ProgressPanel, participant)
    end
    SetPanelHidden(BRS_CENTER_NOTIF_PANEL, participant)
end)

