-- oink.industries
-- lua source: addons/mutiny/lua/zbot/controller/sh_controller.lua
zbf = zbf or {}
zbf.Controller = zbf.Controller or {}

function zbf.Controller.IsDisabled(Controller,ply)
	local result = hook.Run("zbf_Controller_DisableInteraction",Controller,ply)
	if result == nil then return false end
	return result
end

function zbf.Controller.GetNearDevices(Controller)
    if not IsValid(Controller) then return {} end
    local owner = Controller:CPPIGetOwner()
    local devices = {}
    for bot,_ in pairs(zbf.Bot.List) do
        if IsValid(bot) and bot:CPPIGetOwner() == owner and zclib.util.InDistance(Controller:GetPos(), bot:GetPos(), 500) then
            table.insert(devices,bot)
        end
    end
    return devices
end

local connectedDevicesCache = {}
local connectedDevicesCacheTick = 0

function zbf.Controller.GetConnectedDevices(Controller)
	if not IsValid(Controller) then return {} end

	local curTick = engine.TickCount()
	if curTick ~= connectedDevicesCacheTick then
		connectedDevicesCache = {}
		connectedDevicesCacheTick = curTick
	end

	local idx = Controller:EntIndex()
	if connectedDevicesCache[idx] then return connectedDevicesCache[idx] end

	local devices = {}
	for bot, _ in pairs(zbf.Bot.List) do
		if IsValid(bot) and bot:GetController() == Controller then
			devices[#devices + 1] = bot
		end
	end

	connectedDevicesCache[idx] = devices
	return devices
end

function zbf.Controller.GetTicksPerSecond(Controller)
	local count = 0

	for k, v in pairs(zbf.Controller.GetConnectedDevices(Controller)) do
		if IsValid(v) and zbf.Bot.IsLoaded(v) and zbf.Bot.IsWorking(v) then
			count = count + zbf.Bot.GetTicksPerSecond(v)
		end
	end

	return math.Round(count, 1)
end

function zbf.Controller.GetRandomWorkingBot(Controller)
	local validBots = {}

	for k, v in pairs(zbf.Controller.GetConnectedDevices(Controller)) do
		if IsValid(v) and zbf.Bot.IsWorking(v) then
			table.insert(validBots, v)
		end
	end

	validBots = zclib.table.randomize(validBots)

	return validBots[math.random(#validBots)]
end

function zbf.Controller.GetRandomBot(Controller)
	local validBots = {}

	for k, v in pairs(zbf.Controller.GetConnectedDevices(Controller)) do
		if IsValid(v) and (zbf.Bot.IsHighjacked(v) or not zbf.Bot.HasError(v)) then
			table.insert(validBots, v)
		end
	end

	validBots = zclib.table.randomize(validBots)

	return validBots[math.random(#validBots)]
end

function zbf.Controller.GetWalletSize(Controller, ply)
	if not IsValid(ply) then return 5000 end
	local size = zbf.config.Controller.wallet_size[zclib.Player.GetRank(ply)]
	if size == nil then size = zbf.config.Controller.wallet_size["default"] end
	if size == nil then size = 5000 end

	local result = hook.Run("zbf_Controller_GetWalletSize",Controller, ply,size)
	if result ~= nil then return result end

	return size
end

function zbf.Controller.GetBotLimit(Controller, ply)
	if not IsValid(ply) then return 20 end
	local limit = zbf.config.Controller.BotLimit[zclib.Player.GetRank(ply)]
	if limit == nil then limit = zbf.config.Controller.BotLimit["default"] end
	if limit == nil then limit = 20 end

	local result = hook.Run("zbf_Controller_GetBotLimit",Controller, ply,limit)
	if result ~= nil then return result end

	return limit
end

function zbf.Controller.GetBotCount(ply)
	local count = 0

	for bot, _ in pairs(zbf.Bot.List) do
		if IsValid(bot) and zclib.Player.IsOwner(ply, bot) then
			count = count + 1
		end
	end

	return count
end

function zbf.Controller.GetStatValue(Controller, key)
	local val = 0

	for k, v in pairs(zbf.Controller.GetConnectedDevices(Controller)) do
		if not IsValid(v) then continue end

		if not zbf.Bot.IsHighjacked(v) and zbf.Bot.HasError(v) then continue end

		local dat = zbf.Bot.GetData(v:GetBotID())
		if dat == nil then continue end
		if dat[key] == nil then continue end
		local stat = dat[key] * zbf.Bot.GetLevelPerformance(v)
		val = val + stat
	end

	return val
end

