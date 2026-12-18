-- oink.industries
-- lua source: addons/mutiny/lua/autorun/fixes.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

hook.Add("PlayerSpawnedProp","removeBlackListedModel",function(ply,model,ent)
    if (tostring(ent:GetPhysicsObject()) == "[NULL PhysObject]") and SERVER then
        ent:Remove()
    end
end)

hook.Add("OnEntityCreated","deleteThePieceOfShitAdvDupeEntity",function(ent)
    if (ent:GetClass() == "gmod_contr_spawner") and SERVER then
        ent:Remove()
    end

    if (ent:GetClass() == "gmod_wire_keyboard") then
        for k,v in pairs(player.GetAll()) do
            if (v:IsSuperAdmin()) then
                timer.Simple(0,function()
                    v:PrintMessage(HUD_PRINTTALK, MutinyChat.Format("Props", "Ent physobj: " .. tostring(ent:GetPhysicsObject())))
                end)
            end
        end
    end
end)

local buttonList = {"models/maxofs2d/button_01.mdl","models/maxofs2d/button_02.mdl","models/maxofs2d/button_03.mdl","models/maxofs2d/button_04.mdl","models/maxofs2d/button_05.mdl","models/maxofs2d/button_06.mdl","models/maxofs2d/button_slider.mdl"}

hook.Add("CanTool","ToolExploitFix",function(ply,tr,tool)
    if tool == "button" then
        local model = ply:GetInfo("button_model")

        if not table.HasValue(buttonList,model) then
            ply:ConCommand("button_model models/maxofs2d/button_05.mdl")

            return false
        end
    end
end)

local function NoCDMOrCrush(ply,dmginfo)
    if dmginfo:GetAttacker():IsVehicle() or (dmginfo:GetAttacker():IsPlayer() and dmginfo:GetAttacker():InVehicle()) then return true end
    if dmginfo:IsDamageType(DMG_CRUSH) then return true end
end

hook.Add("EntityTakeDamage","StoppingCDM",NoCDMOrCrush)

local ipwarns = {}

hook.Add("CanTool","RestrictCarMaterialer",function(ply,tr,tool)
    if tool == "material" and IsValid(tr.Entity) and tr.Entity:GetClass() == "prop_vehicle_jeep" then return false end
end)

if SERVER then
    local function HardenedMaterialModifier(_, ent, data)
        if not IsValid(ent) then return end
        if not istable(data) then return end
        local mat = data.MaterialOverride or data[1]
        if not isstring(mat) or mat == "" then return end
        ent:SetMaterial(mat)
    end
    duplicator.RegisterEntityModifier("material", HardenedMaterialModifier)

    hook.Add("InitPostEntity", "HardenMaterialModifier", function()
        duplicator.RegisterEntityModifier("material", HardenedMaterialModifier)
    end)
end

hook.Add("OnPhysgunReload","physgunexploits_no_reload",function(phys,ply) return false end)

hook.Add("CanTool","physgunexploits_stoptool",function(ply,tr)
    if IsValid(tr.Entity) then
        if timer.Exists("PE_ResetCollision_" .. tr.Entity:EntIndex()) then
            ply:ChatPrint(MutinyChat.Format("Props", "Wait until the prop returns to normal."))

            return false
        end
    end
end)

function SpawnedProp(ply,model,ent)
    if string.lower(ent:GetMaterial()) == "pp/copy" then
        ent:Remove()
    end
end

hook.Add("PlayerSpawnedProp","playerSpawnedProp",SpawnedProp)

function MatCheck(pl, trace, toolmode)
    if not toolmode or toolmode:lower() ~= "material" then return end
    local wep = pl:GetActiveWeapon()
    if not IsValid(wep) or not wep.GetToolObject then return end
    local tool = wep:GetToolObject()
    if not tool or not tool.GetClientInfo then return end
    local override = tool:GetClientInfo("override")
    if override and string.lower(override) == "pp/copy" then return false end
end

hook.Add("CanTool", "MatCheck", MatCheck)

local entities = {
    ["nocollide"] = {
        ["prop_physics"] = true,
        ["prop_dynamic"] = true,
    },
}

local nocollide = {
    ["keypad"] = true,
}

hook.Add("CanTool","noNoCollide",function(ply,tr,tool)
    if istable(entities[tool]) then
        local ent = tr.Entity
        if not IsValid(ent) then return end
        local tab = entities[tool]

        if not tab[ent:GetClass()] then
            if SERVER then
                DarkRP.notify(ply,1,4,"You are not allowed to use " .. tool .. " on " .. ent:GetClass())
            end

            return false
        end
    end
end)

hook.Add("OnEntityCreated","noCollideEnti",function(ent)
    if not IsValid(ent) then return end
    if not nocollide[ent:GetClass()] then return end
    ent:SetCollisionGroup(20)

    local buttonList = {"models/maxofs2d/button_01.mdl","models/maxofs2d/button_02.mdl","models/maxofs2d/button_03.mdl","models/maxofs2d/button_04.mdl","models/maxofs2d/button_05.mdl","models/maxofs2d/button_06.mdl","models/maxofs2d/button_slider.mdl"}

    local NoWorldTools = {
        ["weld"] = true,
        ["prop_vehicle_jeep"] = true,
    }

    local function CanToolRestrictions(ply,tr,tool)

        if tool:lower() == "material" then
            local tool = ply:GetActiveWeapon():GetToolObject()
            if string.lower(tool:GetClientInfo("override")) == "pp/copy" then return false end
        end

        if tool == "button" then
            local model = ply:GetInfo("button_model")

            if not table.HasValue(buttonList,model) then
                ply:ConCommand("button_model models/maxofs2d/button_05.mdl")

                return false
            end
        end

        if NoWorldTools[string.lower(tool)] then
            if tr.HitWorld then return false end
        end

        if IsValid(tr.Entity) then

            if timer.Exists("PE_ResetCollision_" .. tr.Entity:EntIndex()) then
                ply:ChatPrint(MutinyChat.Format("Props", "Wait until the prop returns to normal."))

                return false
            end
        end

        if tool == "material" and IsValid(tr.Entity) and tr.Entity:GetClass() == "prop_vehicle_jeep" then return false end
    end

    hook.Add("CanTool","CanToolRestrictions",CanToolRestrictions)

    hook.Add("OnPhysgunReload","HPP.Physgunreloadremove",function(phys,ply) return false end)

    function SpawnedProp(ply,model,ent)
        if string.lower(ent:GetMaterial()) == "pp/copy" then
            ent:Remove()
        end
    end

    hook.Add("PlayerSpawnedProp","HPP.PlayerSpawnedProps",SpawnedProp)
end)

player_manager.AddValidModel("po","models/player/mossman.mdl")
player_manager.AddValidHands("","models/player/mossman.mdl",0,"0")

function constraint.NoCollide()
end

local models = {"models/props_phx/construct/metal_angle180.mdl","models/props_phx/construct/metal_angle360.mdl","models/props_phx/construct/metal_angle90.mdl","models/props_phx/construct/metal_dome180.mdl","models/props_phx/construct/metal_dome360.mdl","models/props_phx/construct/metal_dome90.mdl","models/props_phx/construct/metal_plate_curve.mdl","models/props_phx/construct/metal_plate_curve180.mdl","models/props_phx/construct/metal_plate_curve180x2.mdl","models/props_phx/construct/metal_plate_curve2.mdl","models/props_phx/construct/metal_plate_curve2x2.mdl","models/props_phx/construct/metal_plate_curve360.mdl","models/props_phx/construct/metal_plate_curve360x2.mdl","models/props_phx/construct/metal_plate_pipe.mdl","models/props_phx/construct/metal_wire_angle180x1.mdl","models/props_phx/construct/metal_wire_angle180x2.mdl","models/props_phx/construct/metal_wire_angle360x1.mdl","models/props_phx/construct/metal_wire_angle360x2.mdl","models/props_phx/construct/metal_wire_angle90x1.mdl","models/props_phx/construct/metal_wire_angle90x2.mdl","models/props_phx/construct/glass/glass_angle180.mdl","models/props_phx/construct/glass/glass_angle360.mdl","models/props_phx/construct/glass/glass_angle90.mdl","models/props_phx/construct/glass/glass_curve180x1.mdl","models/props_phx/construct/glass/glass_curve180x2.mdl","models/props_phx/construct/glass/glass_curve360x1.mdl","models/props_phx/construct/glass/glass_curve360x2.mdl","models/props_phx/construct/glass/glass_curve90x1.mdl","models/props_phx/construct/glass/glass_curve90x2.mdl","models/props_phx/construct/glass/glass_dome180.mdl","models/props_phx/construct/glass/glass_dome360.mdl","models/props_phx/construct/glass/glass_dome90.mdl","models/props_phx/construct/windows/window_angle180.mdl","models/props_phx/construct/windows/window_angle360.mdl","models/props_phx/construct/windows/window_angle90.mdl","models/props_phx/construct/windows/window_curve180x1.mdl","models/props_phx/construct/windows/window_curve180x2.mdl","models/props_phx/construct/windows/window_curve360x1.mdl","models/props_phx/construct/windows/window_curve360x2.mdl","models/props_phx/construct/windows/window_curve90x1.mdl","models/props_phx/construct/windows/window_curve90x2.mdl","models/props_phx/construct/windows/window_dome180.mdl","models/props_phx/construct/windows/window_dome360.mdl","models/props_phx/construct/windows/window_dome90.mdl","models/props_phx/construct/wood/wood_angle180.mdl","models/props_phx/construct/wood/wood_angle360.mdl","models/props_phx/construct/wood/wood_angle90.mdl","models/props_phx/construct/wood/wood_curve180x1.mdl","models/props_phx/construct/wood/wood_curve180x2.mdl","models/props_phx/construct/wood/wood_curve360x1.mdl","models/props_phx/construct/wood/wood_curve360x2.mdl","models/props_phx/construct/wood/wood_curve90x1.mdl","models/props_phx/construct/wood/wood_curve90x2.mdl","models/props_phx/construct/wood/wood_dome180.mdl","models/props_phx/construct/wood/wood_dome360.mdl","models/props_phx/construct/wood/wood_dome90.mdl","models/props_phx/construct/wood/wood_wire_angle180x1.mdl","models/props_phx/construct/wood/wood_wire_angle180x2.mdl","models/props_phx/construct/wood/wood_wire_angle360x1.mdl","models/props_phx/construct/wood/wood_wire_angle360x2.mdl","models/props_phx/construct/wood/wood_wire_angle90x1.mdl","models/props_phx/construct/wood/wood_wire_angle90x2.mdl","models/hunter/misc/platehole1x1a.mdl","models/hunter/misc/platehole1x1b.mdl","models/hunter/misc/platehole1x1c.mdl","models/hunter/misc/platehole1x1d.mdl","models/hunter/tubes/tube1x1x1.mdl","models/hunter/tubes/tube1x1x1b.mdl","models/hunter/tubes/tube1x1x1c.mdl","models/hunter/tubes/tube1x1x1d.mdl","models/hunter/tubes/tube1x1x2.mdl","models/hunter/tubes/tube1x1x2b.mdl","models/hunter/tubes/tube1x1x2c.mdl","models/hunter/tubes/tube1x1x2d.mdl","models/hunter/tubes/tube1x1x3.mdl","models/hunter/tubes/tube1x1x3b.mdl","models/hunter/tubes/tube1x1x3c.mdl","models/hunter/tubes/tube1x1x3d.mdl","models/hunter/tubes/tube1x1x4.mdl","models/hunter/tubes/tube1x1x4b.mdl","models/hunter/tubes/tube1x1x4c.mdl","models/hunter/tubes/tube1x1x4d.mdl","models/hunter/tubes/tube1x1x5.mdl","models/hunter/tubes/tube1x1x5b.mdl","models/hunter/tubes/tube1x1x5c.mdl","models/hunter/tubes/tube1x1x5d.mdl","models/hunter/tubes/tube1x1x6.mdl","models/hunter/tubes/tube1x1x6b.mdl","models/hunter/tubes/tube1x1x6c.mdl","models/hunter/tubes/tube1x1x6d.mdl","models/hunter/tubes/tube1x1x8.mdl","models/hunter/tubes/tube1x1x8b.mdl","models/hunter/tubes/tube1x1x8c.mdl","models/hunter/tubes/tube1x1x8d.mdl","models/hunter/tubes/tubebend1x1x90.mdl","models/hunter/tubes/circle2x2.mdl","models/hunter/tubes/circle2x2b.mdl","models/hunter/tubes/circle2x2c.mdl","models/hunter/tubes/circle2x2d.mdl","models/hunter/plates/platehole1x1.mdl","models/hunter/plates/platehole1x2.mdl","models/hunter/plates/platehole2x2.mdl","models/hunter/plates/platehole3.mdl","models/hunter/misc/shell2x2a.mdl","models/hunter/misc/shell2x2b.mdl","models/hunter/misc/shell2x2c.mdl","models/hunter/misc/shell2x2d.mdl","models/hunter/misc/shell2x2e.mdl","models/hunter/misc/shell2x2x45.mdl","models/hunter/tubes/tube2x2x025.mdl","models/hunter/tubes/tube2x2x025b.mdl","models/hunter/tubes/tube2x2x025c.mdl","models/hunter/tubes/tube2x2x025d.mdl","models/hunter/tubes/tube2x2x05.mdl","models/hunter/tubes/tube2x2x05b.mdl","models/hunter/tubes/tube2x2x05c.mdl","models/hunter/tubes/tube2x2x05d.mdl","models/hunter/tubes/tube2x2x1.mdl","models/hunter/tubes/tube2x2x1b.mdl","models/hunter/tubes/tube2x2x1c.mdl","models/hunter/tubes/tube2x2x1d.mdl","models/hunter/tubes/tube2x2x2.mdl","models/hunter/tubes/tube2x2x2b.mdl","models/hunter/tubes/tube2x2x2c.mdl","models/hunter/tubes/tube2x2x2d.mdl","models/hunter/tubes/tube2x2x4.mdl","models/hunter/tubes/tube2x2x4b.mdl","models/hunter/tubes/tube2x2x4c.mdl","models/hunter/tubes/tube2x2x4d.mdl","models/hunter/tubes/tube2x2x8.mdl","models/hunter/tubes/tube2x2x8b.mdl","models/hunter/tubes/tube2x2x8c.mdl","models/hunter/tubes/tube2x2x8d.mdl","models/hunter/tubes/tube2x2x16d.mdl","models/hunter/tubes/tube2x2x+.mdl","models/hunter/tubes/tube2x2xt.mdl","models/hunter/tubes/tube2x2xta.mdl","models/hunter/tubes/tube2x2xtb.mdl","models/hunter/tubes/tubebend2x2x90.mdl","models/hunter/tubes/tubebend1x2x90.mdl","models/hunter/tubes/tubebend1x2x90b.mdl","models/hunter/tubes/tubebend1x2x90a.mdl","models/hunter/tubes/tubebend2x2x90outer.mdl","models/hunter/tubes/tubebend2x2x90square.mdl","models/hunter/tubes/tubebendinsidesquare.mdl","models/hunter/tubes/tubebendinsidesquare2.mdl","models/hunter/tubes/tubebendoutsidesquare.mdl","models/hunter/tubes/tubebendoutsidesquare2.mdl","models/hunter/tubes/circle4x4.mdl","models/hunter/tubes/circle4x4b.mdl","models/hunter/tubes/circle4x4c.mdl","models/hunter/tubes/circle4x4d.mdl","models/hunter/misc/platehole4x4.mdl","models/hunter/misc/platehole4x4b.mdl","models/hunter/misc/platehole4x4c.mdl","models/hunter/misc/platehole4x4d.mdl","models/hunter/tubes/tube4x4x1to2x2.mdl","models/hunter/tubes/tube4x4x025.mdl","models/hunter/tubes/tube4x4x025b.mdl","models/hunter/tubes/tube4x4x025c.mdl","models/hunter/tubes/tube4x4x025d.mdl","models/hunter/tubes/tube4x4x05.mdl","models/hunter/tubes/tube4x4x05b.mdl","models/hunter/tubes/tube4x4x05c.mdl","models/hunter/tubes/tube4x4x05d.mdl","models/hunter/tubes/tube4x4x1.mdl","models/hunter/tubes/tube4x4x1b.mdl","models/hunter/tubes/tube4x4x1c.mdl","models/hunter/tubes/tube4x4x1d.mdl","models/hunter/tubes/tube4x4x2.mdl","models/hunter/tubes/tube4x4x2b.mdl","models/hunter/tubes/tube4x4x2c.mdl","models/hunter/tubes/tube4x4x2d.mdl","models/hunter/tubes/tube4x4x3.mdl","models/hunter/tubes/tube4x4x3b.mdl","models/hunter/tubes/tube4x4x3c.mdl","models/hunter/tubes/tube4x4x3d.mdl","models/hunter/tubes/tube4x4x4.mdl","models/hunter/tubes/tube4x4x4b.mdl","models/hunter/tubes/tube4x4x4c.mdl","models/hunter/tubes/tube4x4x4d.mdl","models/hunter/tubes/tube4x4x5.mdl","models/hunter/tubes/tube4x4x5b.mdl","models/hunter/tubes/tube4x4x5c.mdl","models/hunter/tubes/tube4x4x5d.mdl","models/hunter/tubes/tube4x4x6.mdl","models/hunter/tubes/tube4x4x6b.mdl","models/hunter/tubes/tube4x4x6c.mdl","models/hunter/tubes/tube4x4x6d.mdl","models/hunter/tubes/tube4x4x8.mdl","models/hunter/tubes/tube4x4x8b.mdl","models/hunter/tubes/tube4x4x8c.mdl","models/hunter/tubes/tube4x4x8d.mdl","models/hunter/tubes/tube4x4x16.mdl","models/hunter/tubes/tube4x4x16b.mdl","models/hunter/tubes/tube4x4x16c.mdl","models/hunter/tubes/tube4x4x16d.mdl","models/hunter/tubes/tubebend4x4x90.mdl","models/hunter/triangles/025x025.mdl","models/hunter/triangles/05x05.mdl","models/hunter/triangles/075x075.mdl","models/hunter/triangles/1x1.mdl","models/hunter/triangles/2x2.mdl","models/hunter/triangles/3x3.mdl","models/hunter/triangles/4x4.mdl","models/hunter/triangles/5x5.mdl","models/hunter/triangles/6x6.mdl","models/hunter/triangles/7x7.mdl","models/hunter/triangles/8x8.mdl","models/hunter/plates/tri2x1.mdl","models/hunter/plates/tri3x1.mdl","models/hunter/triangles/025x025mirrored.mdl","models/hunter/triangles/05x05mirrored.mdl","models/hunter/triangles/075x075mirrored.mdl","models/hunter/triangles/1x1mirrored.mdl","models/hunter/triangles/2x2mirrored.mdl","models/hunter/triangles/3x3mirrored.mdl","models/hunter/triangles/4x4mirrored.mdl","models/hunter/triangles/05x05x05.mdl","models/hunter/triangles/1x05x05.mdl","models/hunter/triangles/1x05x1.mdl","models/hunter/triangles/1x1x1.mdl","models/hunter/triangles/1x1x2.mdl","models/hunter/triangles/1x1x3.mdl","models/hunter/triangles/1x1x4.mdl","models/hunter/triangles/1x1x5.mdl","models/hunter/triangles/2x1x1.mdl","models/hunter/triangles/2x2x1.mdl","models/hunter/triangles/2x2x2.mdl","models/hunter/triangles/3x2x2.mdl","models/hunter/triangles/3x3x2.mdl","models/hunter/triangles/1x1x1carved.mdl","models/hunter/triangles/2x1x1carved.mdl","models/hunter/triangles/2x2x1carved.mdl","models/hunter/triangles/1x1x2carved.mdl","models/hunter/triangles/2x1x2carved.mdl","models/hunter/triangles/2x2x2carved.mdl","models/hunter/triangles/1x1x4carved.mdl","models/hunter/triangles/2x2x4carved.mdl","models/hunter/triangles/1x1x1carved025.mdl","models/hunter/triangles/1x1x2carved025.mdl","models/hunter/triangles/1x1x4carved025.mdl","models/XQM/panel45.mdl","models/XQM/panel90.mdl","models/XQM/panel180.mdl","models/XQM/panel360.mdl","models/XQM/quad1.mdl","models/XQM/quad2.mdl","models/XQM/quad3.mdl","models/XQM/rhombus1.mdl","models/XQM/rhombus2.mdl","models/XQM/rhombus3.mdl","models/XQM/triangle1x1.mdl","models/XQM/triangle1x2.mdl","models/XQM/triangle2x2.mdl","models/XQM/triangle2x4.mdl","models/XQM/triangle4x4.mdl","models/XQM/triangle4x6.mdl","models/XQM/trianglelong1.mdl","models/XQM/trianglelong2.mdl","models/XQM/trianglelong3.mdl","models/XQM/trianglelong4.mdl","models/PHXtended/bar1x.mdl","models/PHXtended/bar1x45a.mdl","models/PHXtended/bar1x45b.mdl","models/PHXtended/bar2x.mdl","models/PHXtended/bar2x45a.mdl","models/PHXtended/bar2x45b.mdl","models/PHXtended/cab1x1x1.mdl","models/PHXtended/cab2x1x1.mdl","models/PHXtended/cab2x2x1.mdl","models/PHXtended/cab2x2x2.mdl","models/PHXtended/tri1x1.mdl","models/PHXtended/tri1x1solid.mdl","models/PHXtended/tri1x1x1.mdl","models/PHXtended/tri1x1x1solid.mdl","models/PHXtended/tri1x1x2.mdl","models/PHXtended/tri1x1x2solid.mdl","models/PHXtended/tri2x1.mdl","models/PHXtended/tri2x1solid.mdl","models/PHXtended/tri2x1x1.mdl","models/PHXtended/tri2x1x1solid.mdl","models/PHXtended/tri2x1x2.mdl","models/PHXtended/tri2x1x2solid.mdl","models/PHXtended/tri2x2.mdl","models/PHXtended/tri2x2solid.mdl","models/PHXtended/tri2x2x1.mdl","models/PHXtended/tri2x2x1solid.mdl","models/PHXtended/tri2x2x2.mdl","models/PHXtended/tri2x2x2solid.mdl","models/PHXtended/trieq1x1x1.mdl","models/PHXtended/trieq1x1x1solid.mdl","models/PHXtended/trieq1x1x2.mdl","models/PHXtended/trieq1x1x2solid.mdl","models/PHXtended/trieq2x2x1.mdl","models/PHXtended/trieq2x2x1solid.mdl","models/PHXtended/trieq2x2x2.mdl","models/PHXtended/trieq2x2x2solid.mdl","models/XQM/cylinderx1.mdl","models/XQM/cylinderx1big.mdl","models/XQM/cylinderx1huge.mdl","models/XQM/cylinderx1large.mdl","models/XQM/cylinderx1medium.mdl","models/XQM/cylinderx2.mdl","models/XQM/cylinderx2big.mdl","models/XQM/cylinderx2huge.mdl","models/XQM/cylinderx2large.mdl","models/XQM/cylinderx2medium.mdl","models/XQM/deg180.mdl","models/XQM/deg180single.mdl","models/XQM/deg360.mdl","models/XQM/deg360single.mdl","models/XQM/deg45.mdl","models/XQM/deg45single.mdl","models/XQM/deg90.mdl","models/XQM/deg90single.mdl","models/XQM/Rails/gumball_1.mdl","models/XQM/Rails/trackball_1.mdl","models/XQM/CoasterTrack/train_2.mdl","models/XQM/coastertrain1.mdl","models/XQM/coastertrain2seat.mdl","models/XQM/coastertrain1seat.mdl","models/XQM/CoasterTrack/train_1.mdl","models/XQM/CoasterTrack/train_car_1.mdl","models/XQM/Rails/funnel.mdl","models/XQM/Rails/straight_1.mdl","models/XQM/Rails/straight_2.mdl","models/XQM/Rails/straight_4.mdl","models/XQM/Rails/straight_8.mdl","models/XQM/Rails/straight_16.mdl","models/XQM/Rails/tunnel_1.mdl","models/XQM/Rails/tunnel_2.mdl","models/XQM/Rails/tunnel_4.mdl","models/XQM/Rails/tunnel_8.mdl","models/XQM/Rails/tunnel_16.mdl","models/XQM/Rails/slope_down_15.mdl","models/XQM/Rails/slope_down_30.mdl","models/XQM/Rails/slope_down_45.mdl","models/XQM/Rails/slope_down_90.mdl","models/XQM/Rails/slope_up_15.mdl","models/XQM/Rails/slope_up_30.mdl","models/XQM/Rails/slope_up_45.mdl","models/XQM/Rails/slope_up_90.mdl","models/XQM/Rails/turn_15.mdl","models/XQM/Rails/turn_30.mdl","models/XQM/Rails/turn_45.mdl","models/XQM/Rails/turn_90.mdl","models/XQM/Rails/turn_180.mdl","models/XQM/Rails/twist_45_left.mdl","models/XQM/Rails/twist_90_left.mdl","models/XQM/Rails/twist_45_right.mdl","models/XQM/Rails/twist_90_right.mdl","models/XQM/Rails/loop_left.mdl","models/XQM/Rails/loop_right.mdl","models/XQM/CoasterTrack/bank_start_left_1.mdl","models/XQM/CoasterTrack/bank_start_left_2.mdl","models/XQM/CoasterTrack/bank_start_left_3.mdl","models/XQM/CoasterTrack/bank_start_left_4.mdl","models/XQM/CoasterTrack/bank_start_right_1.mdl","models/XQM/CoasterTrack/bank_start_right_2.mdl","models/XQM/CoasterTrack/bank_start_right_3.mdl","models/XQM/CoasterTrack/bank_start_right_4.mdl","models/XQM/CoasterTrack/bank_turn_180_1.mdl","models/XQM/CoasterTrack/bank_turn_180_2.mdl","models/XQM/CoasterTrack/bank_turn_180_3.mdl","models/XQM/CoasterTrack/bank_turn_180_4.mdl","models/XQM/CoasterTrack/bank_turn_45_1.mdl","models/XQM/CoasterTrack/bank_turn_45_2.mdl","models/XQM/CoasterTrack/bank_turn_45_3.mdl","models/XQM/CoasterTrack/bank_turn_45_4.mdl","models/XQM/CoasterTrack/bank_turn_90_1.mdl","models/XQM/CoasterTrack/bank_turn_90_2.mdl","models/XQM/CoasterTrack/bank_turn_90_3.mdl","models/XQM/CoasterTrack/bank_turn_90_4.mdl","models/XQM/CoasterTrack/slope_225_1.mdl","models/XQM/CoasterTrack/slope_225_2.mdl","models/XQM/CoasterTrack/slope_225_3.mdl","models/XQM/CoasterTrack/slope_225_4.mdl","models/XQM/CoasterTrack/slope_225_down_1.mdl","models/XQM/CoasterTrack/slope_225_down_2.mdl","models/XQM/CoasterTrack/slope_225_down_3.mdl","models/XQM/CoasterTrack/slope_225_down_4.mdl","models/XQM/CoasterTrack/slope_45_1.mdl","models/XQM/CoasterTrack/slope_45_2.mdl","models/XQM/CoasterTrack/slope_45_3.mdl","models/XQM/CoasterTrack/slope_45_4.mdl","models/XQM/CoasterTrack/slope_45_down_1.mdl","models/XQM/CoasterTrack/slope_45_down_2.mdl","models/XQM/CoasterTrack/slope_45_down_3.mdl","models/XQM/CoasterTrack/slope_45_down_4.mdl","models/XQM/CoasterTrack/slope_90_1.mdl","models/XQM/CoasterTrack/slope_90_2.mdl","models/XQM/CoasterTrack/slope_90_3.mdl","models/XQM/CoasterTrack/slope_90_4.mdl","models/XQM/CoasterTrack/slope_90_down_1.mdl","models/XQM/CoasterTrack/slope_90_down_2.mdl","models/XQM/CoasterTrack/slope_90_down_3.mdl","models/XQM/CoasterTrack/slope_90_down_4.mdl","models/XQM/CoasterTrack/special_full_corkscrew_left_1.mdl","models/XQM/CoasterTrack/special_full_corkscrew_left_2.mdl","models/XQM/CoasterTrack/special_full_corkscrew_left_3.mdl","models/XQM/CoasterTrack/special_full_corkscrew_left_4.mdl","models/XQM/CoasterTrack/special_full_corkscrew_right_1.mdl","models/XQM/CoasterTrack/special_full_corkscrew_right_2.mdl","models/XQM/CoasterTrack/special_full_corkscrew_right_3.mdl","models/XQM/CoasterTrack/special_full_corkscrew_right_4.mdl","models/XQM/CoasterTrack/special_full_loop_3.mdl","models/XQM/CoasterTrack/special_full_loop_4.mdl","models/XQM/CoasterTrack/special_half_corkscrew_left_1.mdl","models/XQM/CoasterTrack/special_half_corkscrew_left_2.mdl","models/XQM/CoasterTrack/special_half_corkscrew_left_3.mdl","models/XQM/CoasterTrack/special_half_corkscrew_left_4.mdl","models/XQM/CoasterTrack/special_half_corkscrew_right_1.mdl","models/XQM/CoasterTrack/special_half_corkscrew_right_2.mdl","models/XQM/CoasterTrack/special_half_corkscrew_right_3.mdl","models/XQM/CoasterTrack/special_half_corkscrew_right_4.mdl","models/XQM/CoasterTrack/special_helix_middle_2.mdl","models/XQM/CoasterTrack/special_helix_middle_3.mdl","models/XQM/CoasterTrack/special_helix_middle_4.mdl","models/XQM/CoasterTrack/special_helix_middle_full_2.mdl","models/XQM/CoasterTrack/special_helix_middle_full_3.mdl","models/XQM/CoasterTrack/special_helix_middle_full_4.mdl","models/XQM/CoasterTrack/special_station.mdl","models/XQM/CoasterTrack/special_sturn_left_2.mdl","models/XQM/CoasterTrack/special_sturn_left_3.mdl","models/XQM/CoasterTrack/special_sturn_left_4.mdl","models/XQM/CoasterTrack/special_sturn_right_2.mdl","models/XQM/CoasterTrack/special_sturn_right_3.mdl","models/XQM/CoasterTrack/special_sturn_right_4.mdl","models/XQM/CoasterTrack/straight_1.mdl","models/XQM/CoasterTrack/straight_2.mdl","models/XQM/CoasterTrack/straight_3.mdl","models/XQM/CoasterTrack/straight_4.mdl","models/XQM/CoasterTrack/turn_180_1.mdl","models/XQM/CoasterTrack/turn_180_2.mdl","models/XQM/CoasterTrack/turn_180_3.mdl","models/XQM/CoasterTrack/turn_180_4.mdl","models/XQM/CoasterTrack/turn_180_tight_2.mdl","models/XQM/CoasterTrack/turn_180_tight_3.mdl","models/XQM/CoasterTrack/turn_180_tight_4.mdl","models/XQM/CoasterTrack/turn_45_1.mdl","models/XQM/CoasterTrack/turn_45_2.mdl","models/XQM/CoasterTrack/turn_45_3.mdl","models/XQM/CoasterTrack/turn_45_4.mdl","models/XQM/CoasterTrack/turn_90_1.mdl","models/XQM/CoasterTrack/turn_90_2.mdl","models/XQM/CoasterTrack/turn_90_3.mdl","models/XQM/CoasterTrack/turn_90_4.mdl","models/XQM/CoasterTrack/turn_90_tight_1.mdl","models/XQM/CoasterTrack/turn_90_tight_2.mdl","models/XQM/CoasterTrack/turn_90_tight_3.mdl","models/XQM/CoasterTrack/turn_90_tight_4.mdl","models/XQM/CoasterTrack/turn_slope_180_1.mdl","models/XQM/CoasterTrack/turn_slope_180_2.mdl","models/XQM/CoasterTrack/turn_slope_180_3.mdl","models/XQM/CoasterTrack/turn_slope_180_4.mdl","models/XQM/CoasterTrack/turn_slope_45_1.mdl","models/XQM/CoasterTrack/turn_slope_45_2.mdl","models/XQM/CoasterTrack/turn_slope_45_3.mdl","models/XQM/CoasterTrack/turn_slope_45_4.mdl","models/XQM/CoasterTrack/turn_slope_90_1.mdl","models/XQM/CoasterTrack/turn_slope_90_2.mdl","models/XQM/CoasterTrack/turn_slope_90_3.mdl","models/XQM/CoasterTrack/turn_slope_90_4.mdl","models/XQM/CoasterTrack/turn_slope_down_180_1.mdl","models/XQM/CoasterTrack/turn_slope_down_180_2.mdl","models/XQM/CoasterTrack/turn_slope_down_180_3.mdl","models/XQM/CoasterTrack/turn_slope_down_180_4.mdl","models/XQM/CoasterTrack/turn_slope_down_45_1.mdl","models/XQM/CoasterTrack/turn_slope_down_45_2.mdl","models/XQM/CoasterTrack/turn_slope_down_45_3.mdl","models/XQM/CoasterTrack/turn_slope_down_45_4.mdl","models/XQM/CoasterTrack/turn_slope_down_90_1.mdl","models/XQM/CoasterTrack/turn_slope_down_90_2.mdl","models/XQM/CoasterTrack/turn_slope_down_90_3.mdl","models/XQM/CoasterTrack/turn_slope_down_90_4.mdl","models/XQM/CoasterTrack/track_guide.mdl","models/props_phx/trains/tracks/track_1x.mdl","models/props_phx/trains/tracks/track_225_down.mdl","models/props_phx/trains/tracks/track_225_up.mdl","models/props_phx/trains/tracks/track_2x.mdl","models/props_phx/trains/tracks/track_45_down.mdl","models/props_phx/trains/tracks/track_45_up.mdl","models/props_phx/trains/tracks/track_4x.mdl","models/props_phx/trains/monorail4.mdl","models/props_phx/trains/tracks/track_8x.mdl","models/props_phx/trains/tracks/track_pass.mdl","models/props_phx/trains/tracks/track_16x.mdl","models/props_phx/trains/tracks/track_turn45.mdl","models/props_phx/trains/tracks/track_x.mdl","models/props_phx/trains/tracks/track_switcher.mdl","models/props_phx/trains/track_64.mdl","models/props_phx/trains/tracks/track_switcher2.mdl","models/props_phx/trains/trackslides_inner.mdl","models/props_phx/trains/trackslides_outer.mdl","models/props_phx/trains/track_32.mdl","models/props_phx/trains/track_128.mdl","models/props_phx/trains/track_512.mdl","models/props_phx/trains/tracks/track_crossing.mdl","models/props_phx/trains/tracks/track_switch2.mdl","models/props_phx/trains/tracks/track_turn90.mdl","models/props_phx/trains/trackslides_both.mdl","models/props_phx/trains/track_256.mdl","models/props_phx/trains/tracks/track_single.mdl","models/Mechanics/robotics/a1.mdl","models/Mechanics/robotics/a2.mdl","models/Mechanics/robotics/a3.mdl","models/Mechanics/robotics/a4.mdl","models/Mechanics/robotics/b1.mdl","models/Mechanics/robotics/b2.mdl","models/Mechanics/robotics/b3.mdl","models/Mechanics/robotics/b4.mdl","models/Mechanics/robotics/c1.mdl","models/Mechanics/robotics/c2.mdl","models/Mechanics/robotics/c3.mdl","models/Mechanics/robotics/c4.mdl","models/Mechanics/robotics/d1.mdl","models/Mechanics/robotics/d2.mdl","models/Mechanics/robotics/d3.mdl","models/Mechanics/robotics/d4.mdl","models/Mechanics/robotics/e1.mdl","models/Mechanics/robotics/e2.mdl","models/Mechanics/robotics/e3.mdl","models/Mechanics/robotics/e4.mdl","models/Mechanics/robotics/f1.mdl","models/Mechanics/robotics/f2.mdl","models/Mechanics/robotics/f3.mdl","models/Mechanics/robotics/foot.mdl","models/Mechanics/robotics/g1.mdl","models/Mechanics/robotics/g2.mdl","models/Mechanics/robotics/g3.mdl","models/Mechanics/robotics/g4.mdl","models/Mechanics/robotics/h1.mdl","models/Mechanics/robotics/h2.mdl","models/Mechanics/robotics/h3.mdl","models/Mechanics/robotics/h4.mdl","models/Mechanics/robotics/i1.mdl","models/Mechanics/robotics/i2.mdl","models/Mechanics/robotics/i3.mdl","models/Mechanics/robotics/i4.mdl","models/Mechanics/robotics/j1.mdl","models/Mechanics/robotics/j2.mdl","models/Mechanics/robotics/j3.mdl","models/Mechanics/robotics/j4.mdl","models/Mechanics/robotics/k1.mdl","models/Mechanics/robotics/k2.mdl","models/Mechanics/robotics/k3.mdl","models/Mechanics/robotics/k4.mdl","models/Mechanics/robotics/l1.mdl","models/Mechanics/robotics/l2.mdl","models/Mechanics/robotics/l3.mdl","models/Mechanics/robotics/l4.mdl","models/Mechanics/robotics/m3.mdl","models/Mechanics/robotics/m4.mdl","models/Mechanics/robotics/stand.mdl","models/Mechanics/robotics/xfoot.mdl","models/Mechanics/roboticslarge/a1.mdl","models/Mechanics/roboticslarge/a2.mdl","models/Mechanics/roboticslarge/a3.mdl","models/Mechanics/roboticslarge/a4.mdl","models/Mechanics/roboticslarge/b1.mdl","models/Mechanics/roboticslarge/b2.mdl","models/Mechanics/roboticslarge/b3.mdl","models/Mechanics/roboticslarge/b4.mdl","models/Mechanics/roboticslarge/c1.mdl","models/Mechanics/roboticslarge/c2.mdl","models/Mechanics/roboticslarge/c3.mdl","models/Mechanics/roboticslarge/c4.mdl","models/Mechanics/roboticslarge/d1.mdl","models/Mechanics/roboticslarge/d2.mdl","models/Mechanics/roboticslarge/d3.mdl","models/Mechanics/roboticslarge/d4.mdl","models/Mechanics/roboticslarge/e1.mdl","models/Mechanics/roboticslarge/e2.mdl","models/Mechanics/roboticslarge/e3.mdl","models/Mechanics/roboticslarge/e4.mdl","models/Mechanics/roboticslarge/f1.mdl","models/Mechanics/roboticslarge/f2.mdl","models/Mechanics/roboticslarge/f3.mdl","models/Mechanics/roboticslarge/g1.mdl","models/Mechanics/roboticslarge/g2.mdl","models/Mechanics/roboticslarge/g3.mdl","models/Mechanics/roboticslarge/g4.mdl","models/Mechanics/roboticslarge/h1.mdl","models/Mechanics/roboticslarge/h2.mdl","models/Mechanics/roboticslarge/h3.mdl","models/Mechanics/roboticslarge/h4.mdl","models/Mechanics/roboticslarge/i1.mdl","models/Mechanics/roboticslarge/i2.mdl","models/Mechanics/roboticslarge/i3.mdl","models/Mechanics/roboticslarge/i4.mdl","models/Mechanics/roboticslarge/j1.mdl","models/Mechanics/roboticslarge/j2.mdl","models/Mechanics/roboticslarge/j3.mdl","models/Mechanics/roboticslarge/j4.mdl","models/Mechanics/roboticslarge/k1.mdl","models/Mechanics/roboticslarge/k2.mdl","models/Mechanics/roboticslarge/k3.mdl","models/Mechanics/roboticslarge/k4.mdl","models/Mechanics/roboticslarge/l1.mdl","models/Mechanics/roboticslarge/l2.mdl","models/Mechanics/roboticslarge/l3.mdl","models/Mechanics/roboticslarge/l4.mdl","models/Mechanics/roboticslarge/m3.mdl","models/Mechanics/roboticslarge/m4.mdl","models/Mechanics/roboticslarge/xfoot.mdl","models/mechanics/roboticslarge/claw2l.mdl","models/mechanics/roboticslarge/clawl.mdl","models/mechanics/roboticslarge/claw_guide2l.mdl","models/mechanics/roboticslarge/claw_guide2la.mdl","models/mechanics/robotics/claw.mdl","models/mechanics/robotics/claw2.mdl","models/mechanics/robotics/claw_guide.mdl","models/mechanics/robotics/claw_guide2.mdl","models/mechanics/robotics/claw_guide2a.mdl","models/mechanics/roboticslarge/claw_hub_8.mdl","models/mechanics/roboticslarge/claw_hub_8l.mdl","models/Combine_Helicopter.mdl","models/Combine_dropship.mdl","models/combine_apc.mdl","models/buggy.mdl","models/airboat.mdl","models/props_canal/boat001a.mdl","models/props_canal/boat001b.mdl","models/props_canal/boat002b.mdl","models/props_combine/combine_train02a.mdl","models/props_combine/combine_train02b.mdl","models/props_combine/CombineTrain01a.mdl","models/props_trainstation/train005.mdl","models/props_trainstation/train003.mdl","models/props_trainstation/train002.mdl","models/props_trainstation/train001.mdl","models/props_vehicles/car002a_physics.mdl","models/props_vehicles/car001b_phy.mdl","models/props_vehicles/car001b_hatchback.mdl","models/props_vehicles/car001a_phy.mdl","models/props_vehicles/car001a_hatchback.mdl","models/props_vehicles/apc001.mdl","models/props_vehicles/car002b_physics.mdl","models/props_vehicles/car003a_physics.mdl","models/props_vehicles/car003b_physics.mdl","models/props_vehicles/car004a_physics.mdl","models/props_vehicles/car004b_physics.mdl","models/props_vehicles/car005a_physics.mdl","models/props_vehicles/car005b_physics.mdl","models/props_vehicles/tanker001a.mdl","models/props_vehicles/generatortrailer01.mdl","models/props_vehicles/trailer001a.mdl","models/props_vehicles/trailer002a.mdl","models/props_vehicles/truck001a.mdl","models/props_vehicles/truck002a_cab.mdl","models/props_vehicles/truck003a.mdl","models/props_vehicles/van001a_physics.mdl","models/props_vehicles/wagon001a_phy.mdl"}

local modelSet = {}
for _,v in ipairs(models) do modelSet[v] = true end

local function blockPropsEffects(ply,mdl)
    if modelSet[mdl] then return false end
end

hook.Add("PlayerSpawnProp","blockProps",blockPropsEffects)
hook.Add("PlayerSpawnEffect","blockEffects",blockPropsEffects)

CM = CM or {}

CM.ServerRestartTime = 60

if SERVER then
    util.AddNetworkString("CM.ShowCrashMenu")

    concommand.Add("broadcast_crash_menu", function(ply)
        if IsValid(ply) then

            print("The 'broadcast_crash_menu' command can only be run from the server console.")
            return
        end

        net.Start("CM.ShowCrashMenu")
        net.Broadcast()

        print("Broadcasted crash menu to all players.")
    end)
end

if CLIENT then

    function CM.ShowCrashMenu()
        local retryTime = CurTime() + CM.ServerRestartTime
        local serverlogomat = Material("icons/mutiny.png")
        local colour = XeninUI.Theme.Blue

        hook.Add("DrawOverlay", "Restart UI", function()
            if gui.IsGameUIVisible() then return end

            local remainingTime = math.ceil(retryTime - CurTime())

            if remainingTime <= 5 then
                colour = XeninUI.Theme.Green
            else
                colour = XeninUI.Theme.Blue
            end

            local loadingText = "Restarting... " .. remainingTime .. "s"

            surface.SetDrawColor(0, 0, 0, 255)
            surface.DrawRect(0, 0, ScrW(), ScrH())

            local centerX = ScrW() / 2
            local centerY = ScrH() / 2
            local circleSize = 50

            local pulsateSpeed = 2
            local alpha = math.abs(math.sin(CurTime() * pulsateSpeed)) * 255
            local textColor = Color(255, 255, 255, alpha)

            XeninUI:DrawLoadingCircle(centerX, centerY, 256, colour)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.SetMaterial(serverlogomat)
            surface.DrawTexturedRect(centerX - 64, centerY - 64, 128, 128)

            surface.SetFont("Xenin.Framework.Title")
            local textWidth, textHeight = surface.GetTextSize(loadingText)
            local textX = centerX - textWidth / 2
            local textY = centerY + circleSize + 120
            surface.SetTextColor(textColor)
            surface.SetTextPos(textX, textY)
            surface.DrawText(loadingText)
        end)

        timer.Simple(CM.ServerRestartTime, function()
            RunConsoleCommand("retry")
        end)
    end

    net.Receive("CM.ShowCrashMenu", function()
        CM.ShowCrashMenu()
    end)
end

