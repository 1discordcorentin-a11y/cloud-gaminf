-- oink.industries
-- lua source: addons/mutiny/lua/entities/ldt_boombox/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.AutomaticFrameAdvance = true
ENT.Model = "models/ldt_radio/radio/boombox.mdl"
ENT.Spawnable = true
ENT.AdminSpawnable = false
ENT.PrintName = "Boombox"
ENT.Category = "Radio"
ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

function ENT:SetupDataTables()
    self:NetworkVar( "Entity", 0, "RadioOwner" )
    self:NetworkVar( "String", 1, "RadioInfoURL" )
    self:NetworkVar( "String", 2, "RadioInfoCountry" )
    self:NetworkVar( "Int", 0, "RadioInfoRadioIndex" )
    self:NetworkVar( "Float", 0, "RadioInfoVolume" )

    if CLIENT then
        self:NetworkVarNotify("RadioInfoURL", self.RadioURLChanged)
		self:NetworkVarNotify( "RadioInfoVolume", self.RadioVolumeChanged )
	end
end
