-- oink.industries
-- lua source: addons/mutiny/lua/titlestore_core/core/cl_titles.lua

local pl
local tonumber = tonumber
local Color = Color
local IsValid = IsValid
local string_len = string.len
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntAlive = EntMeta.Alive
local VecDistToSqr = VecMeta.DistToSqr
local LocalPlayer = LocalPlayer

hook.Add("HUDPaint", "ts_cache_localplayer1", function()
    if not pl then
        pl = LocalPlayer()
        hook.Remove("HUDPaint","ts_cache_localplayer1")
    end

end)
local nextthink = CurTime()
local titles = {}
hook.Add("Think", "titlestoreoptimize" , function()
    if(CurTime() < nextthink) then return end
    if( not IsValid(pl)) then return end
    nextthink = CurTime() + 3
    titles = {}
    for i ,ply in pairs(player.GetAll()) do
        if ply == pl and not TitleStore.Core.ClientsideConfig["owntitlevisible"] then continue end
        if (not IsValid(ply)) then continue end
        if (not EntAlive(ply)) then continue end

        local range = tonumber(TitleStore.Core.ClientsideConfig["titlesrange"])
        if VecDistToSqr(EntGetPos(pl), EntGetPos(ply)) > range*range then continue end

        if ply:GetNWBool("TitleStore_Enabled") then
            if ply.titleIsPreview then continue end
            if string_len(ply:GetNWString("TitleStore_Animation")) < 1 then continue end
            local playerMat = ply:GetMaterial()
            if playerMat == "Models/effects/vol_light001" or playerMat == "models/effects/vol_light001" or ply:GetMoveType() == MOVETYPE_NOCLIP or ply:GetRenderMode() == nil then canShow = false end
            local plyColor = ply:GetNWVector("TitleStore_Color")
            titles[ply] = {
                ["PlyColor"] = plyColor,
                ["Color"] = Color(plyColor.x, plyColor.y, plyColor.z),
                ["one"] = TitleStore.Core.ClientsideConfig["animationsenabled"] and ply == pl,
                ["two"] = TitleStore.Core.ClientsideConfig["animationsenabled"] and not (ply == pl),
                ["TitleStore_Animation"] = ply:GetNWString("TitleStore_Animation"),
                ["TitleStore_Title"] = ply:GetNWString("TitleStore_Title"),
                ["TitleStore_HasSpin"] = ply:GetNWBool("TitleStore_HasSpin"),
                ["TitleStore_HasRainbow"] = ply:GetNWBool("TitleStore_HasRainbow"),
                ["TitleStore_Font"] = ply:GetNWString("TitleStore_Font"),
            }

        end
    end

end)

hook.Add("PreDrawEffects", "Titlestore_drawtitle", function(d, s)
    if not pl then return end

    if not TitleStore.Core.ClientsideConfig["otherstitleenabled"] then return end

    for ply ,data in pairs(titles) do
        local color = data.Color
        if not IsValid(ply) or ply:IsDormant() then continue end
        if data["one"] then
            TitleStore.Animations.Table[data["TitleStore_Animation"]](ply, data["TitleStore_Title"], color, false, data["TitleStore_HasRainbow"], data["TitleStore_Font"])
        elseif data["two"] then
            TitleStore.Animations.Table[data["TitleStore_Animation"]](ply, data["TitleStore_Title"], color, data["TitleStore_HasSpin"], data["TitleStore_HasRainbow"], data["TitleStore_Font"])
        else
            TitleStore.Animations.Table["None"](ply, data["TitleStore_Title"], color, data["TitleStore_HasSpin"], data["TitleStore_HasRainbow"], data["TitleStore_Font"])
        end
    end
end)
