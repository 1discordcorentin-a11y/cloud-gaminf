-- oink.industries
-- lua source: addons/mutiny/lua/zclib/util/cl_bluemasks.lua
if SERVER then return end

BMASKS = {}
BMASKS.Materials = {}
BMASKS.Masks = {}

BMASKS.MaskMaterial = CreateMaterial("!bluemask", "UnlitGeneric", {
	[ "$translucent" ] = 1,
	[ "$vertexalpha" ] = 1,
	[ "$alpha" ] = 1
})

BMASKS.CreateMask = function(maskName, maskPath, maskProperties)
	local mask = {}

	mask.name = maskName

	if BMASKS.Materials[ maskPath ] == nil then
		BMASKS.Materials[ maskPath ] = Material(maskPath, maskProperties)
	end

	mask.material = BMASKS.Materials[ maskPath ]

	mask.renderTarget = GetRenderTargetEx("BMASKS:" .. maskName, ScrW(), ScrH(), RT_SIZE_FULL_FRAME_BUFFER, MATERIAL_RT_DEPTH_NONE, 2, CREATERENDERTARGETFLAGS_UNFILTERABLE_OK, IMAGE_FORMAT_RGBA8888)
	BMASKS.Masks[ maskName ] = mask

	return maskName
end

BMASKS.BeginMask = function(maskName)

	if BMASKS.Masks[ maskName ] == nil then
		print("Cannot begin a mask without creating it first!")

		return false
	end

	BMASKS.Masks[ maskName ].previousRenderTarget = render.GetRenderTarget()

	render.PushRenderTarget(BMASKS.Masks[ maskName ].renderTarget)
	render.OverrideAlphaWriteEnable(true, true)
	render.Clear(0, 0, 0, 0)
end

local CachedOpacities = {}
BMASKS.EndMask = function(maskName, x, y, sizex, sizey, opacity, rotation, dontDraw , MakeTile)
	dontDraw = dontDraw or false
	rotation = rotation or 0
	opacity = opacity or 255

	render.OverrideBlend(true, BLEND_ZERO, BLEND_SRC_ALPHA, BLENDFUNC_ADD, BLEND_DST_ALPHA, BLEND_ZERO, BLENDFUNC_ADD)

	if CachedOpacities[ opacity ] == nil then CachedOpacities[ opacity ] = Color(255, 255, 255, opacity) end

	surface.SetDrawColor(CachedOpacities[ opacity ])
	surface.SetMaterial(BMASKS.Masks[ maskName ].material)

	if MakeTile then
		local u0, v0 = 0 + x, 0 + y
		local u1, v1 = 1 + x, 1 + y
		surface.DrawTexturedRectUV(0, 0, sizex, sizex, u0, v0, u1, v1)
	else
		if rotation == nil or rotation == 0 then
			surface.DrawTexturedRect(x, y, sizex, sizey)
		else
			surface.DrawTexturedRectRotated(x, y, sizex, sizey, rotation)
		end
	end

	render.OverrideBlend( false )

	render.OverrideAlphaWriteEnable(false)
	render.PopRenderTarget()

	BMASKS.MaskMaterial:SetTexture('$basetexture', BMASKS.Masks[ maskName ].renderTarget)

	draw.NoTexture()

	if not dontDraw then

		surface.SetDrawColor(color_white)
		surface.SetMaterial(BMASKS.MaskMaterial)
		render.SetMaterial(BMASKS.MaskMaterial)
		render.DrawScreenQuad()
	end

	return BMASKS.Masks[ maskName ].renderTarget
end

BMASKS.CreateMask("zclib_Circle", "materials/zerochain/zerolib/mask/mask_circle.png", "smooth")
BMASKS.CreateMask("zclib_gradient_topdown", "materials/zerochain/zerolib/mask/gradient_topdown.png", "smooth")
BMASKS.CreateMask("zclib_gradient_topdown_border", "materials/zerochain/zerolib/mask/gradient_topdown_border.png", "smooth")
BMASKS.CreateMask("zclib_radial_invert_glow", "materials/zerochain/zerolib/mask/radial_invert_glow.png", "smooth")
BMASKS.CreateMask("radial_shadow", "materials/zerochain/zerolib/mask/radial_shadow.png", "smooth")

