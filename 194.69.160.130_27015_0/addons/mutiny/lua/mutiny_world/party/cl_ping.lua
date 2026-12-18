-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/party/cl_ping.lua

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local PlyGetParty = PlyMeta.GetParty
local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local pairs = pairs
local Lerp = Lerp
local draw_SimpleText = draw.SimpleText
local draw_RoundedBox = draw.RoundedBox

PARTY.Pings = PARTY.Pings or {}
PARTY.ActivePings = PARTY.ActivePings or {}

PARTY.Funcs:CreateFont("PARTY.Ping.Text", 14, 700)
PARTY.Funcs:CreateFont("PARTY.Ping.Icon", 14, 800)

CreateClientConVar("party_ping_key", "72", true, true)

PARTY.PingsEnabled = false

local PING = {}
PING.__index = PING

function PING:Create(data)
    local ping = setmetatable({}, PING)

    ping.id = data.id or math.random(1, 999999)
    ping.pos = data.pos
    ping.player = data.player
    ping.playerNick = data.playerNick
    ping.playerColor = data.playerColor or team.GetColor(IsValid(data.player) and data.player:Team() or 1)
    ping.isDeath = data.isDeath or false
    ping.startTime = CurTime()
    ping.duration = ping.isDeath and 8 or 5
    ping.alpha = 0
    ping.beamHeight = 0

    ping.animStartTime = CurTime()
    ping.animDuration = 0.15

    if ping.isDeath and IsValid(ping.player) and ping.player == LocalPlayer() then

    elseif ping.isDeath then

        if not GetConVar("party_disable_death_sound"):GetBool() then
            surface.PlaySound("buttons/button10.wav")
        end
    else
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

function PING:GetScreenPos()
    return self.pos:ToScreen()
end

function PING:GetDistance()
    return EntGetPos(LocalPlayer()):Distance(self.pos)
end

function PING:Draw2D()
    local ss = ScrH() / 1080
    local screenPos = self:GetScreenPos()
    if not screenPos.visible then return end

    local distance = math.Round(self:GetDistance() / 52.49)

    local text = self.playerNick .. " " .. distance .. "m"

    surface.SetFont("PARTY.Ping.Text")
    local tw, th = surface.GetTextSize(text)

    local textY = screenPos.y - 55 * ss

    draw.RoundedBox(4 * ss, screenPos.x - tw/2 - 4 * ss, textY - 2 * ss, tw + 8 * ss, th + 4 * ss, Color(0, 0, 0, self.alpha * 0.7))

    draw.SimpleText(text, "PARTY.Ping.Text", screenPos.x, textY, Color(255, 255, 255, self.alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

    local markerSize = 14 * ss
    local color = self.isDeath and Color(255, 70, 70) or Color(255, 200, 50)

    draw.NoTexture()
    surface.SetDrawColor(color.r, color.g, color.b, self.alpha * 0.3)
    draw.Circle(screenPos.x, screenPos.y, markerSize * 1.5, 64)

    surface.SetDrawColor(0, 0, 0, self.alpha * 0.8)
    draw.Circle(screenPos.x, screenPos.y, markerSize, 64)

    surface.SetDrawColor(color.r, color.g, color.b, self.alpha)
    draw.Circle(screenPos.x, screenPos.y, markerSize - 2 * ss, 64)

    surface.SetDrawColor(255, 255, 255, self.alpha)
    if self.isDeath then
        local s = 4 * ss
        surface.DrawLine(screenPos.x - s, screenPos.y - s, screenPos.x + s, screenPos.y + s)
        surface.DrawLine(screenPos.x - s, screenPos.y + s, screenPos.x + s, screenPos.y - s)
        surface.DrawLine(screenPos.x - s + 1 * ss, screenPos.y - s, screenPos.x + s + 1 * ss, screenPos.y + s)
        surface.DrawLine(screenPos.x - s + 1 * ss, screenPos.y + s, screenPos.x + s + 1 * ss, screenPos.y - s)
    else
        draw.SimpleText("!", "PARTY.Ping.Icon", screenPos.x, screenPos.y, Color(255, 255, 255, self.alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local matPingBeam = Material("sprites/laserbeam")

function PING:Draw3D()

    render.SetMaterial(matPingBeam)
    local beamColor = self.isDeath and Color(255, 70, 70, self.alpha * 0.4) or Color(255, 200, 50, self.alpha * 0.4)

    render.DrawBeam(
        self.pos,
        self.pos + Vector(0, 0, self.beamHeight),
        4,
        0,
        1,
        beamColor
    )

    local ang = Angle(0, 0, 0)

    cam.Start3D2D(self.pos + Vector(0, 0, 1), ang, 0.1)
        local size = 70

        surface.SetDrawColor(0, 0, 0, self.alpha * 0.5)
        draw.NoTexture()
        for i = 0, 3 do
            draw.Circle(0, 0, size + i, 64)
        end

        local color = self.isDeath and Color(255, 70, 70) or Color(255, 200, 50)
        surface.SetDrawColor(color.r, color.g, color.b, self.alpha * 0.3)
        draw.Circle(0, 0, size, 64)
    cam.End3D2D()
end

net.Receive("PARTY.Ping.Create", function()
    local data = net.ReadTable()

    local ping = PING:Create(data)
    PARTY.ActivePings[ping.id] = ping

    if not data.isDeath and IsValid(data.player) and data.player ~= LocalPlayer() then
        if not GetConVar("party_disable_ping_chat"):GetBool() then
            MutinyChat.AddText("Party", XeninUI.Theme.Green, "[Party] ", team.GetColor(data.player:Team()), data.playerNick, color_white, " marked a location")
        end
    end
end)

net.Receive("PARTY.Ping.Settings", function()
    PARTY.PingsEnabled = net.ReadBool()
end)

hook.Add("PlayerButtonDown", "PARTY.PingSystem", function(ply, button)
    if ply ~= LocalPlayer() then return end

    local party = PlyGetParty(LocalPlayer())
    if not party then return end

    local pingKey = GetConVar("party_ping_key"):GetInt()
    if button ~= pingKey then return end

    if not PARTY.PingsEnabled then
        MutinyChat.AddText("Party", XeninUI.Theme.Red, "[Party] ", color_white, "Pings are disabled by the party leader")
        return
    end

    PARTY.LastPingTime = PARTY.LastPingTime or 0
    if CurTime() - PARTY.LastPingTime < 1 then return end
    PARTY.LastPingTime = CurTime()

    local tr = PlyGetEyeTrace(LocalPlayer())
    if not tr.Hit then return end

    net.Start("PARTY.Ping.Request")
        net.WriteVector(tr.HitPos)
    net.SendToServer()
end)

hook.Add("HUDPaint", "PARTY.DrawPings", function()
    if MutinyComp and MutinyComp.IsParticipant and MutinyComp.IsParticipant() then return end
    for id, ping in pairs(PARTY.ActivePings) do
        if not ping:Think() then
            PARTY.ActivePings[id] = nil
        else
            ping:Draw2D()
        end
    end
end)

if not draw.Circle then
    function draw.Circle(x, y, radius, seg)
        local cir = {}
        table.insert(cir, {x = x, y = y, u = 0.5, v = 0.5})
        for i = 0, seg do
            local a = math.rad((i / seg) * -360)
            table.insert(cir, {x = x + math.sin(a) * radius, y = y + math.cos(a) * radius})
        end

        local a = math.rad(0)
        table.insert(cir, {x = x + math.sin(a) * radius, y = y + math.cos(a) * radius})

        surface.DrawPoly(cir)
    end
end

hook.Add("PostDrawTranslucentRenderables", "PARTY.DrawPings3D", function()
    for id, ping in pairs(PARTY.ActivePings) do
        if PARTY.ActivePings[id] then
            ping:Draw3D()
        end
    end
end)

hook.Add("PARTY.CL.MemberDied", "PARTY.DeathPing", function(partyID, player)
    if not PARTY.PingsEnabled then return end

    local party = PARTY.Funcs:GetByID(partyID)
    if not party then return end

    if party:IsMember(LocalPlayer()) and player ~= LocalPlayer() then

    end
end)

hook.Add("PARTY.CL.PostPartyRemove", "PARTY.CleanupPings", function(partyID, reason)
    PARTY.ActivePings = {}
end)

hook.Add("PARTY.CL.PostMemberRemoved", "PARTY.CleanupPings", function(partyID, player)
    if player == LocalPlayer() then
        PARTY.ActivePings = {}
    end
end)
