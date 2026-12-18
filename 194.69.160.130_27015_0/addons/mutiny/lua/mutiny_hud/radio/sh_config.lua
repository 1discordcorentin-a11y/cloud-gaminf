-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/radio/sh_config.lua
MutinyRadio = MutinyRadio or {}
MutinyRadio.Config = MutinyRadio.Config or {}

local C = MutinyRadio.Config

C.JobCategory = "Government"
C.ExtraTeamCommands = {}

C.DefaultKey = KEY_B
C.DefaultGangKey = KEY_N
C.MaxTransmitTime = 30
C.HangTime = 1

C.PlaySquelch = true
C.SquelchOn = "npc/overwatch/radiovoice/on1.wav"
C.SquelchOff = {
    "npc/overwatch/radiovoice/off1.wav",
    "npc/overwatch/radiovoice/off2.wav",
    "npc/overwatch/radiovoice/off3.wav",
    "npc/overwatch/radiovoice/off4.wav",
}
C.SquelchVolume = 0.45
C.SquelchLevel = 60

C.StaticSound = "ambient/atmosphere/tone_quiet.wav"
C.StaticVolume = 0.05
C.StaticDSP = 0

C.AccentColor = Color(64, 170, 255)
C.AccentActive = Color(120, 215, 255)
C.GangAccent = Color(255, 176, 64)
C.GangAccentActive = Color(255, 208, 130)
C.Icon = "icon16/transmit.png"
C.GangIcon = "icon16/group.png"
C.HUDMarginX = 20
C.HUDMarginY = 150
C.HUDMaxRows = 3

local radioTeams

function MutinyRadio.BuildTeams()
    radioTeams = {}
    local teams = RPExtraTeams
    if not teams then return radioTeams end

    for idx, job in pairs(teams) do
        if istable(job) and job.category == C.JobCategory then
            radioTeams[idx] = true
        end
    end

    if C.ExtraTeamCommands[1] then
        local want = {}
        for _, cmd in ipairs(C.ExtraTeamCommands) do want[cmd] = true end
        for idx, job in pairs(teams) do
            if istable(job) and want[job.command] then radioTeams[idx] = true end
        end
    end

    return radioTeams
end

function MutinyRadio.IsRadioTeam(idx)
    if not radioTeams or not next(radioTeams) then MutinyRadio.BuildTeams() end
    return radioTeams[idx] == true
end

local function RealTeam(ply)
    local original = deceive and deceive.PLAYER and deceive.PLAYER.Team
    if original then return original(ply) end
    return (ply:Team())
end

function MutinyRadio.TeamHasRadio(idx)
    if MutinyRadio.IsRadioTeam(idx) then return true end
    if GAMEMODE and GAMEMODE.CivilProtection and GAMEMODE.CivilProtection[idx] then return true end
    return false
end

function MutinyRadio.PlayerHasRadio(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    return MutinyRadio.TeamHasRadio(RealTeam(ply))
end

function MutinyRadio.GangChannel(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end

    local gangID = ply.GetGangID and ply:GetGangID() or 0
    if gangID and gangID > 0 then return "g" .. gangID end

    local partyID = ply.GetPartyID and ply:GetPartyID()
    if partyID then return "p" .. partyID end

    return nil
end

function MutinyRadio.PlayerHasGangRadio(ply)
    return MutinyRadio.GangChannel(ply) ~= nil
end

MutinyRadio.CH_GOV = 0
MutinyRadio.CH_GANG = 1

hook.Add("postLoadCustomDarkRPItems", "MutinyRadio.BuildTeams", function()
    MutinyRadio.BuildTeams()
end)

hook.Add("DarkRPFinishedLoading", "MutinyRadio.BuildTeamsLate", function()
    timer.Simple(0, MutinyRadio.BuildTeams)
end)

