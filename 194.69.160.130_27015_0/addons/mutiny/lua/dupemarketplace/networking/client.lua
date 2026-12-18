-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/networking/client.lua
local IsValid = IsValid

DupeMarket.CachedListings = DupeMarket.CachedListings or {}
DupeMarket.CachedPurchases = DupeMarket.CachedPurchases or {}
DupeMarket.CachedMyListings = DupeMarket.CachedMyListings or {}

net.Receive("DupeMarket.SendListings", function()
	local filter = net.ReadString()
	net.ReadStream(nil, function(data)
		local decoded = data and util.JSONToTable(data) or {l = {}}
		local listings = decoded.l or {}
		DupeMarket.CachedListings[filter] = listings
		hook.Run("DupeMarket.ListingsReceived", filter, listings)
	end)
end)

net.Receive("DupeMarket.SendShopHome", function()
	net.ReadStream(nil, function(data)
		if not data or data == "" then return end
		local decoded = util.JSONToTable(data) or {}
		local p, t, r = decoded.p or {}, decoded.t or {}, decoded.r or {}
		DupeMarket.CachedShopHome = {p = p, t = t, r = r}
		hook.Run("DupeMarket.ShopHomeReceived", p, t, r)
	end)
end)

net.Receive("DupeMarket.SendBrowse", function()
	net.ReadStream(nil, function(data)
		local decoded = data and util.JSONToTable(data) or {}
		hook.Run("DupeMarket.BrowseReceived", decoded.l or {}, tonumber(decoded.total) or 0, tonumber(decoded.page) or 1, tonumber(decoded.perPage) or 60, decoded.sort or "newest")
	end)
end)

net.Receive("DupeMarket.SendSellers", function()
	net.ReadStream(nil, function(data)
		local decoded = data and util.JSONToTable(data) or {}
		DupeMarket.CachedSellers = decoded.s or {}
		hook.Run("DupeMarket.SellersReceived", DupeMarket.CachedSellers)
	end)
end)

net.Receive("DupeMarket.SendDetail", function()
	local hasPurchased, hasReviewed
	net.ReadStream(nil, function(data)
		local decoded = data and util.JSONToTable(data) or {}
		hook.Run("DupeMarket.DetailReceived", decoded.l or {}, decoded.r or {}, hasPurchased, hasReviewed)
	end)
	hasPurchased = net.ReadBool()
	hasReviewed = net.ReadBool()
end)

net.Receive("DupeMarket.UploadResult", function()
	local success = net.ReadBool()
	local msg = net.ReadString()

	if success then
		XeninUI:Notify("Listing submitted for review!", NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.UploadResult", success, msg)
end)

net.Receive("DupeMarket.PurchaseResult", function()
	local success = net.ReadBool()
	local msg = net.ReadString()

	if success then
		XeninUI:Notify("Purchase successful!", NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.PurchaseResult", success, msg)
end)

net.Receive("DupeMarket.RentResult", function()
	local success = net.ReadBool()
	local msg = net.ReadString()

	if success then
		XeninUI:Notify("Rental successful!", NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.RentResult", success, msg)
end)

net.Receive("DupeMarket.SendPurchases", function()
	net.ReadStream(nil, function(data)
		local decoded = data and util.JSONToTable(data) or {p = {}}
		local purchases = decoded.p or {}
		DupeMarket.CachedPurchases = purchases
		hook.Run("DupeMarket.PurchasesReceived", purchases)
	end)
end)

net.Receive("DupeMarket.SendMyListings", function()
	net.ReadStream(nil, function(data)
		local decoded = data and util.JSONToTable(data) or {l = {}}
		local listings = decoded.l or {}
		DupeMarket.CachedMyListings = listings
		hook.Run("DupeMarket.MyListingsReceived", listings)
	end)
end)

net.Receive("DupeMarket.EditListingResult", function()
	local success = net.ReadBool()
	local listingId = net.ReadUInt(32)
	local msg = net.ReadString()

	if success then
		XeninUI:Notify("Listing updated", NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.EditListingResult", success, listingId)
end)

net.Receive("DupeMarket.SetListedResult", function()
	local success = net.ReadBool()
	local listed = net.ReadBool()
	local msg = net.ReadString()

	if success then
		XeninUI:Notify(listed and "Listing is live again" or "Listing hidden from the market", NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.SetListedResult", success, listed)
end)

net.Receive("DupeMarket.ReplaceFileResult", function()
	local success = net.ReadBool()
	local msg = net.ReadString()

	if success then
		XeninUI:Notify("New file uploaded, waiting for approval", NOTIFY_GENERIC, 6, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.ReplaceFileResult", success, msg)
end)

net.Receive("DupeMarket.ReplyReviewResult", function()
	local success = net.ReadBool()
	local listingId = net.ReadUInt(32)
	local msg = net.ReadString()

	if success then
		XeninUI:Notify("Reply saved", NOTIFY_GENERIC, 4, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.ReplyReviewResult", success, listingId)
end)

net.Receive("DupeMarket.SendBanList", function()
	net.ReadStream(nil, function(data)
		local decoded = data and util.JSONToTable(data) or {b = {}}
		hook.Run("DupeMarket.BanListReceived", decoded.b or {})
	end)
end)

net.Receive("DupeMarket.UnbanResult", function()
	local success = net.ReadBool()
	local msg = net.ReadString()

	if success then
		XeninUI:Notify(msg, NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.UnbanResult", success)
end)

net.Receive("DupeMarket.MarketUnbanned", function()
	XeninUI:Notify("Your marketplace posting ban has been lifted", NOTIFY_GENERIC, 10, XeninUI.Theme.Green)
end)

net.Receive("DupeMarket.DeleteListingResult", function()
	local success = net.ReadBool()
	local msg = net.ReadString()

	if success then
		XeninUI:Notify("Listing deleted", NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.DeleteListingResult", success)
end)

net.Receive("DupeMarket.SpawnResult", function()
	local success = net.ReadBool()
	local msg = net.ReadString()

	if success then
		XeninUI:Notify("Dupe spawned!", NOTIFY_GENERIC, 3, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.SpawnResult", success, msg)
end)

net.Receive("DupeMarket.ReviewResult", function()
	local success = net.ReadBool()
	local msg = net.ReadString()

	if success then
		XeninUI:Notify("Review submitted!", NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.ReviewResult", success)
end)

net.Receive("DupeMarket.SendReviews", function()
	local reviews = net.ReadTable()
	hook.Run("DupeMarket.ReviewsReceived", reviews)
end)

net.Receive("DupeMarket.SendBalance", function()
	local balance = net.ReadUInt(32)
	DupeMarket.PendingBalance = balance
	hook.Run("DupeMarket.BalanceReceived", balance)
end)

net.Receive("DupeMarket.WithdrawResult", function()
	local success = net.ReadBool()

	if success then
		local amount = net.ReadUInt(32)
		local amtStr = DarkRP and DarkRP.formatMoney(amount) or "$" .. amount
		XeninUI:Notify("Withdrawn " .. amtStr .. "!", NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
		DupeMarket.PendingBalance = 0
		hook.Run("DupeMarket.BalanceReceived", 0)
	else
		local msg = net.ReadString()
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end
end)

net.Receive("DupeMarket.Error", function()
	local msg = net.ReadString()
	XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
end)

net.Receive("DupeMarket.SendQueue", function()
	net.ReadStream(nil, function(data)
		local decoded = data and util.JSONToTable(data) or {l = {}}
		hook.Run("DupeMarket.QueueReceived", decoded.l or {})
	end)
end)

net.Receive("DupeMarket.AdminResult", function()
	local success = net.ReadBool()
	local listingId = net.ReadUInt(32)
	local msg = net.ReadString()

	if success then
		XeninUI:Notify(msg, NOTIFY_GENERIC, 5, XeninUI.Theme.Green)
	else
		XeninUI:Notify(msg, NOTIFY_ERROR, 5, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.AdminResult", success, listingId)
end)

net.Receive("DupeMarket.ListingStatusUpdate", function()
	local listingId = net.ReadUInt(32)
	local status = net.ReadString()
	local reason = net.ReadString()

	if status == "approved" then
		XeninUI:Notify("Your listing has been approved!", NOTIFY_GENERIC, 8, XeninUI.Theme.Green)
	elseif status == "denied" then
		XeninUI:Notify("Listing denied: " .. reason, NOTIFY_ERROR, 10, XeninUI.Theme.Red)
	end

	hook.Run("DupeMarket.ListingStatusUpdate", listingId, status, reason)
end)

net.Receive("DupeMarket.StaffNotify", function()
	local msg = net.ReadString()
	local pending = net.ReadUInt(16) or 0

	local text = msg
	if pending > 0 then
		text = text .. " (" .. pending .. " waiting)"
	end

	XeninUI:Notify(text, NOTIFY_GENERIC, 8, XeninUI.Theme.Accent)

	hook.Run("DupeMarket.StaffNotify", msg, pending)
end)

net.Receive("DupeMarket.MarketBanned", function()
	local reason = net.ReadString()
	local duration = net.ReadUInt(32)
	local days = math.ceil(duration / 86400)

	XeninUI:Notify("You have been banned from posting for " .. days .. " day(s): " .. reason, NOTIFY_ERROR, 15, XeninUI.Theme.Red)
end)

net.Receive("DupeMarket.SendBanStatus", function()
	local banned = net.ReadBool()
	local reason, expiresAt = "", 0
	if banned then
		reason = net.ReadString()
		expiresAt = net.ReadUInt(32)
	end
	hook.Run("DupeMarket.BanStatusReceived", banned, reason, expiresAt)
end)

local function OpenMenu()
	if IsValid(DupeMarket.Frame) then
		if DupeMarket.Frame.DMReady then
			if MutinyWindows and MutinyWindows.IsPiP and MutinyWindows.IsPiP(DupeMarket.Frame) then
				MutinyWindows.ExitPiP(DupeMarket.Frame)
			end

			DupeMarket.Frame:SetVisible(true)
			DupeMarket.Frame:MakePopup()
			return
		end

		DupeMarket.Frame:Remove()
		DupeMarket.Frame = nil
	end

	local frame = vgui.Create("DupeMarket.Frame")
	if not IsValid(frame) then return end
	local UI = DupeMarket.UI
	frame:SetSize(UI.FrameSize())
	frame:Center()
	frame:MakePopup()
	frame:SetTitle(DupeMarket.Config.MenuTitle)
	if frame.SetSizable then frame:SetSizable(true) end
	if frame.SetMinimumSize then frame:SetMinimumSize(UI.Scale(900), UI.Scale(600)) end
	frame.DMReady = true
end

DupeMarket.OpenMenu = OpenMenu

net.Receive("DupeMarket.Menu", OpenMenu)
concommand.Add("dupemarketplace", OpenMenu)

