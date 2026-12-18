-- oink.industries
-- lua source: addons/mutiny/lua/zbot/bot/sh_bot_error.lua
zbf = zbf or {}
zbf.Bot = zbf.Bot or {}
zbf.Bot.ErrorTypes = {}
local function AddErrorType(data) return table.insert(zbf.Bot.ErrorTypes,data) end

ZBF_ERRORTYPE_REBOOT = AddErrorType({

	name = zbf.language["Reboot"],

	fixable = false,

	color = zclib.colors["blue02"],

	sound = "zbf_reboot",

	OnDraw = function(Bot,w,h,x,y)

		local rot = CurTime() * -700
        rot = zclib.util.SnapValue(36, rot)

		surface.SetDrawColor(zclib.colors["black_a100"])
		surface.SetMaterial(zclib.Materials.Get("icon_loading"))
		surface.DrawTexturedRectRotated(0, -40, 100, 100,rot)
	end,

	OnFinished = function(Bot,val) end
})

ZBF_ERRORTYPE_CRASH = AddErrorType({
	name = zbf.language["Crash"],
	fixable = true,
	color = zclib.colors["red01"],
	sound = "zbf_crash",
	OnDraw = function(Bot,w,h,x,y)
		surface.SetDrawColor(zclib.colors["black_a100"])
		surface.SetMaterial(zclib.Materials.Get("close"))
		surface.DrawTexturedRectRotated(0, -40, 100, 100,0)
	end,
	OnFinished = function(Bot,val)

		zbf.Bot.Damage(Bot,val)
	end
})

ZBF_ERRORTYPE_HIGHJACK = AddErrorType({
	name = zbf.language["Hacked"],
	fixable = false,
	color = zbf.colors["violett01"],
	sound = "zbf_reboot",
	OnDraw = function(Bot,w,h,x,y)

		local rot = CurTime() * -700
        rot = zclib.util.SnapValue(36, rot)

		surface.SetDrawColor(zclib.colors["black_a100"])
		surface.SetMaterial(zclib.Materials.Get("icon_loading"))
		surface.DrawTexturedRectRotated(0, -40, 100, 100,rot)
	end,
	OnFinished = function(Bot,val)
		if SERVER then
			local owner = zclib.Player.GetOwner(Bot)
			if IsValid(owner) then
				for _, ctrl in pairs(ents.FindByClass("zbf_controller")) do
					if IsValid(ctrl) and zclib.Player.IsOwner(owner, ctrl) then
						if zclib.util.InDistance(Bot:GetPos(), ctrl:GetPos(), 500) then
							zbf.Bot.SetController(Bot, ctrl)
							return
						end
					end
				end
			end
		end
		zbf.Bot.SetController(Bot, NULL)
	end
})

function zbf.Bot.GetErrorData(id)
	return zbf.Bot.ErrorTypes[id]
end

function zbf.Bot.GetErrorColor(id)
	local dat = zbf.Bot.GetErrorData(id)
	if dat and dat.color then
		return dat.color
	else
		return color_white
	end
end

