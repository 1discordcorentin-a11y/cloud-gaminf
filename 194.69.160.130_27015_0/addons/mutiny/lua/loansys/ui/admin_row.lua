-- oink.industries
-- lua source: addons/mutiny/lua/loansys/ui/admin_row.lua
local PANEL = {}
local UI = LoanSys.UI

function PANEL:Init()
	self.Entry = {}
	self.Sent = false
	self:SetMouseInputEnabled(true)

	self.RemoveBtn = UI.SmallBtn(self, "Unblacklist", UI.Green(), function()
		if self.Sent then return end
		self.Sent = true
		self.RemoveBtn:SetEnabled(false)
		net.Start("LoanSys.AdminUnblacklist")
		net.WriteString(tostring(self.Entry.steamid or ""))
		net.SendToServer()
	end)
end

function PANEL:SetEntry(entry)
	self.Entry = entry
	self.Sent = false
	self.RemoveBtn:SetEnabled(true)
end

function PANEL:OnCursorEntered() self.Hovered = true end
function PANEL:OnCursorExited() self.Hovered = false end

function PANEL:Paint(w, h)
	local s = UI.S
	local e = self.Entry

	UI.LeftStripe(w, h, UI.Red(), UI.Hover(self, self.Hovered))

	local padX = s(14)
	local guard = s(140)

	draw.SimpleText(tostring(e.steamid or "?"), "LoanSys.16", padX, s(10), UI.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	local at = tonumber(e.blacklisted_at) or 0
	local dateStr = at > 0 and os.date("%b %d, %Y at %H:%M", at) or "unknown date"
	local info = dateStr .. ", " .. (e.reason or "no reason given")
	draw.SimpleText(UI.FitText(info, "LoanSys.14", w - padX * 2 - guard), "LoanSys.14", padX, s(31), UI.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

function PANEL:PerformLayout(w, h)
	local s = UI.S
	local bw, bh = s(108), s(26)
	self.RemoveBtn:SetSize(bw, bh)
	self.RemoveBtn:SetPos(w - bw - s(14), h / 2 - bh / 2)
end

vgui.Register("LoanSys.AdminRow", PANEL)

