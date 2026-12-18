-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/lamp/sh_lamp.lua
zgo2 = zgo2 or {}
zgo2.Lamp = zgo2.Lamp or {}

function zgo2.Lamp.GetID(ListID)
    return zgo2.Lamp.GetData(ListID).uniqueid
end

function zgo2.Lamp.GetListID(UniqueID)
    return zgo2.config.Lamps_ListID[UniqueID] or 0
end

function zgo2.Lamp.GetData(UniqueID)
    if UniqueID == nil then return end

    if zgo2.config.Lamps[UniqueID] then return zgo2.config.Lamps[UniqueID] end

    local id = zgo2.Lamp.GetListID(UniqueID)
    if UniqueID and id and zgo2.config.Lamps[id] then
        return zgo2.config.Lamps[id]
    end
end

function zgo2.Lamp.EmittingLight(Lamp)
	return Lamp:GetLightSwitch() and Lamp:GetPower() > 0
end

function zgo2.Lamp.GetLightColor(Lamp)
	local dat = zgo2.Lamp.GetData(Lamp:GetLampID())
	if not dat then return Color(255,220,150) end
	return dat.color.default or Color(255,220,150)
end

function zgo2.Lamp.GetName(UniqueID)
	local dat = zgo2.Lamp.GetData(UniqueID)
	if not dat then return "Unkown" end
	return dat.name
end

function zgo2.Lamp.UpdateLightColorVar(Lamp,newColor)
	Lamp.LightColor = Color(newColor.x,newColor.y,newColor.z,225)

	if CLIENT then
		zgo2.Lamp.OnColorChange(Lamp)
	end

	Lamp.ColorHue, Lamp.ColorSat, Lamp.ColorVal = ColorToHSV(Lamp.LightColor)
end

function zgo2.Lamp.CanChangeColor(Lamp)
	local dat = zgo2.Lamp.GetData(Lamp:GetLampID())
	if not dat then return false end
	return dat.color.change == true
end

function zgo2.Lamp.CausesHeat(Lamp)
	local dat = zgo2.Lamp.GetData(Lamp:GetLampID())
	return dat.heat == true
end

function zgo2.Lamp.TentOnly(LampID)
	local dat = zgo2.Lamp.GetData(LampID)
	return dat.tent == true
end

function zgo2.Lamp.UsesBulbs(Lamp)
	local dat = zgo2.Lamp.GetData(Lamp:GetLampID())
	return dat.bulbs
end

function zgo2.Lamp.InsideLightArea(Lamp,ent)

	local tPos = Lamp:WorldToLocal(ent:GetPos())

	local dat = zgo2.Lamp.GetData(Lamp:GetLampID())
	local result
	for k,data in pairs(dat.visuals) do

		if Lamp.Bulbs and not Lamp.Bulbs[k] then continue end

		local lpos , lang, h, d = data.lpos , data.lang , data.cone.h , data.cone.d

		h = h * 65
		d = d * 150

		local bpos,bang = Lamp:LocalToWorld(lpos) , Lamp:LocalToWorldAngles(lang)
		bang:RotateAroundAxis(bang:Right(),-90)
		local tr = util.TraceLine( {
			start = bpos,
			endpos = bpos + bang:Forward() * d,
			mask = MASK_PLAYERSOLID_BRUSHONLY,
		} )

		if tr and tr.Fraction then d = d * tr.Fraction end

		if zclib.util.InDistance(bpos, ent:GetPos(), d) and zclib.util.IsInsideViewCone(ent:GetPos(),bpos,bang,d,400) and tPos.z > -60 and tPos.z < h then

			result = true
			break
		end
	end

	return result
end

local switch_vec = Vector(4.3, 0, 42)
local switch_ang = Angle(0, 90, 90)

local color_vec = Vector(4.3, 0, 35)
local color_ang = Angle(0, 90, 90)

local power_vec = Vector(18.5, 0, 7)
local power_ang = Angle(0, 90, 90)

function zgo2.Lamp.GetUI_Power(Lamp)
	local dat = zgo2.Lamp.GetData(Lamp:GetLampID())
	if dat.ui then
		return dat.ui.power_vec or power_vec , dat.ui.power_ang or power_ang
	else
		return power_vec , power_ang
	end
end

function zgo2.Lamp.GetUI_Switch(Lamp)
	local dat = zgo2.Lamp.GetData(Lamp:GetLampID())
	if dat.ui then
		return dat.ui.switch_vec or switch_vec , dat.ui.switch_ang or switch_ang
	else
		return switch_vec , switch_ang
	end
end

function zgo2.Lamp.GetUI_Color(Lamp)
	local dat = zgo2.Lamp.GetData(Lamp:GetLampID())
	if dat.ui then
		return dat.ui.color_vec or color_vec , dat.ui.color_ang or color_ang
	else
		return color_vec , color_ang
	end
end

function zgo2.Lamp.GetPowerUsage(Lamp)
	local dat = zgo2.Lamp.GetData(Lamp:GetLampID())
	return dat.power or 1
end

function zgo2.Lamp.GetActiveBulbs(Lamp)
	if Lamp.Bulbs then
		local count = 0
		for k, v in pairs(Lamp.Bulbs) do if v then count = count + 1 end end
		return count
	else
		return 99
	end
end

function zgo2.Lamp.IsEmittingLight(Lamp)
	return Lamp:GetLightSwitch() and Lamp:GetPower() > 0 and zgo2.Lamp.GetActiveBulbs(Lamp) > 0
end

