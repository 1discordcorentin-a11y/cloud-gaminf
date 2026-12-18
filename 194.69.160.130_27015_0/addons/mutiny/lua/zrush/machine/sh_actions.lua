-- oink.industries
-- lua source: addons/mutiny/lua/zrush/machine/sh_actions.lua

zrush = zrush or {}
zrush.MachineActions = {}
local function AddAction(data) table.insert(zrush.MachineActions,data) end

AddAction({
	name = zrush.language["Disassemble"],
	icon = zrush.default_materials["zrush_dissamble_icon"],
	color = zclib.colors["orange01"],
	check = function(ent)
		return not ent:IsRunning() and not ent:HasChaosEvent()
	end,
	func =  function(ply, ent)

		if (not zclib.Player.IsOwner(ply, ent) and zrush.config.EquipmentSharing == false) then
			zclib.Notify(ply, zrush.language["YouDontOwnThis"], 1)
			return
		end

		ent.IsDeconstructing = true

		zclib.NetEvent.Create("zrush_action_deconnect", {ent})

		zrush.Machine.CloseUI(ent)

		ent:Deconstruct(ply)

		zrush.Machinecrate.DeConstruct(ent)
	end
})

AddAction({
	name = zrush.language["Repair"],
	icon = zrush.default_materials["zrush_dissamble_icon"],
	color = zclib.colors["orange02"],
	check = function(ent)
		return ent:IsJammed()
	end,
	func =  function(ply, ent)
		zrush.EventManager.JamFix(ent)
	end
})

AddAction({
	name = zrush.language["CoolDown"],
	icon = zrush.default_materials["zrush_cooldown_icon"],
	color = zclib.colors["blue01"],
	check = function(ent)
		return ent:IsOverHeating()
	end,
	func =  function(ply, ent)
		zrush.EventManager.HeatFix(ent)
	end
})

AddAction({
	name = zrush.language["Start"],
	icon = zrush.default_materials["zrush_start_icon"],
	color = zclib.colors["green01"],
	check = function(ent)
		return not ent:HasChaosEvent() and not ent:IsRunning()
	end,
	func =  function(ply, ent)
		if (not zclib.Player.IsOwner(ply, ent) and zrush.config.EquipmentSharing == false) then
			zclib.Notify(ply, zrush.language["YouDontOwnThis"], 1)
			return
		end
		ent:Toggle(ply)
	end
})

AddAction({
	name = zrush.language["Stop"],
	icon = zrush.default_materials["zrush_stop_icon"],
	color = zclib.colors["red01"],
	check = function(ent)
		return not ent:HasChaosEvent() and ent:IsRunning()
	end,
	func =  function(ply, ent)
		if (not zclib.Player.IsOwner(ply, ent) and zrush.config.EquipmentSharing == false) then
			zclib.Notify(ply, zrush.language["YouDontOwnThis"], 1)
			return
		end
		ent:Toggle(ply)
	end
})

if SERVER then

	local EntityActionClasses = {
		["zrush_drilltower"] = true,
		["zrush_burner"] = true,
		["zrush_pump"] = true,
		["zrush_refinery"] = true
	}

	local F = MutinyNet.Field
	MutinyNet.Receive("zrush_machine_Action", { F.Entity(EntityActionClasses), F.Int(16) }, function(ply, ent, actionID)
		if zclib.Player.Timeout(nil,ply) then return end


		zclib.Debug("ent " .. tostring(ent))
		zclib.Debug("actionID " .. tostring(actionID))

		if zclib.util.InDistance(ent:GetPos(), ply:GetPos(), 300) == false then
			zclib.Notify(ply, zrush.language["TooFarAway"], 1)
			return
		end

		local act = zrush.MachineActions[actionID]
		if not act then return end
		if act.check and not act.check(ent) then return end
		act.func(ply, ent)
	end, { rate = 5, burst = 10 })
end

