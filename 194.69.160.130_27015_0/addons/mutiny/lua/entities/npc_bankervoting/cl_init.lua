-- oink.industries
-- lua source: addons/mutiny/lua/entities/npc_bankervoting/cl_init.lua
include("shared.lua")

local icon = Material("icons/titlestore.png", "smooth mips")

function ENT:Initialize()
	self.AutomaticFrameAdvance = true
end

function ENT:Think()
	local race = VOTING.RaceByID(self.VotingRace)
	local seq = race and self:LookupSequence(race.npcSequence) or -1
	if seq >= 0 and self:GetSequence() ~= seq then self:ResetSequence(seq) end
end

function ENT:Draw()
	self:DrawModel()

	if not UnifiedNPCOverhead then return end

	local race = VOTING.RaceByID(self.VotingRace)
	UnifiedNPCOverhead.DrawOverhead(self, race and race.npcName or "Election NPC", MutinyNPCIcons.Get("npc_bankvote", icon))
end

