-- oink.industries
-- lua source: addons/mutiny/lua/loansys/networking/client.lua
LoanSys.Cache = LoanSys.Cache or {}

local function decodeStream(name, hookName, key)
	net.Receive(name, function()
		net.ReadStream(nil, function(data)
			local decoded = data and util.JSONToTable(data) or {l = {}}
			local list = decoded.l or {}
			LoanSys.Cache[key] = list
			hook.Run(hookName, list)
		end)
	end)
end

decodeStream("LoanSys.SendPlayers", "LoanSys.PlayersReceived", "Players")
decodeStream("LoanSys.SendOffersIn", "LoanSys.OffersInReceived", "OffersIn")
decodeStream("LoanSys.SendOffersOut", "LoanSys.OffersOutReceived", "OffersOut")
decodeStream("LoanSys.SendOutgoing", "LoanSys.OutgoingReceived", "Outgoing")
decodeStream("LoanSys.SendIncoming", "LoanSys.IncomingReceived", "Incoming")
decodeStream("LoanSys.SendBlacklist", "LoanSys.BlacklistReceived", "Blacklist")
decodeStream("LoanSys.SendUnboxInventory", "LoanSys.UnboxInventoryReceived", "UnboxInventory")

net.Receive("LoanSys.SendCreditReport", function()
	net.ReadStream(nil, function(data)
		local report = data and util.JSONToTable(data) or nil
		if not report then return end
		LoanSys.Cache.CreditReports = LoanSys.Cache.CreditReports or {}
		LoanSys.Cache.CreditReports[report.sid or "self"] = report
		hook.Run("LoanSys.CreditReportReceived", report)
	end)
end)

net.Receive("LoanSys.SendOfferInventory", function()
	net.ReadStream(nil, function(data)
		local payload = data and util.JSONToTable(data) or nil
		if not payload then return end
		hook.Run("LoanSys.OfferInventoryReceived", payload)
	end)
end)

net.Receive("LoanSys.SendSeizureInventory", function()
	net.ReadStream(nil, function(data)
		local payload = data and util.JSONToTable(data) or nil
		if not payload then return end
		hook.Run("LoanSys.SeizureInventoryReceived", payload)
	end)
end)

net.Receive("LoanSys.ClaimSeizureResult", function()
	local ok = net.ReadBool()
	local msg = net.ReadString()
	if ok then
		XeninUI:Notify("Items seized", NOTIFY_GENERIC, 4, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg ~= "" and msg or "Error", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end
	hook.Run("LoanSys.ClaimSeizureResult", ok)
end)

net.Receive("LoanSys.SendCreditSummary", function()
	net.ReadStream(nil, function(data)
		local payload = data and util.JSONToTable(data) or nil
		if not payload or not payload.l then return end
		LoanSys.Cache.CreditSummaries = LoanSys.Cache.CreditSummaries or {}
		for _, summary in ipairs(payload.l) do
			LoanSys.Cache.CreditSummaries[summary.sid] = summary
			hook.Run("LoanSys.CreditSummaryReceived", summary)
		end
	end)
end)

local function notifyResult(ok, msg, successText)
	if ok then
		XeninUI:Notify(successText or "Success", NOTIFY_GENERIC, 4, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg ~= "" and msg or "Error", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end
end

net.Receive("LoanSys.CreateOfferResult", function()
	local ok = net.ReadBool()
	local msg = net.ReadString()
	notifyResult(ok, msg, "Offer sent")
	hook.Run("LoanSys.CreateOfferResult", ok)
end)

net.Receive("LoanSys.CancelOfferResult", function()
	local ok = net.ReadBool()
	local msg = net.ReadString()
	notifyResult(ok, msg, "Offer cancelled")
	hook.Run("LoanSys.CancelOfferResult", ok)
end)

net.Receive("LoanSys.AcceptOfferResult", function()
	local ok = net.ReadBool()
	local msg = net.ReadString()
	notifyResult(ok, msg, "Loan accepted")
	hook.Run("LoanSys.AcceptOfferResult", ok)
end)

net.Receive("LoanSys.DeclineOfferResult", function()
	local ok = net.ReadBool()
	local msg = net.ReadString()
	notifyResult(ok, msg, "Offer declined")
	hook.Run("LoanSys.DeclineOfferResult", ok)
end)

net.Receive("LoanSys.PrepayLoanResult", function()
	local ok = net.ReadBool()
	if ok then
		local amt = net.ReadDouble()
		XeninUI:Notify("Paid off loan for " .. DarkRP.formatMoney(amt), NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
	else
		local msg = net.ReadString()
		XeninUI:Notify(msg ~= "" and msg or "Error", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end
	hook.Run("LoanSys.PrepayLoanResult", ok)
end)

net.Receive("LoanSys.PayNowResult", function()
	local ok = net.ReadBool()
	if ok then
		local amt = net.ReadDouble()
		XeninUI:Notify("Paid " .. DarkRP.formatMoney(amt) .. " towards your loan", NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
		hook.Run("LoanSys.PayNowResult", true, amt)
	else
		local msg = net.ReadString()
		XeninUI:Notify(msg ~= "" and msg or "Error", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		hook.Run("LoanSys.PayNowResult", false, msg)
	end
end)

net.Receive("LoanSys.JoinSummary", function()
	net.ReadStream(nil, function(data)
		local summary = data and util.JSONToTable(data) or nil
		if not summary then return end
		LoanSys.Cache.JoinSummary = summary
		hook.Run("LoanSys.JoinSummaryReceived", summary)

		local arrears = tonumber(summary.arrears) or 0
		local strikes = tonumber(summary.strikes) or 0
		if arrears > 0 or strikes > 0 then
			local threshold = tonumber(summary.threshold) or 0
			XeninUI:Notify("LOAN: you owe " .. DarkRP.formatMoney(arrears) .. ", " .. strikes .. " of " .. threshold .. " payments missed - type !loan", NOTIFY_ERROR, 10, XeninUI.Theme.Red)
		else
			local per = tonumber(summary.per_payment) or 0
			local secs = math.max(0, (tonumber(summary.next_charge_at) or 0) - os.time())
			local due = "now"
			if secs > 0 then
				due = "in " .. ((LoanSys.UI and LoanSys.UI.RelativeTime) and LoanSys.UI.RelativeTime(secs) or math.floor(secs / 3600) .. "h")
			end
			XeninUI:Notify("LOAN: next payment " .. DarkRP.formatMoney(per) .. " due " .. due, NOTIFY_GENERIC, 8, Color(150, 155, 165))
		end
	end)
end)

net.Receive("LoanSys.SendBalance", function()
	local balance = net.ReadDouble()
	LoanSys.Cache.Balance = balance
	hook.Run("LoanSys.BalanceReceived", balance)
end)

net.Receive("LoanSys.WithdrawResult", function()
	local ok = net.ReadBool()
	if ok then
		local amt = net.ReadDouble()
		XeninUI:Notify("Withdrew " .. DarkRP.formatMoney(amt), NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
		LoanSys.Cache.Balance = 0
		hook.Run("LoanSys.BalanceReceived", 0)
	else
		local msg = net.ReadString()
		XeninUI:Notify(msg ~= "" and msg or "Error", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end
	hook.Run("LoanSys.WithdrawResult", ok)
end)

net.Receive("LoanSys.AdminResult", function()
	local ok = net.ReadBool()
	local msg = net.ReadString()
	notifyResult(ok, msg, msg)
	hook.Run("LoanSys.AdminResult", ok)
end)

net.Receive("LoanSys.AdminSkipPaymentResult", function()
	local ok = net.ReadBool()
	local msg = net.ReadString()
	notifyResult(ok, msg, msg)
	hook.Run("LoanSys.AdminSkipPaymentResult", ok)
end)

net.Receive("LoanSys.LoanUpdated", function()
	hook.Run("LoanSys.LoanUpdated")
end)

net.Receive("LoanSys.OfferReceived", function()
	local lender = net.ReadString()
	local principal = net.ReadDouble()
	if principal > 0 then
		XeninUI:Notify(lender .. " offered you a loan of " .. DarkRP.formatMoney(principal), NOTIFY_GENERIC, 8, XeninUI.Theme.Primary)
	else
		XeninUI:Notify(lender, NOTIFY_GENERIC, 6, XeninUI.Theme.Primary)
	end
	hook.Run("LoanSys.OfferReceived")
end)

net.Receive("LoanSys.Blacklisted", function()
	local reason = net.ReadString()
	XeninUI:Notify("Blacklisted from loans: " .. reason, NOTIFY_ERROR, 12, XeninUI.Theme.Red)
	hook.Run("LoanSys.Blacklisted", reason)
end)

net.Receive("LoanSys.SendBanStatus", function()
	local banned = net.ReadBool()
	LoanSys.Cache.Banned = banned
	hook.Run("LoanSys.BanStatusReceived", banned)
end)

net.Receive("LoanSys.Error", function()
	XeninUI:Notify(net.ReadString(), NOTIFY_ERROR, 5, XeninUI.Theme.Red)
end)

local function OpenMenu()
	if IsValid(LoanSys.Frame) then return end

	local frame = vgui.Create("LoanSys.Frame")
	local w, h
	if LoanSys.UI and LoanSys.UI.FrameSize then
		w, h = LoanSys.UI.FrameSize()
	else
		w = math.min(ScrW(), 1180)
		h = math.min(ScrH(), 800)
	end
	frame:SetSize(w, h)
	frame:Center()
	frame:MakePopup()
	frame:SetTitle(LoanSys.Config.MenuTitle)
end

net.Receive("LoanSys.Menu", OpenMenu)
concommand.Add("loansys", OpenMenu)

