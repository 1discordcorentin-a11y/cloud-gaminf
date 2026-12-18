-- oink.industries
-- lua source: addons/mutiny/lua/weapons/zgw_shovel/cl_init.lua
include("shared.lua")
function SWEP:Initialize()
	if not zgw then return end
	zgw.Shovel.Initialize(self)
end

function SWEP:SecondaryAttack()
	if not zgw then return end
	zgw.Shovel.Secondary(self)
end

function SWEP:PrimaryAttack()
	if not zgw then return end
	zgw.Shovel.Primary(self)
end

function SWEP:Deploy()
	if not zgw then return end
	zgw.Shovel.Deploy(self)
end

function SWEP:Holster(swep)
	if not zgw then return end
	zgw.Shovel.Holster(self)
end

function SWEP:Reload()
	if not zgw then return end
	zgw.Shovel.Reload(self)
end

function SWEP:DrawHUD()
	if not zgw then return end
	zgw.Shovel.DrawHUD(self)
end

function SWEP:Think()
	if not zgw then return end
	zgw.Shovel.Think(self)
end

