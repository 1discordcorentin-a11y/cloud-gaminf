-- oink.industries
-- lua source: addons/mutiny/lua/entities/mty_br_nextbot/shared.lua
ENT.Base = "base_nextbot"
ENT.Type = "nextbot"
ENT.PrintName = "Backrooms Nextbot"
ENT.Author = "MUTINY"
ENT.Spawnable = false
ENT.AdminOnly = true
ENT.PhysgunDisabled = true
ENT.AutomaticFrameAdvance = false
ENT.Persona = "frank"

function ENT:SetupDataTables()
	self:NetworkVar("Bool", 0, "Chasing")
end

function ENT:GetPersonaConfig()
	local cfg = MutinyBackrooms and MutinyBackrooms.Config and MutinyBackrooms.Config.Personas
	return cfg and cfg[self.Persona] or nil
end

