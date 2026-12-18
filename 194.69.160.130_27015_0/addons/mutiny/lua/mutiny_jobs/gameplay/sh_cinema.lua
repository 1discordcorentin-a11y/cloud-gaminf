-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/gameplay/sh_cinema.lua
MTYCinemaControl = MTYCinemaControl or {}

local SCREEN_NW = "MTYCinemaScreen"
local CINEMA_JOB_NAME = "Cinema Owner"

local function isCinemaJob(ply)
	if not (IsValid(ply) and ply:IsPlayer()) then return false end
	if TEAM_CINEMA and ply:Team() == TEAM_CINEMA then return true end
	return team.GetName(ply:Team()) == CINEMA_JOB_NAME
end

local function mediaPlayerEntity(mp)
	if not mp then return nil end

	local ent
	if isfunction(mp.GetEntity) then
		ent = mp:GetEntity()
	end

	if not IsValid(ent) then
		ent = mp.Entity
	end

	return IsValid(ent) and ent or nil
end

MTYCinemaControl.IsCinemaJob = isCinemaJob
MTYCinemaControl.ScreenNW = SCREEN_NW

hook.Add("MediaPlayerIsPlayerPrivileged", "MTYCinemaControl", function(mp, ply)
	local ent = mediaPlayerEntity(mp)
	if not IsValid(ent) then return end

	if ent:GetNW2Bool(SCREEN_NW, false) and isCinemaJob(ply) then
		return true
	end
end)

