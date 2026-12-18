-- oink.industries
-- lua source: addons/mutiny/lua/zclib/util/cl_masks.lua
if SERVER then return end

zclib.BMASKS = zclib.BMASKS or {}
zclib.BMASKS.Materials = zclib.BMASKS.Materials or {}
zclib.BMASKS.Masks = zclib.BMASKS.Masks or {}

zclib.BMASKS.MaskMaterial = CreateMaterial("!bluemask", "UnlitGeneric", {
	[ "$translucent" ] = 1,
	[ "$vertexalpha" ] = 1,
	[ "$alpha" ] = 1
})

zclib.BMASKS.CreateMask = function(maskName, maskPath, maskProperties)
	local mask = {}

	mask.name = maskName

	if zclib.BMASKS.Materials[ maskPath ] == nil then
		zclib.BMASKS.Materials[ maskPath ] = Material(maskPath, maskProperties)
	end

	mask.material = zclib.BMASKS.Materials[ maskPath ]

	mask.renderTarget = GetRenderTargetEx("zclib.BMASKS:" .. maskName, ScrW(), ScrH(), RT_SIZE_FULL_FRAME_BUFFER, MATERIAL_RT_DEPTH_NONE, 2, CREATERENDERTARGETFLAGS_UNFILTERABLE_OK, IMAGE_FORMAT_RGBA8888)
	zclib.BMASKS.Masks[ maskName ] = mask

	return maskName
end

zclib.BMASKS.BeginMask = function(maskName)

	if zclib.BMASKS.Masks[ maskName ] == nil then
		print("Cannot begin a mask without creating it first!")

		return false
	end

	zclib.BMASKS.Masks[ maskName ].previousRenderTarget = render.GetRenderTarget()

	render.PushRenderTarget(zclib.BMASKS.Masks[ maskName ].renderTarget)
	render.OverrideAlphaWriteEnable(true, true)
	render.Clear(0, 0, 0, 0)
end

local CachedOpacities = {}
zclib.BMASKS.EndMask = function(maskName, x, y, sizex, sizey, opacity, rotation, dontDraw , MakeTile)
	dontDraw = dontDraw or false

	opacity = opacity or 255

	render.OverrideBlend(true, BLEND_ZERO, BLEND_SRC_ALPHA, BLENDFUNC_ADD, BLEND_DST_ALPHA, BLEND_ZERO, BLENDFUNC_ADD)

	if CachedOpacities[ opacity ] == nil then CachedOpacities[ opacity ] = Color(255, 255, 255, opacity) end

	surface.SetDrawColor(CachedOpacities[ opacity ])
	surface.SetMaterial(zclib.BMASKS.Masks[ maskName ].material)

	if MakeTile then
		local u0, v0 = 0 + x, 0 + y
		local u1, v1 = 1 + x, 1 + y
		surface.DrawTexturedRectUV(0, 0, sizex, sizex, u0, v0, u1, v1)
	else
		if rotation == nil then
			surface.DrawTexturedRect(x, y , sizex, sizey)
		else
			surface.DrawTexturedRectRotated(x, y, sizex, sizey, rotation)
		end
	end

	render.OverrideBlend( false )

	render.OverrideAlphaWriteEnable(false)
	render.PopRenderTarget()

	zclib.BMASKS.MaskMaterial:SetTexture('$basetexture', zclib.BMASKS.Masks[ maskName ].renderTarget)

	draw.NoTexture()

	if not dontDraw then

		surface.SetDrawColor(color_white)
		surface.SetMaterial(zclib.BMASKS.MaskMaterial)
		render.SetMaterial(zclib.BMASKS.MaskMaterial)
		render.DrawScreenQuad()
	end

	return zclib.BMASKS.Masks[ maskName ].renderTarget
end

zclib.BMASKS.CreateMask("zclib_Circle", "materials/zerochain/zerolib/mask/mask_circle.png", "smooth")
zclib.BMASKS.CreateMask("zclib_gradient_topdown", "materials/zerochain/zerolib/mask/gradient_topdown.png", "smooth")
zclib.BMASKS.CreateMask("zclib_gradient_topdown_border", "materials/zerochain/zerolib/mask/gradient_topdown_border.png", "smooth")
zclib.BMASKS.CreateMask("zclib_radial_invert_glow", "materials/zerochain/zerolib/mask/radial_invert_glow.png", "smooth")
zclib.BMASKS.CreateMask("radial_shadow", "materials/zerochain/zerolib/mask/radial_shadow.png", "smooth")

