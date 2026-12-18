-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/nukedefusal/cl_networking.lua
local N = NUKEDEFUSAL
local UI = N.UI

net.Receive("NUKEDEFUSAL.EncryptedMessage", function()
    N.InitiatorName = net.ReadString()
end)

net.Receive("NUKEDEFUSAL.Countdown", function()
    net.ReadFloat()
end)

net.Receive("NUKEDEFUSAL.Prelude", function()
    local start = net.ReadFloat()
    local initiator = net.ReadString()
    local preview = net.ReadBool()

    N.InitiatorName = initiator
    N.Detonated = nil

    if not preview and N.PreviewLive then
        N:StopPreview()
    end

    N:BeginIntro(start, initiator, preview)
end)

net.Receive("NUKEDEFUSAL.Reveal", function()
    local name = net.ReadString()
    local reward = net.ReadDouble()
    local armedAt = net.ReadFloat()

    N:SetReveal(name, reward, armedAt)
end)

net.Receive("NUKEDEFUSAL.Preview", function()
    N:Preview(net.ReadString())
end)

net.Receive("NUKEDEFUSAL.EventStart", function()
    local endTime = net.ReadFloat()
    local pos = net.ReadVector()
    local name = net.ReadString()

    if N.PreviewLive then
        N:StopPreview()
    end

    N:EndIntro()
    N.Active = true
    N.Detonated = nil
    N.EndTime = endTime
    N.DefusalLocation = { pos = pos, name = name }
    N.SiteName = name
    UI.stagesDone = math.floor(math.Clamp(N.DefusalProgress or 0, 0, 1) * #N.Config.Stages + 1e-6)

    UI.Banner()
    UI.Progress()
    N:CreateZonePing()

    if endTime - CurTime() > N.Config.DefusalTime - 4 then
        N:BeginLanding(pos)
    else
        N.LiveAt = nil
    end
end)

net.Receive("NUKEDEFUSAL.SyncProgress", function()
    local progress = net.ReadFloat()
    local ply = net.ReadEntity()

    if N.PreviewLive then return end

    N.DefusalProgress = progress
    N.DefusingPlayer = ply

    if N.Active and not N.Detonated and not IsValid(N.ProgressPanel) then
        UI.Progress()
    end
end)

net.Receive("NUKEDEFUSAL.Detonation", function()
    N:EndIntro()
    N.Detonated = true
    N:RemoveZonePing()
    UI.DropProgress()
    UI.DropBanner()
    N:ShowDetonationEffects()
end)

net.Receive("NUKEDEFUSAL.DefusalSuccess", function()
    local defuser = net.ReadEntity()
    local topName = net.ReadString()
    local topPercent = net.ReadUInt(7)

    if topName == "" and IsValid(defuser) then
        topName = defuser:Nick()
    end

    UI.ShowSafe(topName, topPercent)
end)

net.Receive("NUKEDEFUSAL.EventEnd", function()
    if N.PreviewLive then return end

    N.Active = false
    N.Detonated = nil
    N.DefusingPlayer = nil
    N.DefusalProgress = 0
    N:EndIntro()
    UI.DropBanner()
    UI.DropProgress()
    N:RemoveZonePing()
end)

