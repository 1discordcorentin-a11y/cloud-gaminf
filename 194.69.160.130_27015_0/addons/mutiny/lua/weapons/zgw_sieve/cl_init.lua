-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zgw_sieve/cl_init.lua
include("shared.lua")

function SWEP:Initialize()
	if not zgw then return end
	zgw.Sieve.Initialize(self)
end

function SWEP:SecondaryAttack()
	if not zgw then return end
	zgw.Sieve.Secondary(self)
end

function SWEP:PrimaryAttack()
	if not zgw then return end
	zgw.Sieve.Primary(self)
end

function SWEP:Deploy()
	if not zgw then return end
	zgw.Sieve.Deploy(self)
end

function SWEP:Holster(swep)
	if not zgw then return end
	zgw.Sieve.Holster(self)
end

function SWEP:Reload()
	if not zgw then return end
	zgw.Sieve.Reload(self)
end

function SWEP:DrawHUD()
	if not zgw then return end
	zgw.Sieve.DrawHUD(self)
end

function SWEP:Think()
	if not zgw then return end
	zgw.Sieve.Think(self)
end

function SWEP:PostDrawViewModel(vm, weapon, ply)
	if not zgw then return end
	zgw.Sieve.PostDrawViewModel(vm, weapon, ply)
end

