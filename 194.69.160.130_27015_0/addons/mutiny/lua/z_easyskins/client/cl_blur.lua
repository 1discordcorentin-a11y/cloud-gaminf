-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/client/cl_blur.lua
local scrW,scrH = ScrW(),ScrH()

local SetDrawColor = surface.SetDrawColor
local SetMaterial = surface.SetMaterial
local DrawTexturedRect = surface.DrawTexturedRect
local DrawRect = surface.DrawRect
local UpdateScreenEffectTexture = render.UpdateScreenEffectTexture

local blurMats = {}
local a,d = 3,6

local function CreateBlurMats()
	for i=1, d do
		blurMats[i] = Material("pp/blurscreen")
		blurMats[i]:SetFloat( "$blur", (i / d ) * ( a ) )
		blurMats[i]:Recompute()
	end
end

CL_EASYSKINS.DrawBlur = function( panel )

	local x, y = panel:LocalToScreen(0, 0)
	local wide,tall = panel:GetWide(),panel:GetTall()

	if #blurMats == 0 or blurMats[1]:GetInt("$blur") > 3 then
		CreateBlurMats()
	end

	SetDrawColor( color_white )

	for i = 1, d do

		SetMaterial( blurMats[i] )

		UpdateScreenEffectTexture()
		DrawTexturedRect( x * -1, y * -1, scrW, scrH )
	end

	SetDrawColor( 0, 0, 0, 180 )
	DrawRect( 0, 0, wide, tall )

end

