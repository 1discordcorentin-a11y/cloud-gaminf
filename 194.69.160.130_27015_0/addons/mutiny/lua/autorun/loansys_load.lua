-- oink.industries
-- lua source: addons/mutiny/lua/autorun/loansys_load.lua
LoanSys = LoanSys or {}
LoanSys.Config = LoanSys.Config or {}
LoanSys.Database = LoanSys.Database or {}

function LoanSys:IncludeClient(path)
	if CLIENT then
		include("loansys/" .. path .. ".lua")
	end

	if SERVER then
		AddCSLuaFile("loansys/" .. path .. ".lua")
	end
end

function LoanSys:IncludeServer(path)
	if SERVER then
		include("loansys/" .. path .. ".lua")
	end
end

function LoanSys:IncludeShared(path)
	self:IncludeServer(path)
	self:IncludeClient(path)
end

local function Load()
	LoanSys:IncludeShared("config")

	LoanSys:IncludeServer("database/database")

	LoanSys:IncludeServer("server/sv_locks")
	LoanSys:IncludeServer("server/sv_blacklist")
	LoanSys:IncludeServer("server/sv_payouts")
	LoanSys:IncludeServer("server/sv_escrow")
	LoanSys:IncludeServer("server/sv_loans")
	LoanSys:IncludeServer("server/sv_credit")

	LoanSys:IncludeServer("networking/server")
	LoanSys:IncludeClient("networking/client")

	LoanSys:IncludeClient("ui/theme")
	LoanSys:IncludeClient("ui/menu")
	LoanSys:IncludeClient("ui/make_offer_row")
	LoanSys:IncludeClient("ui/make_offer")
	LoanSys:IncludeClient("ui/collateral_picker")
	LoanSys:IncludeClient("ui/offers_in_row")
	LoanSys:IncludeClient("ui/offers_out_row")
	LoanSys:IncludeClient("ui/offers")
	LoanSys:IncludeClient("ui/outgoing_row")
	LoanSys:IncludeClient("ui/incoming_row")
	LoanSys:IncludeClient("ui/loans")
	LoanSys:IncludeClient("ui/credit")
	LoanSys:IncludeClient("ui/admin_row")
	LoanSys:IncludeClient("ui/admin")

	MsgC(XeninUI.Theme.Green, "[LoanSys] Loaded Loan System\n")

	LoanSys.FinishedLoading = true
	hook.Run("LoanSys.FinishedLoading")
end

if XeninUI then
	Load()
else
	hook.Add("XeninUI.Loaded", "LoanSys", Load)
end

