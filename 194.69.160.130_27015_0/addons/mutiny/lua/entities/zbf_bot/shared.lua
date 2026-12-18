-- oink.industries
-- lua source: addons/mutiny/lua/entities/zbf_bot/shared.lua
ENT.Type                    = "anim"
ENT.Base                    = "base_anim"
ENT.AutomaticFrameAdvance   = false
ENT.PrintName               = "Bot"
ENT.Author                  = "ZeroChain"
ENT.Category                = "Zeros BotNet"
ENT.Spawnable               = false
ENT.AdminSpawnable          = false
ENT.Model                   = "models/zerochain/props_clickfarm/zcf_bot_lvl01.mdl"
ENT.RenderGroup             = RENDERGROUP_OPAQUE

function ENT:SetupDataTables()
	self:NetworkVar("Int", 0, "BotID")

	self:NetworkVar("Entity", 0, "Controller")

	self:NetworkVar("Int", 1, "ErrorType")

	self:NetworkVar("Int", 2, "ErrorStart")

	self:NetworkVar("Int",3, "ErrorTime")

	self:NetworkVar("Int", 4, "Level")
	self:NetworkVar("Int", 5, "XP")
	self:NetworkVar("Int", 6, "SellStart")

	if (SERVER) then
		self:SetBotID(1)
		self:SetController(NULL)
		self:SetErrorType(-1)
		self:SetErrorStart(-1)
		self:SetErrorTime(-1)
		self:SetLevel(1)
		self:SetXP(0)
		self:SetSellStart(0)
	end
end

function ENT:CanProperty(ply)
    return ply:IsSuperAdmin()
end

function ENT:CanTool(ply, tab, str)
    return ply:IsSuperAdmin()
end

function ENT:CanDrive(ply)
    return false
end

