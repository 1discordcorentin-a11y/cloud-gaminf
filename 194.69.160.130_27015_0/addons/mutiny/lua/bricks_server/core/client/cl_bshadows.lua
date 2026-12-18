-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/core/client/cl_bshadows.lua
local function createShadows()
    BRICKS_SERVER.BSHADOWS = {}

    BRICKS_SERVER.BSHADOWS.RenderTarget = GetRenderTarget("bshadows_original_" .. ScrW(), ScrW(), ScrH())

    BRICKS_SERVER.BSHADOWS.RenderTarget2 = GetRenderTarget("bshadows_shadow_" .. ScrW(),  ScrW(), ScrH())

    BRICKS_SERVER.BSHADOWS.ShadowMaterial = CreateMaterial("bshadows_" .. ScrW(),"UnlitGeneric",{
        ["$translucent"] = 1,
        ["$vertexalpha"] = 1,
        ["alpha"] = 1
    })

    BRICKS_SERVER.BSHADOWS.ShadowMaterialGrayscale = CreateMaterial("bshadows_grayscale_" .. ScrW(),"UnlitGeneric",{
        ["$translucent"] = 1,
        ["$vertexalpha"] = 1,
        ["$alpha"] = 1,
        ["$color"] = "0 0 0",
        ["$color2"] = "0 0 0"
    })

    BRICKS_SERVER.BSHADOWS.BeginShadow = function( AreaX, AreaY, AreaEndX, AreaEndY )

        render.PushRenderTarget(BRICKS_SERVER.BSHADOWS.RenderTarget)

        render.OverrideAlphaWriteEnable(true, true)
        render.Clear(0,0,0,0)
        render.OverrideAlphaWriteEnable(false, false)

        if( AreaX and AreaY and AreaEndX and AreaEndY ) then
            render.SetScissorRect( AreaX, AreaY, AreaEndX, AreaEndY, true )
        end

        cam.Start2D()

    end

    BRICKS_SERVER.BSHADOWS.EndShadow = function(intensity, spread, blur, opacity, direction, distance, _shadowOnly)

        opacity = opacity or 255
        direction = direction or 0
        distance = distance or 0
        _shadowOnly = _shadowOnly or false

        render.CopyRenderTargetToTexture(BRICKS_SERVER.BSHADOWS.RenderTarget2)

        if blur > 0 then
            render.OverrideAlphaWriteEnable(true, true)
            render.BlurRenderTarget(BRICKS_SERVER.BSHADOWS.RenderTarget2, spread, spread, blur)
            render.OverrideAlphaWriteEnable(false, false)
        end

        render.PopRenderTarget()

        BRICKS_SERVER.BSHADOWS.ShadowMaterial:SetTexture('$basetexture', BRICKS_SERVER.BSHADOWS.RenderTarget)

        BRICKS_SERVER.BSHADOWS.ShadowMaterialGrayscale:SetTexture('$basetexture', BRICKS_SERVER.BSHADOWS.RenderTarget2)

        local xOffset = math.sin(math.rad(direction)) * distance
        local yOffset = math.cos(math.rad(direction)) * distance

        BRICKS_SERVER.BSHADOWS.ShadowMaterialGrayscale:SetFloat("$alpha", opacity/255)
        render.SetMaterial(BRICKS_SERVER.BSHADOWS.ShadowMaterialGrayscale)
        for i = 1 , math.ceil(intensity) do
            render.DrawScreenQuadEx(xOffset, yOffset, ScrW(), ScrH())
        end

        if not _shadowOnly then

            BRICKS_SERVER.BSHADOWS.ShadowMaterial:SetTexture('$basetexture', BRICKS_SERVER.BSHADOWS.RenderTarget)
            render.SetMaterial(BRICKS_SERVER.BSHADOWS.ShadowMaterial)
            render.DrawScreenQuad()
        end

        cam.End2D()

        render.SetScissorRect( 0, 0, 0, 0, false )
    end

    BRICKS_SERVER.BSHADOWS.DrawShadowTexture = function(texture, intensity, spread, blur, opacity, direction, distance, shadowOnly)

        opacity = opacity or 255
        direction = direction or 0
        distance = distance or 0
        shadowOnly = shadowOnly or false

        render.CopyTexture(texture, BRICKS_SERVER.BSHADOWS.RenderTarget2)

        if blur > 0 then
            render.PushRenderTarget(BRICKS_SERVER.BSHADOWS.RenderTarget2)
            render.OverrideAlphaWriteEnable(true, true)
            render.BlurRenderTarget(BRICKS_SERVER.BSHADOWS.RenderTarget2, spread, spread, blur)
            render.OverrideAlphaWriteEnable(false, false)
            render.PopRenderTarget()
        end

        BRICKS_SERVER.BSHADOWS.ShadowMaterialGrayscale:SetTexture('$basetexture', BRICKS_SERVER.BSHADOWS.RenderTarget2)

        local xOffset = math.sin(math.rad(direction)) * distance
        local yOffset = math.cos(math.rad(direction)) * distance

        BRICKS_SERVER.BSHADOWS.ShadowMaterialGrayscale:SetFloat("$alpha", opacity/255)
        render.SetMaterial(BRICKS_SERVER.BSHADOWS.ShadowMaterialGrayscale)
        for i = 1 , math.ceil(intensity) do
            render.DrawScreenQuadEx(xOffset, yOffset, ScrW(), ScrH())
        end
        if not shadowOnly then

            BRICKS_SERVER.BSHADOWS.ShadowMaterial:SetTexture('$basetexture', texture)
            render.SetMaterial(BRICKS_SERVER.BSHADOWS.ShadowMaterial)
            render.DrawScreenQuad()
        end
    end
end
createShadows()

hook.Add( "OnScreenSizeChanged", "BRS.OnScreenSizeChanged.Shadows", createShadows )
