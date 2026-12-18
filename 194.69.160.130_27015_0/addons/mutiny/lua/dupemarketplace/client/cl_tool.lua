-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/client/cl_tool.lua
DupeMarket.ToolPurchases = DupeMarket.ToolPurchases or {}

net.Receive("DupeMarket.ToolPurchases", function()
	DupeMarket.ToolPurchases = net.ReadTable()
	hook.Run("DupeMarket.ToolPurchasesReceived")
end)

net.Receive("DupeMarket.ToolLoaded", function()
	local name = net.ReadString()
	local entCount = net.ReadUInt(16)
	local constCount = net.ReadUInt(16)

	DupeMarket.NextToolLoad = CurTime() + (DupeMarket.Config.SpawnCooldown or 10)

	XeninUI:Notify("Loaded " .. name .. " into the dupe tool", NOTIFY_GENERIC, 5, XeninUI.Theme.Green)

	hook.Run("DupeMarket.ToolDupeLoaded", name, entCount, constCount)
end)

net.Receive("DupeMarket.ToolLoadFailed", function()
	local reason = net.ReadString()

	DupeMarket.NextToolLoad = 0

	XeninUI:Notify(reason, NOTIFY_ERROR, 8, XeninUI.Theme.Red)

	hook.Run("DupeMarket.ToolDupeLoadFailed", reason)
end)

function DupeMarket.RequestToolPurchases()
	net.Start("DupeMarket.RequestToolPurchases")
	net.SendToServer()
end

function DupeMarket.LoadToolDupe(purchaseId)
	net.Start("DupeMarket.ToolLoad")
	net.WriteUInt(purchaseId, 32)
	net.SendToServer()
end

function DupeMarket.LoadOwnToolDupe(listingId)
	net.Start("DupeMarket.ToolLoadOwn")
	net.WriteUInt(listingId, 32)
	net.SendToServer()
end

local function LoadNode(node)
	if node.MarketplacePurchaseId then
		DupeMarket.LoadToolDupe(node.MarketplacePurchaseId)
	elseif node.MarketplaceOwnListingId then
		DupeMarket.LoadOwnToolDupe(node.MarketplaceOwnListingId)
	end
end

local function PopulateMarketplaceFolder(folder)
	if not IsValid(folder) then return end

	for i = #folder.Files, 1, -1 do
		local f = folder.Files[i]
		if IsValid(f) then
			folder.Nodes = folder.Nodes - 1
			f:Remove()
		end
		table.remove(folder.Files, i)
	end

	for _, purchase in ipairs(DupeMarket.ToolPurchases) do
		local displayName = tostring(purchase.name)
		if purchase.own then
			displayName = displayName .. " [Yours]"
		elseif purchase.purchase_type == "rent" then
			local remaining = (tonumber(purchase.expires_at) or 0) - os.time()
			if remaining >= 3600 then
				displayName = displayName .. " [Rent: " .. math.floor(remaining / 3600) .. "h]"
			elseif remaining > 0 then
				displayName = displayName .. " [Rent: " .. math.max(1, math.floor(remaining / 60)) .. "m]"
			end
		end

		local node = folder:AddFile(displayName)
		if purchase.own then
			node.MarketplaceOwnListingId = tonumber(purchase.listing_id)
		else
			node.MarketplacePurchaseId = tonumber(purchase.id)
		end
		node.MarketplaceName = purchase.name
	end
end

local function InstallBrowserHandlers(canvas)
	if not canvas.DoNodeLeftClick_Original then
		canvas.DoNodeLeftClick_Original = canvas.DoNodeLeftClick
	end
	canvas.DoNodeLeftClick = function(self, node)
		if node.MarketplacePurchaseId or node.MarketplaceOwnListingId then
			if self.m_pSelectedItem == node and CurTime() - (self.LastClick or 0) <= 0.25 then
				LoadNode(node)
			else
				self:SetSelected(node)
			end
			self.LastClick = CurTime()
			return
		end

		if self.DoNodeLeftClick_Original then
			return self.DoNodeLeftClick_Original(self, node)
		end
	end

	if not canvas.DoNodeRightClick_Original then
		canvas.DoNodeRightClick_Original = canvas.DoNodeRightClick
	end
	canvas.DoNodeRightClick = function(self, node)
		if node.MarketplacePurchaseId or node.MarketplaceOwnListingId then
			self:SetSelected(node)
			local Menu = DermaMenu()
			Menu:AddOption("Load into Tool", function()
				LoadNode(node)
			end)
			Menu:Open()
			return
		end

		if node.IsMarketplace then
			self:SetSelected(node)
			local Menu = DermaMenu()
			Menu:AddOption("Browse Marketplace", function()
				RunConsoleCommand("dupemarketplace")
			end)
			Menu:AddOption("Refresh", function()
				DupeMarket.RequestToolPurchases()
			end)
			Menu:Open()
			return
		end

		if self.DoNodeRightClick_Original then
			return self.DoNodeRightClick_Original(self, node)
		end
	end
end

local function AddMarketplaceToFileBrowser()
	if not AdvDupe2 or not IsValid(AdvDupe2.FileBrowser) then return end
	if not AdvDupe2.FileBrowser.Browser then return end

	local canvas = AdvDupe2.FileBrowser.Browser.pnlCanvas
	if not canvas then return end

	hook.Add("DupeMarket.ToolPurchasesReceived", "DupeMarket.FileBrowser", function()
		PopulateMarketplaceFolder(DupeMarket.MarketplaceFolder)
	end)

	if IsValid(DupeMarket.MarketplaceFolder) then
		if canvas.DupeMarketHandlers ~= InstallBrowserHandlers then
			canvas.DupeMarketHandlers = InstallBrowserHandlers
			InstallBrowserHandlers(canvas)
			DupeMarket.RequestToolPurchases()
		end
		return
	end

	local folder = canvas:AddFolder("Marketplace Dupes")
	if not IsValid(folder) then return end

	folder.IsMarketplace = true
	folder.Icon:SetImage("icon16/cart.png")
	DupeMarket.MarketplaceFolder = folder

	canvas.DupeMarketHandlers = InstallBrowserHandlers
	InstallBrowserHandlers(canvas)
	DupeMarket.RequestToolPurchases()
end

AddMarketplaceToFileBrowser()

hook.Add("SpawnMenuOpen", "DupeMarket.FileBrowser", function()
	if IsValid(DupeMarket.MarketplaceFolder) and (DupeMarket.NextToolListRefresh or 0) <= CurTime() then
		DupeMarket.NextToolListRefresh = CurTime() + 30
		DupeMarket.RequestToolPurchases()
	end

	local attempts = 0
	timer.Create("DupeMarket.InjectFileBrowser", 0.3, 20, function()
		attempts = attempts + 1
		AddMarketplaceToFileBrowser()
		if IsValid(DupeMarket.MarketplaceFolder) or attempts >= 20 then
			timer.Remove("DupeMarket.InjectFileBrowser")
		end
	end)
end)

hook.Add("DupeMarket.FinishedLoading", "DupeMarket.FileBrowser", function()
	timer.Simple(2, AddMarketplaceToFileBrowser)
end)

hook.Add("DupeMarket.PurchaseResult", "DupeMarket.RefreshToolFolder", function(success)
	if success and IsValid(DupeMarket.MarketplaceFolder) then
		DupeMarket.RequestToolPurchases()
	end
end)

