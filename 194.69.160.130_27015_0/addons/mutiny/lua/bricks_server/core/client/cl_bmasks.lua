-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/core/client/cl_bmasks.lua
if( not BRICKS_SERVER.BMASKS ) then
    BRICKS_SERVER.BMASKS = {}

    BRICKS_SERVER.BMASKS.Materials = {}
    BRICKS_SERVER.BMASKS.Masks = {}

    BRICKS_SERVER.BMASKS.MaskMaterial = CreateMaterial("!bluemask","UnlitGeneric",{
        ["$translucent"] = 1,
        ["$vertexalpha"] = 1,
        ["$alpha"] = 1,
    })

    BRICKS_SERVER.BMASKS.CreateMask = function(maskName, maskPath, maskProperties)
        local mask = {}

        mask.name = maskName

        if BRICKS_SERVER.BMASKS.Materials[maskPath] == nil then
            BRICKS_SERVER.BMASKS.Materials[maskPath] = Material(maskPath, maskProperties)
        end

        mask.material = BRICKS_SERVER.BMASKS.Materials[maskPath]

        mask.renderTarget = GetRenderTargetEx("BRICKS_SERVER.BMASKS:"..maskName, ScrW(), ScrH(), RT_SIZE_FULL_FRAME_BUFFER, MATERIAL_RT_DEPTH_NONE, 2, CREATERENDERTARGETFLAGS_UNFILTERABLE_OK, IMAGE_FORMAT_RGBA8888)

        BRICKS_SERVER.BMASKS.Masks[maskName] = mask

        return maskName
    end

    BRICKS_SERVER.BMASKS.BeginMask = function(maskName)

        if BRICKS_SERVER.BMASKS.Masks[maskName] == nil then
            print("Cannot begin a mask without creating it first!")
            return false
        end

        BRICKS_SERVER.BMASKS.Masks[maskName].previousRenderTarget = render.GetRenderTarget()

        render.PushRenderTarget(BRICKS_SERVER.BMASKS.Masks[maskName].renderTarget)
        render.OverrideAlphaWriteEnable( true, true )
        render.Clear( 0, 0, 0, 0 )
    end

    BRICKS_SERVER.BMASKS.EndMask = function(maskName, x, y, sizex, sizey, opacity, rotation, dontDraw)

        dontDraw = dontDraw or false
        rotation = rotation or 0
        opacity = opacity or 255

        render.OverrideBlendFunc( true, BLEND_ZERO, BLEND_SRC_ALPHA, BLEND_DST_ALPHA, BLEND_ZERO )
        surface.SetDrawColor(255,255,255,opacity)
        surface.SetMaterial(BRICKS_SERVER.BMASKS.Masks[maskName].material)
        if rotation == nil or rotation == 0 then
            surface.DrawTexturedRect(x, y, sizex, sizey)
        else
            surface.DrawTexturedRectRotated(x, y, sizex, sizey, rotation)
        end
        render.OverrideBlendFunc(false)
        render.OverrideAlphaWriteEnable( false )
        render.PopRenderTarget()

        BRICKS_SERVER.BMASKS.MaskMaterial:SetTexture('$basetexture', BRICKS_SERVER.BMASKS.Masks[maskName].renderTarget)

        draw.NoTexture()

        if not dontDraw then

            surface.SetDrawColor(255,255,255,255)
            surface.SetMaterial(BRICKS_SERVER.BMASKS.MaskMaterial)
            render.SetMaterial(BRICKS_SERVER.BMASKS.MaskMaterial)
            render.DrawScreenQuad()
        end

        return BRICKS_SERVER.BMASKS.Masks[maskName].renderTarget
    end
end
