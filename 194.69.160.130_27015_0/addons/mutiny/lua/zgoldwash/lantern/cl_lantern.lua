-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/lantern/cl_lantern.lua

if SERVER then return end
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zgw = zgw or {}
zgw.Lantern = zgw.Lantern or {}

zgw.Lanterns = zgw.Lanterns or {}

net.Receive("zgw_Lantern_FlyAway", function(len)
    local ent = net.ReadEntity()

    if IsValid(ent) then

        ent:EmitSound("zgw_unfold")

        zclib.Animation.Play(ent,"unfold", 0.25)

        local a_effect = CreateParticleSystem( ent,"zgw_fire",PATTACH_POINT_FOLLOW, 1,Vector( 0, 0, 0 ) )
        ent.IsBurning = true

        ent:SetSkin(1)

        timer.Simple(3,function()
            if IsValid(ent) and ent.GetGold then

                ent:DrawShadow(false)
                ent:SetBodygroup(1,1)

                table.insert(zgw.Lanterns,{
                    ent = ent,
                    gold = ent:GetGold(),
                    speed = math.Rand(0.9,1.1),
                    pos = EntGetPos(ent),
                    time = CurTime(),
                    ang = EntGetAngles(ent),
                    effect = a_effect
                })
            end
        end)
    end
end)

zclib.Hook.Add("Think", "Lantern", function()
    for k, v in pairs(zgw.Lanterns) do
        if v == nil then continue end

        if not IsValid(v.ent) then
            if v.effect && IsValid(v.effect) then
                v.effect:StopEmissionAndDestroyImmediately()
                v.effect = nil
            end

            if v.gold and v.gold > 0 and v.lastpos then
                zclib.Effect.ParticleEffect("zgw_sell", v.lastpos, Angle(0, 0, 0), Entity(1))
                sound.Play("zgw/zgw_cash01.wav", v.lastpos, 75, 100, 1)
            end
            zgw.Lanterns[k] = nil
            continue
        end

        local t = CurTime() - v.time
        t = (1 / zgw.config.Lantern.Time) * t
        t = math.Clamp(t,0,1)

        local fade = math.Clamp((1 / 0.2) * t,0,1)

        local pos = LerpVector(t,v.pos,v.pos + Vector(0,0,((200 * v.speed) / 10) * zgw.config.Lantern.Time))
        local left = 100 * math.sin(v.ent:EntIndex() + CurTime() * 0.5) * fade
        local forward = 100 * math.cos(v.ent:EntIndex() + CurTime() * 0.5) * fade

        local lastpos = Vector(pos.x + left,pos.y + forward,pos.z)
        v.lastpos = lastpos
        v.ent:SetRenderOrigin(lastpos)

        local swenkRot = (6 * math.sin(v.ent:EntIndex() + CurTime() * 2)) * fade
        v.rot = (v.rot or 0) + 0.1
        v.ent:SetRenderAngles(Angle(v.ang.p + swenkRot, v.ang.y + v.rot, v.ang.r + swenkRot))
    end
end)

function zgw.Lantern.Initialize(Lantern)
    Lantern.IsBurning = false
end

function zgw.Lantern.Draw(Lantern)
    if zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(Lantern), 1000) then
        if Lantern.IsBurning then
            local dlight01 = DynamicLight(Lantern:EntIndex())

            if dlight01 then
                local col = zgw.default_colors["lantern_light"]
                dlight01.pos = EntGetPos(Lantern) + Vector(0, 0, 5)
                dlight01.r = col.r
                dlight01.g = col.g
                dlight01.b = col.b
                dlight01.brightness = 1
                dlight01.Decay = 1000
                dlight01.Size = 256
                dlight01.DieTime = CurTime() + 1
            end
        else
            if zclib.Convar.Get("zclib_cl_drawui") == 1 then
                cam.Start3D2D(Lantern:LocalToWorld(Vector(0, 0, 2)), Lantern:LocalToWorldAngles(Angle(0, 0, 0)), 0.1)
            		surface.SetDrawColor(zgw.default_colors["white01"])
            		surface.SetMaterial(zgw.default_materials["circle"])
            		surface.DrawTexturedRect(-100, -100, 200, 200)

            		draw.SimpleText("[E]", zclib.GetFont("zgw_font01"), 0, 0, zgw.default_colors["white01"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            	cam.End3D2D()
            end
        end
    end
end

