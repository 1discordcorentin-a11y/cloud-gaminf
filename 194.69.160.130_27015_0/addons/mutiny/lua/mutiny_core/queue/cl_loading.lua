-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/queue/cl_loading.lua
_lplualoader = _lplualoader or {}

_lplualoader.checks = _lplualoader.checks or {
    ["HUDPaint"] = false,
    ["Think"] = false,
    ["NetReply"] = false,
    ["UserInteract"] = true,
}
_lplualoader.status = _lplualoader.status or "waiting"
RunConsoleCommand("cl_drawhud", "0")

local hwCircle = Color(255, 122, 24)
local hwCircleGo = Color(255, 190, 74)
local hwEmbers = {}

local function hwActive()
    local MH = MutinyHalloween
    if MH == nil or MH.GetMode == nil then return false end

    return MH.GetMode() ~= "off"
end

local function hwBackdrop()
    if MutinyHUD == nil or MutinyHUD.SeasonPattern == nil then return end

    local ss = ScrH() / 1080
    local w, h = ScrW(), ScrH()

    MutinyHUD.SeasonPattern(0, 0, w, h, ss * 2.15, 3)
    MutinyHUD.SeasonPattern(-193, -117, w + 193, h + 117, ss * 1.27, 3)
end

local function hwDrawEmbers()
    if #hwEmbers == 0 then
        for i = 1, 420 do
            hwEmbers[i] = {
                x = math.random(0, ScrW()),
                y = math.random(0, ScrH()),
                size = math.random(1, 3),
                speed = math.random(4, 26) / 10,
                drift = math.random(-40, 40) / 100,
                phase = math.Rand(0, 6.28),
                alpha = math.random(18, 80)
            }
        end
    end

    local ft = math.min(FrameTime(), 0.1) * 60
    local now = CurTime()

    for i = 1, #hwEmbers do
        local e = hwEmbers[i]

        e.y = e.y - e.speed * ft
        e.x = e.x + math.sin(now * 0.6 + e.phase) * e.drift * ft

        if e.y < -4 then
            e.y = ScrH() + math.random(0, 60)
            e.x = math.random(0, ScrW())
        end

        surface.SetDrawColor(255, 138, 40, e.alpha * (0.55 + 0.45 * math.sin(now * 1.6 + e.phase)))
        surface.DrawRect(e.x, e.y, e.size, e.size)
    end
end

local function hwLogoAlpha()
    return 210 + math.sin(CurTime() * 2.3) * 20 + math.sin(CurTime() * 7.1) * 12
end

local function runFunctions()
    timer.Simple(1, function()
        _lplualoader.ui.status = "Finishing up"
        _lplualoader.ui.yuzde = 100
        timer.Simple(7, function()
            net.Start("_lplualoader.finished")
            net.SendToServer()
            hook.Run("_lplualoader.finished")
            _lplualoader.status = "finished"
            RunConsoleCommand("cl_drawhud", "1")
            RunConsoleCommand("cl_updaterate", "33")
            timer.Simple(10, function()
                sound.PlayFile("sound/buttons/combine_button2.wav", "", function()
                    hook.Remove("DrawOverlay", "_lplualoaderUI")
                    hook.Remove("HUDPaint", "_lplualoaderEnteringText")
                end)
            end)
            timer.Simple(10,function() _lplualoader.status22 = "yes" end)
        end)
    end)
end

hook.Add("InitPostEntity", "LPLualoaderinitpost", function()
    runFunctions()
end)

_lplualoader.colors = {
    ["black"] = Color(0,0,0),
    ["grey"] = Color(29,29,29),
    ["grey2"] = Color(37,37,37),
    ["blue"] = Color(255,255,255),
}
_lplualoader.ui = {
    ["status"] = "Click to Start!",
    ["yuzde"] = 0,
}
surface.CreateFont( "_lpluaNetwork", {
    font = "Arial",
    size = ScreenScale(18),
    weight = 1000,
})
surface.CreateFont( "_lpluaStatus", {
    font = "Arial",
    size = ScreenScale(9),
    weight = 500,
})
local serverlogomat = Material("icons/mutiny.png")
hook.Add("DrawOverlay" , "_lplualoaderUI" , function()
    if( _lplualoader.status != "waiting")  then return end
    if gui.IsGameUIVisible() then return end

    surface.SetDrawColor(0, 0, 0, 255)
    surface.DrawRect(0, 0, ScrW(), ScrH())

    local halloween = hwActive()
    if halloween then
        hwBackdrop()
        hwDrawEmbers()
    end

    local centerX = ScrW() / 2
    local centerY = ScrH() / 2
    local circleSize = 50

    local entering = _lplualoader.ui.status == "Finishing up"
    local loadingText = entering and "Entering....." or "Welcome back!"
    local colour = XeninUI.Theme.Blue
    if entering then
        colour = XeninUI.Theme.Green
    end
    if halloween then
        colour = entering and hwCircleGo or hwCircle
    end
    local pulsateSpeed = 2
    local alpha = math.abs(math.sin(CurTime() * pulsateSpeed)) * 255
    local textColor = Color(255, 255, 255, alpha)

    XeninUI:DrawLoadingCircle(centerX, centerY, 256, colour)

    surface.SetDrawColor(255, 255, 255, halloween and hwLogoAlpha() or 255)
    surface.SetMaterial(serverlogomat)
    surface.DrawTexturedRect(centerX - 64, centerY - 64, 128, 128)

    surface.SetFont("Xenin.Framework.Title")
    local textWidth, textHeight = surface.GetTextSize(loadingText)
    local textX = centerX - textWidth / 2
    local textY = centerY + circleSize + 120
    surface.SetTextColor(textColor)
    surface.SetTextPos(textX, textY)
    surface.DrawText(loadingText)
end)

timer.Create("_lpluaLoaderstatus" , 5 , 0 , function()
    if( _lplualoader.status != "waiting")  then return end

    for i , v in pairs(_lplualoader.checks) do
        if(v == false) then return end
    end
    _lplualoader.ui.status = "Starting Required Functions"
    _lplualoader.ui.yuzde = 10
    timer.Remove("_lpluaLoaderstatus")
end)

hook.Add("Think", "_lplualoaderUserInteraction", function()
    _lplualoader.checks["UserInteract"] = true
    timer.Simple(1, function()
        net.Start("_lplualoader.check")
        net.SendToServer()
    end)
    _lplualoader.ui.status = "Loading Lua Files"
    _lplualoader.ui.yuzde = 5
    hook.Remove("Think", "_lplualoaderUserInteraction")
end)

hook.Add("HUDPaint" , "_lplualoaderCHECK" ,function()
    _lplualoader.checks["HUDPaint"] = true
    serverlogomat = Material("icons/mutiny.png")
    hook.Remove("HUDPaint" , "_lplualoaderCHECK")
end)

hook.Add("Think" , "_lplualoaderCHECK" , function()
    _lplualoader.checks["Think"] = true
    hook.Remove("Think" , "_lplualoaderCHECK")
end)

net.Receive("_lplualoader.check" , function()
    _lplualoader.checks["NetReply"] = true
    _lplualoader.ui.status = "Loading Lua Files"
    _lplualoader.ui.yuzde = 5
end)

local updaterate = GetConVar("cl_updaterate")

hook.Add("KeyPress", "TrackPlayerKeyPressReset", function()
    if updaterate:GetInt() ~= 33 then
        RunConsoleCommand("cl_updaterate", "33")
    end
end)

