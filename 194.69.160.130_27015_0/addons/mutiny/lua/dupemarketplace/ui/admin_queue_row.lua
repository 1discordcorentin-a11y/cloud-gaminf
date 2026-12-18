-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/admin_queue_row.lua
local PANEL = {}
local UI = DupeMarket.UI

function PANEL:Init()
	self.Listing = {}
	self.Pending = false
	self.PendingUntil = 0

	local btnRow = self:Add("DPanel")
	btnRow:Dock(RIGHT)
	btnRow:SetWide(UI.Scale(384))
	btnRow:SetPaintBackground(false)
	self.BtnRow = btnRow

	local btnH = UI.Scale(32)
	local padV = math.floor((UI.Scale(90) - btnH) / 2)

	self.ApproveBtn = UI.SmallBtn(btnRow, "Approve", UI.Colors.Green, function()
		if self.Pending then return end
		local lid = tonumber(self.Listing.id)
		if not lid then return end
		self:SetPending(true)
		net.Start("DupeMarket.AdminApprove")
		net.WriteUInt(lid, 32)
		net.SendToServer()
	end)
	self.ApproveBtn:Dock(RIGHT)
	self.ApproveBtn:DockMargin(UI.Scale(6), padV, UI.Scale(10), padV)
	self.ApproveBtn:SetWide(UI.Scale(86))

	local approvePaint = self.ApproveBtn.Paint
	self.ApproveBtn.Paint = function(pnl, w, h)
		if self.Pending and CurTime() > self.PendingUntil then
			self:SetPending(false)
		end
		if self.Pending then
			XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, UI.Colors.Well)
			XeninUI:DrawLoadingCircle(w / 2, h / 2, UI.Scale(18))
			return
		end
		approvePaint(pnl, w, h)
	end

	self.DenyBtn = UI.SmallBtn(btnRow, "Deny", UI.Colors.Red, function()
		if self.Pending then return end
		local lid = tonumber(self.Listing.id)
		if not lid then return end
		local popup = vgui.Create("DupeMarket.DenyPopup")
		popup:SetListingId(lid)
	end)
	self.DenyBtn:Dock(RIGHT)
	self.DenyBtn:DockMargin(UI.Scale(6), padV, 0, padV)
	self.DenyBtn:SetWide(UI.Scale(66))

	local denyPaint = self.DenyBtn.Paint
	self.DenyBtn.Paint = function(pnl, w, h)
		if self.Pending then
			XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, UI.Colors.Well)
			draw.SimpleText(pnl.Label, "DupeMarket.14", w / 2, h / 2, ColorAlpha(UI.Colors.Red, 90), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			return
		end
		denyPaint(pnl, w, h)
	end

	self.SpawnBtn = UI.SmallBtn(btnRow, "Load to Tool", UI.Colors.Gold, function()
		local lid = tonumber(self.Listing.id)
		if not lid then return end
		net.Start("DupeMarket.AdminSpawnRequest")
		net.WriteUInt(lid, 32)
		net.SendToServer()
		if IsValid(DupeMarket.Frame) then DupeMarket.Frame:SetVisible(false) end
		RunConsoleCommand("gmod_tool", "advdupe2")
		RunConsoleCommand("lastinv")
	end)
	self.SpawnBtn:Dock(RIGHT)
	self.SpawnBtn:DockMargin(UI.Scale(6), padV, 0, padV)
	self.SpawnBtn:SetWide(UI.Scale(108))

	self.PreviewBtn = UI.SmallBtn(btnRow, "Preview", UI.Accent(), function()
		local models = {}
		if isstring(self.Listing.thumbnail_models) then
			models = util.JSONToTable(self.Listing.thumbnail_models) or {}
		end
		if #models > 0 then
			local viewer = vgui.Create("DupeMarket.PreviewViewer")
			viewer:SetModels(models)
		else
			XeninUI:Notify("No preview available", NOTIFY_ERROR, 3, XeninUI.Theme.Red)
		end
	end)
	self.PreviewBtn:Dock(RIGHT)
	self.PreviewBtn:DockMargin(UI.Scale(6), padV, 0, padV)
	self.PreviewBtn:SetWide(UI.Scale(82))
end

function PANEL:SetListing(listing)
	self.Listing = listing
end

function PANEL:SetPending(state)
	self.Pending = state
	self.PendingUntil = state and (CurTime() + 10) or 0
end

function PANEL:Paint(w, h)
	local hoverAmt = UI.UpdateHover(self, self:IsChildHovered())
	UI.PaintCard(w, h, UI.R.Card, hoverAmt)
end

function PANEL:PaintOver(w, h)
	local l = self.Listing
	local rightW = self.BtnRow:GetWide()
	local pad = UI.Scale(16)
	local maxTextW = w - rightW - pad - UI.Scale(10)

	surface.SetFont("DupeMarket.14")
	local pillTextW = surface.GetTextSize("PENDING")
	local pillW = pillTextW + UI.Scale(8) * 2
	local pillX = w - rightW - UI.Scale(10) - pillW
	UI.DrawStatusPill(pillX, UI.Scale(12), "PENDING", "DupeMarket.14", UI.Colors.Pending)

	local name = UI.FitText(l.name or "Unknown", "DupeMarket.20", math.min(maxTextW, pillX - pad - UI.Scale(8)))
	draw.SimpleText(name, "DupeMarket.20", pad, UI.Scale(12), UI.Colors.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local seller = UI.FitText("by " .. tostring(l.seller_name or "Unknown"), "DupeMarket.14", maxTextW)
	draw.SimpleText(seller, "DupeMarket.14", pad, UI.Scale(36), UI.Colors.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local infoParts = {
		UI.Money(tonumber(l.price) or 0),
		tostring(l.entity_count or 0) .. " props",
		tostring(l.constraint_count or 0) .. " constraints",
	}
	local rentRate = tonumber(l.rent_hourly_rate) or 0
	if rentRate > 0 then
		infoParts[#infoParts + 1] = UI.Money(rentRate) .. "/hr"
	end
	while #infoParts > 1 and UI.MetaWide(infoParts) > maxTextW do
		table.remove(infoParts)
	end
	UI.Meta(pad, UI.Scale(54) + draw.GetFontHeight("DupeMarket.14") / 2, infoParts, "DupeMarket.14", UI.Colors.Muted)

	if l.description and l.description ~= "" then
		draw.SimpleText(UI.FitText(l.description, "DupeMarket.14", maxTextW), "DupeMarket.14", pad, UI.Scale(72), UI.Colors.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
end

vgui.Register("DupeMarket.QueueRow", PANEL)

local BANROW = {}

local function remainingText(expiresAt)
	local left = math.max(0, (tonumber(expiresAt) or 0) - os.time())
	local days = math.floor(left / 86400)
	local hours = math.floor((left % 86400) / 3600)
	if days > 0 then
		return days .. "d " .. hours .. "h left"
	end
	if hours > 0 then
		return hours .. "h left"
	end
	return math.max(1, math.ceil(left / 60)) .. "m left"
end

function BANROW:Init()
	self.Ban = {}

	self.UnbanBtn = UI.SmallBtn(self, "Unban", UI.Colors.Green, function()
		local steamid = tostring(self.Ban.steamid or "")
		if steamid == "" then return end

		local name = tostring(self.Ban.seller_name or steamid)
		UI.Confirm("Lift Marketplace Ban", "Let " .. name .. " post listings again?\n\nTheir denial streak is reset, so it takes " .. (DupeMarket.Config.DenialBanThreshold or 3) .. " fresh denials to auto ban them again.", "Unban", function()
			net.Start("DupeMarket.AdminUnban")
			net.WriteString(steamid)
			net.SendToServer()
		end)
	end)
	self.UnbanBtn:SetSize(UI.Scale(90), UI.Scale(30))
end

function BANROW:SetBan(ban)
	self.Ban = ban
end

function BANROW:Paint(w, h)
	local hoverAmt = UI.UpdateHover(self, self:IsChildHovered())
	UI.PaintCard(w, h, UI.R.Card, hoverAmt)
end

function BANROW:PaintOver(w, h)
	local b = self.Ban
	local pad = UI.Scale(16)
	local maxRight = (self.UnbanBtn.x > 0 and self.UnbanBtn.x or w) - UI.Scale(12)

	local name = UI.FitText(tostring(b.seller_name or "Unknown"), "DupeMarket.20", maxRight - pad - UI.Scale(120))
	draw.SimpleText(name, "DupeMarket.20", pad, UI.Scale(16), UI.Colors.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	surface.SetFont("DupeMarket.20")
	local nameW = surface.GetTextSize(name)
	UI.DrawStatusPill(pad + nameW + UI.Scale(10), UI.Scale(16), remainingText(b.expires_at), "DupeMarket.14", UI.Colors.Pending)

	draw.SimpleText(tostring(b.steamid or ""), "DupeMarket.14", pad, UI.Scale(42), UI.Colors.SubMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local reason = tostring(b.reason or "")
	if reason ~= "" then
		draw.SimpleText(UI.FitText("Reason: " .. reason, "DupeMarket.14", maxRight - pad), "DupeMarket.14", pad, UI.Scale(60), UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end
end

function BANROW:PerformLayout(w, h)
	self.UnbanBtn:SetPos(w - self.UnbanBtn:GetWide() - UI.Scale(12), (h - self.UnbanBtn:GetTall()) / 2)
end

vgui.Register("DupeMarket.BanRow", BANROW)

