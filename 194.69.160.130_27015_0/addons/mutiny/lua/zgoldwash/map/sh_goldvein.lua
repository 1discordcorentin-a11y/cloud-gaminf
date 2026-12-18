-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/map/sh_goldvein.lua
zgw = zgw or {}
zgw.GoldVein = zgw.GoldVein or {}

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local PlyGetPos = EntMeta.GetPos

function zgw.GoldVein.GetClosest(pos,ply)
    local ClosestDist = 999999999999
    local ClosestID
    for k,v in pairs(zgw.GoldVeins) do
        if v == nil then continue end
        if v.pos == nil then continue end

        if CurTime() > (v.time + zgw.config.GoldVein.Lifetime) then
            zgw.GoldVeins[k] = nil
            continue
        end

        local dist = pos:Distance(v.pos)
        if dist > 500 then continue end
        if dist < ClosestDist then
            ClosestID = k
            ClosestDist = dist
        end
    end
    return ClosestID
end

if SERVER then
    util.AddNetworkString("zgw_GoldVein_Update")
    function zgw.GoldVein.PreviewUpdate(ply)

        local ValidVeins = {}
        for k,v in pairs(zgw.GoldVeins) do
            if v == nil then continue end
            if v.pos == nil then continue end
            if v.time == nil then continue end
            if v.g_ratio == nil then continue end
            if v.g_amount == nil then continue end
            table.insert(ValidVeins, {
                pos = v.pos,
                time = v.time,
                g_ratio = v.g_ratio,
                g_amount = v.g_amount
            })
        end

        net.Start("zgw_GoldVein_Update")
        local tblSize = table.Count(ValidVeins)
        net.WriteUInt(tblSize, 32)
        for i = 1, tblSize do
            net.WriteVector(ValidVeins[i].pos)
            net.WriteUInt(ValidVeins[i].time, 32)
            net.WriteUInt(ValidVeins[i].g_ratio, 32)
            net.WriteUInt(ValidVeins[i].g_amount, 32)
        end
        net.Send(ply)
    end
else
    zgw.GoldVeins = zgw.GoldVeins or {}
    net.Receive("zgw_GoldVein_Update", function(len)
        local tblSize = net.ReadUInt(32)

        zgw.GoldVeins = {}
        for i = 1, tblSize do
            zgw.GoldVeins[i] = {
                pos = net.ReadVector(),
                time = net.ReadUInt(32),
                g_ratio = net.ReadUInt(32),
                g_amount = net.ReadUInt(32)
            }
        end
    end)

    local iconSize = 150
    zclib.Hook.Add("HUDPaint", "GoldVein", function()

        local ply = LocalPlayer()
        if IsValid(ply) then
            local swep = ply:GetActiveWeapon()
            if IsValid(swep) and swep:GetClass() == "zgw_shovel" then
                for k, v in pairs(zgw.GoldVeins) do
                    if v == nil then continue end
                    if v.pos == nil then continue end

                    if zclib.util.InDistance(v.pos, PlyGetPos(LocalPlayer()), zgw.config.GoldVein.MaxVisibleDistance) == false then continue end

                    local p = v.pos + Vector(0, 0, 15)
                    p = p:ToScreen()

                    local time_bar = (140 / zgw.config.GoldVein.Lifetime) * math.Clamp((v.time + zgw.config.GoldVein.Lifetime) - CurTime(),0,9999)
                    draw.RoundedBox(10, p.x - (70 * zclib.wM), p.y - ( 50 * zclib.hM), 140 * zclib.wM, 10 * zclib.hM, zgw.default_colors["ui_black_alpha"])
                    draw.RoundedBox(10, p.x - (70 * zclib.wM), p.y - ( 50 * zclib.hM), time_bar * zclib.wM, 10 * zclib.hM, zgw.default_colors["gold"])

                    draw.RoundedBox(10, p.x - (70 * zclib.wM), p.y - ( 145 * zclib.hM), 140 * zclib.wM, 90 * zclib.hM, zgw.default_colors["ui_black_alpha"])

                    draw.SimpleText(math.Round(v.g_ratio) .. "%", zclib.GetFont("zclib_font_big"), p.x, p.y - 100, zgw.default_colors["gold"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    draw.SimpleText(math.Round(v.g_amount) .. zgw.config.UoM, zclib.GetFont("zclib_font_big"), p.x, p.y - 70,  zgw.default_colors["dirt"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                    surface.SetDrawColor(zgw.default_colors["white01"])
                    surface.SetMaterial(zgw.default_materials["arrow"])
                    surface.DrawTexturedRectRotated(p.x, p.y - (10 * zclib.hM), 50 * zclib.wM, 50 * zclib.hM,180)

                    surface.SetDrawColor(zgw.default_colors["white01"])
                    surface.SetMaterial(zgw.default_materials["goldvein"])
                    surface.DrawTexturedRect(p.x - (70  * zclib.wM), p.y, iconSize * zclib.wM, iconSize * zclib.hM)
                end
            end
        end
    end)
end

if SERVER then

    util.AddNetworkString("zgw_GoldVein_Hint")
    function zgw.GoldVein.CreateHint(ply,pos)

        local veinID = zgw.GoldVein.GetClosest(pos)
        local goldRatio = 0

        local VeinData = zgw.GoldVeins[veinID]
        if VeinData then

            local Dist = 500 - VeinData.pos:Distance(pos)

            goldRatio = (VeinData.g_ratio / 500) * Dist

            goldRatio = math.Round(goldRatio)
        end

        net.Start("zgw_GoldVein_Hint")
        net.WriteInt(goldRatio,10)
        net.WriteVector(pos)
        net.Send(ply)
    end
else
    zgw.GoldVein_Hints = zgw.GoldVein_Hints or {}

    net.Receive("zgw_GoldVein_Hint", function(len)

        local goldRatio = net.ReadInt(10)
        local pos = net.ReadVector()
        if goldRatio and pos then
            zgw.GoldVein.AddHint(goldRatio,pos)
        end
    end)

    function zgw.GoldVein.AddHint(txt,Pos)
        table.insert(zgw.GoldVein_Hints,{txt = txt, pos = Pos,time = CurTime()})
    end

    local TransTime = 2
    zclib.Hook.Add("HUDPaint", "GoldVein_Hint", function()
        for k, v in pairs(zgw.GoldVein_Hints) do
            if v == nil then continue end
            if v.pos == nil then continue end
            if (v.time + TransTime) < CurTime() then
                zgw.GoldVein_Hints[k] = nil
                continue
            end

            local t = (1 / TransTime) * math.Clamp((v.time + TransTime) - CurTime(), 0, TransTime)

            local p = v.pos + Vector(0, 0, 25 * (1-t))
            p = p:ToScreen()
            draw.SimpleText(math.Round(v.txt) .. "%", zclib.GetFont("zclib_font_big"), p.x, p.y, Color(zgw.default_colors["gold"].r, zgw.default_colors["gold"].g, zgw.default_colors["gold"].b, 255 * t), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end)
end

