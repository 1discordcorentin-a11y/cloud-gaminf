-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/goldwasher/cl_goldwasher.lua
if SERVER then return end
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zgw = zgw or {}
zgw.GoldWasher = zgw.GoldWasher or {}
zgw.GoldWasher_Notifys = zgw.GoldWasher_Notifys or {}

net.Receive("zgw_GoldWasher_Notify", function(len)
    local pos = net.ReadVector()
    local amount = net.ReadInt(16)

    if pos and amount and zclib.util.InDistance(pos, EntGetPos(LocalPlayer()), 300) then
        zgw.GoldWasher.AddNotify(pos, amount)
    end
end)

function zgw.GoldWasher.AddNotify(Pos, amount)
    table.insert(zgw.GoldWasher_Notifys, {
        pos = Pos,
        time = CurTime(),
        amount = amount
    })
end

zclib.Hook.Add("HUDPaint", "GoldWasher", function()
    for k, v in pairs(zgw.GoldWasher_Notifys) do
        if v == nil then continue end

        if (v.time + 1) < CurTime() then
            zgw.GoldWasher_Notifys[k] = nil
            continue
        end

        local t = 1 - math.Clamp((v.time + 1) - CurTime(), 0, 1)
        t = math.EaseInOut(t, 0.1, 0.5)
        local p = v.pos + Vector(0, 0, 15 * t)
        p = p:ToScreen()
        draw.SimpleText("+ " .. v.amount, zclib.GetFont("zclib_font_big"), p.x, p.y, Color(zgw.default_colors["gold"].r, zgw.default_colors["gold"].g, zgw.default_colors["gold"].b, 255 * (1 - t)), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end)

function zgw.GoldWasher.Initialize(GoldWasher)
    GoldWasher.Effects = {}
    GoldWasher.PosePosition = 0
end

function zgw.GoldWasher.EffectLogic(GoldWasher, UniqueID, EffectID, AttachID, Create)
    if Create then
        if GoldWasher.Effects[UniqueID] == nil then
            GoldWasher.Effects[UniqueID] = CreateParticleSystem(GoldWasher, EffectID, PATTACH_POINT_FOLLOW, AttachID, Vector(0, 0, 0))
        end
    else
        if GoldWasher.Effects[UniqueID] then
            GoldWasher.Effects[UniqueID]:StopEmission(false, false, false)
            GoldWasher.Effects[UniqueID] = nil
        end
    end
end

function zgw.GoldWasher.OnThink(GoldWasher)
    zclib.util.LoopedSound(GoldWasher, "zgw_water_looped", GoldWasher:GetHasWater())
    zclib.util.LoopedSound(GoldWasher, "zgw_pump_looped", GoldWasher:GetHasWater())

    if zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(GoldWasher), 3000) then
        zgw.GoldWasher.UpdateLever(GoldWasher)

        if GoldWasher.Effects == nil then
            GoldWasher.Effects = {}
        end

        zgw.GoldWasher.EffectLogic(GoldWasher, "Effect01", "zgw_watersource", 1, GoldWasher:GetHasWater())
        zgw.GoldWasher.EffectLogic(GoldWasher, "Effect02", "zgw_waterflow01", 2, GoldWasher:GetHasWater())
        zgw.GoldWasher.EffectLogic(GoldWasher, "Effect03", "zgw_waterflow02", 3, GoldWasher:GetHasWater())
        zgw.GoldWasher.EffectLogic(GoldWasher, "Effect04", "zgw_waterflow03_long", 4, GoldWasher:GetHasExtension() == true and GoldWasher:GetHasWater() and GoldWasher:GetDirt() <= 0)
        zgw.GoldWasher.EffectLogic(GoldWasher, "Effect05", "zgw_waterflow03_dirty_long", 4, GoldWasher:GetHasExtension() == true and GoldWasher:GetHasWater() and GoldWasher:GetDirt() > 0)
        zgw.GoldWasher.EffectLogic(GoldWasher, "Effect06", "zgw_waterflow03", 4, GoldWasher:GetHasExtension() == false and GoldWasher:GetHasWater() and GoldWasher:GetDirt() <= 0)
        zgw.GoldWasher.EffectLogic(GoldWasher, "Effect07", "zgw_waterflow03_dirty", 4, GoldWasher:GetHasExtension() == false and GoldWasher:GetHasWater() and GoldWasher:GetDirt() > 0)
    else
        if GoldWasher.Effects then
            for k, v in pairs(GoldWasher.Effects) do
                if GoldWasher.Effects[k] then
                    GoldWasher.Effects[k]:StopEmissionAndDestroyImmediately()
                end
            end

            GoldWasher.Effects = nil
        end
    end
end

function zgw.GoldWasher.UpdateLever(GoldWasher)
    local TargetPos = 0.0

    if (GoldWasher:GetHasWater()) then
        TargetPos = 1.0
    end

    GoldWasher.PosePosition = math.Approach(GoldWasher.PosePosition or 0, TargetPos, FrameTime() * 5.0)
    GoldWasher:SetPoseParameter("switch", GoldWasher.PosePosition)
    GoldWasher:InvalidateBoneCache()
end

function zgw.GoldWasher.Draw(GoldWasher)
    if zclib.Convar.Get("zclib_cl_drawui") == 1 and zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(GoldWasher), 300) then

        cam.Start3D2D(GoldWasher:LocalToWorld(Vector(24.5, -13, 20)), GoldWasher:LocalToWorldAngles(Angle(0, 0, 90)), 0.1)

            if GoldWasher:OnWaterButton(LocalPlayer()) then
                surface.SetDrawColor(zgw.default_colors["orange01"])
            else
                surface.SetDrawColor(zgw.default_colors["white03"])
            end

            surface.SetMaterial(zgw.default_materials["circle"])
            surface.DrawTexturedRect(-30, -30, 60, 60)
        cam.End3D2D()

        cam.Start3D2D(GoldWasher:LocalToWorld(Vector(-9, 0, 50)), GoldWasher:LocalToWorldAngles(Angle(0, -90, 90)), 0.1)

            if GoldWasher:OnUpgradeButton(LocalPlayer()) then
                draw.RoundedBox(10, -70, -25, 140, 50, zgw.default_colors["orange01"])
            else
                draw.RoundedBox(10, -70, -25, 140, 50, zgw.default_colors["black04"])
            end

            draw.SimpleText(zgw.config.Language["UPGRADE"], zclib.GetFont("zclib_world_font_small"), 0, 0, zgw.default_colors["white01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        cam.End3D2D()

        cam.Start3D2D(GoldWasher:LocalToWorld(Vector(-9, 0, 60)), GoldWasher:LocalToWorldAngles(Angle(0, 90, 90)), 0.1)
            local dirt = GoldWasher:GetDirt()
            local barW = (160 / GoldWasher:GetMaxDirt()) * dirt
            barW = math.Clamp(barW,0,160)
            draw.RoundedBox(4, -80, -15, 160, 30, zgw.default_colors["black04"])
            draw.RoundedBox(4, -80, -15, barW, 30, zgw.default_colors["dirt"])
            draw.SimpleText(dirt .. zgw.config.UoM, zclib.GetFont("zclib_world_font_small"), 0, 0, zgw.default_colors["white01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        cam.End3D2D()
    end
end

function zgw.GoldWasher.OnRemove(GoldWasher)
    GoldWasher:StopSound("zgw_water_looped")
    GoldWasher:StopSound("zgw_pump_looped")

    if GoldWasher.Effects then
        for k, v in pairs(GoldWasher.Effects) do
            if GoldWasher.Effects[k] then
                GoldWasher.Effects[k]:StopEmissionAndDestroyImmediately()
            end
        end

        GoldWasher.Effects = nil
    end
end

