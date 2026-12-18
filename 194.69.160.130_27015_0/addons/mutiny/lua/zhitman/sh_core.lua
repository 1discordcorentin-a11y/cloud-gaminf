-- oink.industries
-- lua source: addons/mutiny/lua/zhitman/sh_core.lua

local saveConfig = {}

zhits.defaults = zhits.defaults or {}

function zhits.registerConfigVariable(id, data)
	if not data.type or data.value == nil then
		for i = 1, 10 do
			print('CORRUPT CONFIG VARIABLE FOR ZHITS SYSTEM: ' .. id)
		end

		return
	end

	zhits.cfg[id] = {
		type = data.type,
		value = data.value,
		desc = data.desc,
		name = data.name,
		id = id
	}

	zhits.defaults[id] = data.value
end

if SERVER then

	hook.Add('Initialize', 'loadHitsConfig', function()
		local data = file.Read('zhits_config.txt', 'DATA')

		if not data then return end
		if data == '' then return end

		data = util.JSONToTable(data)

		for id, data in ipairs(data) do
			zhits.cfg[id] = {
				name = data.name,
				desc = data.desc,
				type = data.type,
				value = data.value
			}
		end
	end)
end

local HIT = {}
	HIT.__index = HIT

local function cfg(var)
	return (not var and zhits.cfg or zhits.cfg[var].value)
end

HIT_NO_REASON		= 0
HIT_COMPLETE 		= 1
HIT_MAN_DIED		= 2
HIT_MAN_ARRESTED		= 3
HIT_TARGET_DISCONNECTED	= 4
HIT_TARGET_DIED		= 5
HIT_REQUESTER_DISCONNECTED	= 6
HIT_TIME_RAN_OUT		= 7

local curID = 1

function zhits.registerHit(requester)
	local data 			= {
		requesterID		= (requester and requester:SteamID64() or nil),
		requester 		= (requester or nil),
		id			= curID
	}

	setmetatable(data, HIT)
	zhits.activeHits[#zhits.activeHits + 1] = data

	curID = curID + 1

	return data
end

function HIT:GetID()
	return self.id
end

function HIT:SetID(num)
	self.id = num
	return self
end

function HIT:GetRequester(id)
	return (IsValid(self.requester) and not id and self.requester or id and self.requesterID or nil)
end

function HIT:GetIndex()
	local activeHits = zhits.activeHits

	for i = 1, #activeHits do
		local hit = activeHits[i]

		if hit:GetID() == self:GetID() then
			return i
		end
	end

	return nil
end

function HIT:SetTarget(target)
	self.target = target

	hook.Run("OnHitPlaced", target, self:GetRequester())

	return self
end

function HIT:GetTarget()
	return (self.target and IsValid(self.target) and self.target or nil)
end

function HIT:SetOffer(offer)
	self.offer = offer
	return self
end

function HIT:GetOffer()
	return self.offer
end

function HIT:SetHitman(hitman)
	self.hitman = hitman
	return self
end

function HIT:GetHitman()
	return self.hitman
end

function HIT:GetHitmen()
	self.hitmen = self.hitmen or {}
	return self.hitmen
end

function HIT:AddHitman(hitman)
	if not IsValid(hitman) then return self end
	self.hitmen = self.hitmen or {}
	self.hitmen[hitman:SteamID64()] = true
	self.hitman = hitman
	return self
end

function HIT:RemoveHitman(hitman)
	if not IsValid(hitman) then return self end
	if self.hitmen then self.hitmen[hitman:SteamID64()] = nil end
	if self.hitman == hitman then self.hitman = nil end
	return self
end

function HIT:HasHitman(hitman)
	return IsValid(hitman) and self.hitmen ~= nil and self.hitmen[hitman:SteamID64()] == true
end

function HIT:SetIsAvailable(isAvailable)
	self.isAvailable = isAvailable
	return self
end

function HIT:GetIsAvailable()
	return self.isAvailable
end

function HIT:SetDesc(desc)
	if cfg 'hitDescriptions' then
		self.desc = desc
	end

	return self
end

function HIT:GetDesc()
	return self.desc
end

function HIT:Delete(reason)
	if not reason then reason = HIT_NO_REASON end

	local index = self:GetIndex()

	if SERVER then
		if self.hitmen then
			for sid in pairs(self.hitmen) do
				local hm = player.GetBySteamID64(sid)
				if IsValid(hm) then
					zhits.setHitTarget(hm, nil)
					if hm.currentHitID == self:GetID() then hm.currentHitID = nil end
				end
			end
		elseif self:GetHitman() then
			zhits.setHitTarget(self:GetHitman(), nil)
		end
	end

	local req, targ = self:GetRequester(), self:GetTarget()
	local hitman = self:GetHitman()

	table.remove(zhits.activeHits, index)

	if not self:GetIsRandom() then
		if SERVER and self:GetRequester() and IsValid(self:GetRequester()) then
			zhits.hitCount[self:GetRequester(true)] = (zhits.hitCount[self:GetRequester(true)] or 0) - 1

			if index then
				net.Start 'zhits.deleteHit'
					net.WriteInt(index, 32)
				net.Send(player.GetAll())
			end
		elseif not IsValid(self:GetRequester()) then
			zhits.hitCount[self:GetRequester(true)] = nil
		end
	end

	if SERVER and zhits.sendHitsToHitmen then
		zhits.sendHitsToHitmen()
	end

	hook.Run('OnHitDeleted', req, targ, reason, (hitman or nil))
end

function HIT:SetIsRandom()
	self.isRandom = true
	return self
end

function HIT:GetIsRandom()
	return (self.isRandom or false)
end

function HIT:SendToHitmen()
	if not SERVER then return end
	if not zhits.sendHitsToHitmen then return end

	zhits.sendHitsToHitmen()
end

function HIT:SendToHitman(hitman)
	if not SERVER then return end
	if not IsValid(hitman) then return end
	if not zhits.sendHitsToHitman then return end

	zhits.sendHitsToHitman(hitman)
end

local PLAYER = FindMetaTable 'Player'

function PLAYER:IsHitman()
    local data = string.Explode(',', cfg 'hitmanTeams')

    if self:getDarkRPVar("Hitman") then
        return true
    end

    if #data > 0 then
        for _, str in ipairs(data) do
            if not _G[str] then continue end

            if _G[str] == self:Team() then
                return true
            end
        end
    end

    return (self:isHitman() or false)
end

function PLAYER:HasHit()
	for _, data in ipairs(zhits.activeHits) do
		if data:GetTarget() == self then
			return true
		end
	end

	return false
end

function zhits.getHitmen()
	local pls = player.GetAll()
	local hitmen = {}

	for i = 1, #pls do
		local pl = pls[i]

		if pl:IsHitman() then
			table.insert(hitmen, pl)
		end
	end

	return hitmen
end

hook.Add("bLogs_FullyLoaded", "saport4hitsxd", function()
	if bLogs and SERVER then
		local MODULE = bLogs:Module()

		MODULE.Category = "General"
		MODULE.Name = "zHits"
		MODULE.Colour   = Color(255, 25, 25)

		MODULE:Hook("OnHitPlaced", "HitPlaced", function(pTarget, pRequester)
			MODULE:Log("A hit has been placed on " .. bLogs:FormatPlayer(pTarget) .. " by " .. (pRequester and IsValid(pRequester) and bLogs:FormatPlayer(pRequester) or "AUTOMATED"))
		end)

		MODULE:Hook("OnHitDeleted", "HitDeleted", function(pRequester, pTarget, REASON, pHitman)
			if REASON == HIT_COMPLETE then
				MODULE:Log("A hit on " .. bLogs:FormatPlayer(pTarget) .. " has just been completed" .. (pHitman and IsValid(pHitman) and " by " .. bLogs:FormatPlayer(pHitman) or ""))
			end
		end)

		bLogs:AddModule(MODULE)
	end
end)

if SERVER then
	for _, h in ipairs(zhits.activeHits or {}) do
		setmetatable(h, HIT)
		if h.hitman and not h.hitmen and IsValid(h.hitman) then
			h.hitmen = { [h.hitman:SteamID64()] = true }
		end
	end
end

