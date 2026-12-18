-- oink.industries
-- lua source: addons/mutiny/lua/zbot/bot/sh_bot.lua
zbf = zbf or {}
zbf.Bot = zbf.Bot or {}

zbf.config.Bots = zbf.config.Bots or {}
zbf.config.Bots_ListID = zbf.config.Bots_ListID or {}

timer.Simple(0, function()
	zbf.Bot.CalculateTickLimits()
	zbf.Bot.PrecacheModels()

	if CLIENT then
		for k, v in pairs(zbf.config.Bots) do
			if v == nil then continue end
			if v.material == nil then continue end

			zclib.Imgur.GetMaterial(tostring(v.material.imgur_url or ""), function(result)
				zclib.Imgur.GetMaterial(tostring(v.material.logo_url or ""), function(result)
					zclib.Imgur.GetMaterial(tostring(v.material.em_url or ""), function(result)
						zbf.Bot.GetMaterial("zbf_bot_paint_mat_" .. v.uniqueid, v)
					end)
				end)
			end)
		end
	end
end)

function zbf.Bot.GetListID(UniqueID)
    return zbf.config.Bots_ListID[UniqueID]
end

function zbf.Bot.GetData(UniqueID)
    if UniqueID == nil then return end

    if zbf.config.Bots[UniqueID] then return zbf.config.Bots[UniqueID] end

    local id = zbf.Bot.GetListID(UniqueID)
    if UniqueID and id and zbf.config.Bots[id] then
        return zbf.config.Bots[id]
    end
end

function zbf.Bot.GetID(ListID)
    return zbf.Bot.GetData(ListID).uniqueid
end

function zbf.Bot.IsLoaded(Bot)
	local dat = zbf.Bot.GetData(Bot:GetBotID())
	return dat ~= nil
end

function zbf.Bot.VerifyData(Data)
	local BotData = table.Copy(Data)

	if BotData.uniqueid then BotData.uniqueid = tostring(BotData.uniqueid) end

	BotData.name = BotData.name or "Bot Name"

	BotData.mdl = BotData.mdl or "models/zerochain/props_clickfarm/zcf_bot_lvl01.mdl"
	BotData.health = BotData.health or 25
	BotData.price = BotData.price or 100

	BotData.tps = BotData.tps or 1
	BotData.attack = BotData.attack or 0
	BotData.defense = BotData.defense or 0
	BotData.neuro = BotData.neuro or 0

	BotData.repaircost = BotData.repaircost or 1

	BotData.ranks = BotData.ranks or {}
	BotData.jobs = BotData.jobs or {}

	if BotData.material == nil then BotData.material = {} end

	BotData.material.id = BotData.material.id or 0

	BotData.material.diff = BotData.material.diff or "zerochain/props_clickfarm/bot/zcf_bot_mat01_diff"
	BotData.material.nrm = BotData.material.nrm or "zerochain/props_clickfarm/bot/zcf_bot_mat01_nrm"

	BotData.material.color = BotData.material.color or color_white
	BotData.material.spec_color = BotData.material.spec_color or color_black
	BotData.material.reflection = BotData.material.reflection or 0
	BotData.material.fresnel = BotData.material.fresnel or 0

	BotData.material.imgur_color = BotData.material.imgur_color or color_white
	BotData.material.imgur_blendmode = BotData.material.imgur_blendmode or 0
	BotData.material.imgur_url = BotData.material.imgur_url or ""
	BotData.material.imgur_x = BotData.material.imgur_x or 0
	BotData.material.imgur_y = BotData.material.imgur_y or 0
	BotData.material.imgur_scale = BotData.material.imgur_scale or 1

	BotData.material.logo_color = BotData.material.logo_color or color_white
	BotData.material.logo_blendmode = BotData.material.logo_blendmode or 0
	BotData.material.logo_url = BotData.material.logo_url or ""
	BotData.material.logo_x = BotData.material.logo_x or 0.77
	BotData.material.logo_y = BotData.material.logo_y or 0.59
	BotData.material.logo_scale = BotData.material.logo_scale or 0.11
	BotData.material.logo_rotation = BotData.material.logo_rotation or 90

	BotData.material.em_strength = BotData.material.em_strength or 0
	BotData.material.em_color = BotData.material.em_color or color_black
	BotData.material.em_url = BotData.material.em_url or ""
	BotData.material.em_x = BotData.material.em_x or 0
	BotData.material.em_y = BotData.material.em_y or 0
	BotData.material.em_scale = BotData.material.em_scale or 1

	return BotData
end

local tick_min
local tick_max
function zbf.Bot.CalculateTickLimits()
    for k,v in pairs(zbf.config.Bots) do
        if tick_min == nil then tick_min = v.tps end
        if v.tps < tick_min then tick_min = v.tps end

        if tick_max == nil then tick_max = v.tps end
        if v.tps > tick_max then tick_max = v.tps end
    end
end
zbf.Bot.CalculateTickLimits()

function zbf.Bot.PrecacheModels()
    for k,v in pairs(zbf.config.Bots) do
        if v and v.mdl then util.PrecacheModel(v.mdl) end
    end
end
zbf.Bot.PrecacheModels()

function zbf.Bot.GetName(Bot)
    local dat = zbf.Bot.GetData(Bot:GetBotID())
    return dat.name
end

function zbf.Bot.GetColor(Bot)
    local dat = zbf.Bot.GetData(Bot:GetBotID())
    return dat.material.color or dat.material.spec_color
end

function zbf.Bot.GetTicksPerSecond(Bot)
    local dat = zbf.Bot.GetData(Bot:GetBotID())
    return dat.tps * zbf.Bot.GetLevelPerformance(Bot)
end

function zbf.Bot.GetSpeed(Bot)
    return math.Clamp((1 / tick_max) * zbf.Bot.GetTicksPerSecond(Bot),0,1)
end

function zbf.Bot.HasError(Bot)
    return Bot:GetErrorType() > 0
end

function zbf.Bot.IsHighjacked(Bot)
    return Bot:GetErrorType() == ZBF_ERRORTYPE_HIGHJACK
end

function zbf.Bot.IsConnected(Bot)
    local controller = Bot:GetController()
    if not IsValid(controller) then return false end
    return true
end

function zbf.Bot.IsIdle(Bot)
    local controller = Bot:GetController()
    if not IsValid(controller) then return false end
    local JobID = controller:GetJobID()
    if JobID >= 0 then return false end
    if zbf.config.Jobs[JobID] then return false end
    return true
end

function zbf.Bot.IsWorking(Bot)

    if not zbf.Bot.IsHighjacked(Bot) and zbf.Bot.HasError(Bot) then return false end

    local controller = Bot:GetController()
    if not IsValid(controller) then return false end
    local JobID = controller:GetJobID()
    if JobID <= 0 then return false end
    if zbf.config.Jobs[JobID] == nil then return false end
	if not zbf.Bot.IsCompatible(Bot, JobID) then return false end
    return true
end

function zbf.Bot.IsNeuroBot(Bot)
	local dat = zbf.Bot.GetData(Bot:GetBotID())
	if not dat then return end
	return dat.neuro and dat.neuro > 0
end

function zbf.Bot.IsCompatible(Bot, JobID)
	return true
end

function zbf.Bot.GetStateColor(Bot, JobID)
	if zbf.Bot.HasError(Bot) then return zbf.Bot.GetErrorColor(Bot:GetErrorType()) end
	if not zbf.Bot.IsCompatible(Bot, JobID) then return zclib.colors["white_a5"] end
	return zbf.colors["green01"]
end

function zbf.Bot.GetPrice(BotID)
	local dat = zbf.Bot.GetData(BotID)
	return dat.price or 100
end

function zbf.Bot.CanBuy_JobRestriction(ply, BotID)
	local dat = zbf.Bot.GetData(BotID)

	local isScammer = zbf.IsScammer(ply)
	local isCyberDefender = zbf.IsCyberDefender(ply)
	local isCryptoMiner = zbf.IsCryptoMiner(ply)

	local jobCheckPassed = zclib.Player.JobCheck(ply, dat.jobs)

	local _, shouldHide = hook.Run("zbf_Bot_CanBuy", ply, BotID)
	if shouldHide == true then
		return false
	end

	return jobCheckPassed or (isScammer and dat.jobs["Scammer"]) or (isCyberDefender and dat.jobs["Cyber Defender"]) or (isCryptoMiner and dat.jobs["Crypto Miner"])
end

function zbf.Bot.CanBuy(ply,BotID)
	local dat = zbf.Bot.GetData(BotID)

	local isScammer = zbf.IsScammer(ply)
	local isCyberDefender = zbf.IsCyberDefender(ply)
	local isCryptoMiner = zbf.IsCryptoMiner(ply)

	local overwrite = hook.Run("zbf_Bot_CanBuy",ply,BotID)
	if overwrite ~= nil then return overwrite end

	if dat.ranks and not zclib.Player.RankCheck(ply,dat.ranks) then return false end

	if dat.jobs and not ((isScammer and dat.jobs["Scammer"]) or (isCyberDefender and dat.jobs["Cyber Defender"]) or (isCryptoMiner and dat.jobs["Crypto Miner"]) or zclib.Player.JobCheck(ply, dat.jobs)) then return false end

	return true
end

for k,v in pairs(zbf.config.Bots) do zbf.config.Bots[k] = zbf.Bot.VerifyData(v) end

function zbf.Bot.GetRepairCost(BotID)
	local dat = zbf.Bot.GetData(BotID)
	if not dat then return 1 end
	return dat.repaircost or 1
end

