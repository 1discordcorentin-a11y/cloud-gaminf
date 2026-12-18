-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/ui/review.lua
local DISPLAY = {}

local UI = DupeMarket.UI

function DISPLAY:Init()
	self.Review = {}
	self.HeaderTall = UI.Scale(32)
	self.PadX = UI.Scale(12)
	self.PadBottom = UI.Scale(10)
	self.ReplyHeaderTall = UI.Scale(20)

	self:DockPadding(0, self.HeaderTall, 0, 0)

	self.TextLabel = self:Add("DLabel")
	self.TextLabel:Dock(TOP)
	self.TextLabel:DockMargin(self.PadX, 0, self.PadX, 0)
	self.TextLabel:SetFont("DupeMarket.14")
	self.TextLabel:SetTextColor(UI.Colors.TextSecondary)
	self.TextLabel:SetWrap(true)
	self.TextLabel:SetAutoStretchVertical(true)
	self.TextLabel:SetText("")
	self.TextLabel:SetVisible(false)
	self.TextLabel.OnSizeChanged = function()
		self:InvalidateLayout()
	end

	self.ReplyBox = self:Add("DPanel")
	self.ReplyBox:Dock(TOP)
	self.ReplyBox:DockMargin(self.PadX, 0, self.PadX, 0)
	self.ReplyBox:SetTall(self.ReplyHeaderTall)
	self.ReplyBox:SetVisible(false)
	self.ReplyBox.Paint = function(s, w, h)
		XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, UI.Colors.Well)
		draw.SimpleText("SELLER REPLY", "DupeMarket.13", UI.Scale(12), UI.Scale(6), UI.Colors.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	self.ReplyLabel = self.ReplyBox:Add("DLabel")
	self.ReplyLabel:Dock(TOP)
	self.ReplyLabel:DockMargin(UI.Scale(12), self.ReplyHeaderTall, UI.Scale(12), 0)
	self.ReplyLabel:SetFont("DupeMarket.14")
	self.ReplyLabel:SetTextColor(UI.Colors.TextSecondary)
	self.ReplyLabel:SetWrap(true)
	self.ReplyLabel:SetAutoStretchVertical(true)
	self.ReplyLabel:SetText("")
	self.ReplyLabel.OnSizeChanged = function()
		self:InvalidateLayout()
	end

	self.ReplyBtn = UI.SmallBtn(self, "Reply", UI.Accent(), function()
		if not tonumber(self.Review.id) then return end
		local popup = vgui.Create("DupeMarket.ReviewReply")
		popup:SetReview(self.Review)
	end)
	self.ReplyBtn:SetSize(UI.Scale(62), UI.Scale(22))
	self.ReplyBtn:SetVisible(false)
end

function DISPLAY:SetReview(review, canReply)
	self.Review = review

	local text = tostring(review.review_text or "")
	self.TextLabel:SetText(text)
	self.TextLabel:SetVisible(text ~= "")

	local reply = tostring(review.reply_text or "")
	self.ReplyLabel:SetText(reply)
	self.ReplyBox:SetVisible(reply ~= "")

	self.ReplyBtn:SetVisible(canReply == true)
	self.ReplyBtn.Label = reply ~= "" and "Edit reply" or "Reply"
	self.ReplyBtn:SetWide(reply ~= "" and UI.Scale(78) or UI.Scale(62))

	self:InvalidateLayout()
end

function DISPLAY:PerformLayout(w, h)
	if self.ReplyBtn:IsVisible() then
		self.ReplyBtn:SetPos(w - self.PadX - self.ReplyBtn:GetWide(), UI.Scale(5))
	end

	local target = self.HeaderTall
	if self.TextLabel:IsVisible() then
		target = target + self.TextLabel:GetTall() + self.PadBottom
	else
		target = target + UI.Scale(6)
	end

	if self.ReplyBox:IsVisible() then
		local boxH = self.ReplyHeaderTall + self.ReplyLabel:GetTall() + UI.Scale(8)
		if self.ReplyBox:GetTall() ~= boxH then
			self.ReplyBox:SetTall(boxH)
		end
		target = target + boxH + self.PadBottom
	end

	if h ~= target then
		self:SetTall(target)
	end
end

function DISPLAY:Paint(w, h)
	XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, UI.Colors.Row)
end

function DISPLAY:PaintOver(w, h)
	local r = self.Review

	local rightEdge = w - self.PadX
	if self.ReplyBtn:IsVisible() then
		rightEdge = rightEdge - self.ReplyBtn:GetWide() - UI.Scale(8)
	end

	local name = UI.FitText(tostring(r.reviewer_name or "Unknown"), "DupeMarket.16", w * 0.4)
	draw.SimpleText(name, "DupeMarket.16", self.PadX, UI.Scale(8), UI.Colors.TextPrimary, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

	surface.SetFont("DupeMarket.16")
	local nameW = surface.GetTextSize(name)
	local starSize = UI.Scale(13)
	UI.DrawStars(self.PadX + nameW + UI.Scale(10), UI.Scale(9), starSize, tonumber(r.rating) or 0)

	local created = tonumber(r.created_at) or 0
	if created > 0 then
		draw.SimpleText(os.date("%d %b %Y", created), "DupeMarket.13", rightEdge, UI.Scale(10), UI.Colors.SubMuted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
	end
end

vgui.Register("DupeMarket.ReviewDisplay", DISPLAY)

local REPLY = {}

function REPLY:Init()
	self:SetAlpha(0)
	self:AlphaTo(255, 0.15)

	self:SetSize(ScrW(), ScrH())
	self:MakePopup()
	self:SetTitle("Reply to Review")

	self:SetBackgroundWidth(math.Round(math.Clamp(ScrW() * 0.26, UI.Scale(420), UI.Scale(500))))
	self:SetBackgroundHeight(math.Round(math.Clamp(ScrH() * 0.32, UI.Scale(320), UI.Scale(380))))

	self.ReviewId = 0
	self.HadReply = false

	local maxLen = (DupeMarket.Config and DupeMarket.Config.MaxReplyLength) or 300
	local bg = self.background
	local pad = UI.Scale(20)

	self.QuoteLabel = bg:Add("DLabel")
	self.QuoteLabel:Dock(TOP)
	self.QuoteLabel:DockMargin(pad, UI.Scale(12), pad, UI.Scale(12))
	self.QuoteLabel:SetFont("DupeMarket.14")
	self.QuoteLabel:SetTextColor(UI.Colors.Muted)
	self.QuoteLabel:SetWrap(true)
	self.QuoteLabel:SetAutoStretchVertical(true)
	self.QuoteLabel:SetText("")

	local label = UI.SectionLabel(bg, "Your reply")
	label:DockMargin(pad, 0, pad, UI.Scale(6))
	label.Think = function(s)
		local len = IsValid(self.Entry) and #self.Entry:GetText() or 0
		if s.CountLen == len then return end
		s.CountLen = len
		s.RightText = {{text = len .. "/" .. maxLen, color = len > maxLen and UI.Colors.Red or UI.Colors.Muted}}
	end

	self.Entry = bg:Add("XeninUI.TextEntry")
	self.Entry:Dock(TOP)
	self.Entry:DockMargin(pad, 0, pad, UI.Scale(14))
	self.Entry:SetTall(UI.Scale(90))
	self.Entry:SetMultiLine(true)
	UI.FixEntry(self.Entry)
	self.Entry.PaintOver = function(pnl, w, h)
		UI.DrawPlaceholder(pnl, w, UI.Scale(36), "Reply to the buyer", "DupeMarket.14")
	end

	local btnRow = bg:Add("DPanel")
	btnRow:Dock(TOP)
	btnRow:DockMargin(pad, 0, pad, UI.Scale(12))
	btnRow:SetTall(UI.Scale(38))
	btnRow.Paint = function() end

	local cancelBtn = UI.SolidBtn(btnRow, "Cancel", XeninUI.Theme.Primary, function()
		self:Close()
	end)
	cancelBtn:Dock(LEFT)
	cancelBtn:SetWide(UI.Scale(110))
	cancelBtn:SetTextColor(Color(200, 200, 200))
	cancelBtn:SetHoverColor(Color(65, 65, 65))

	self.SaveBtn = UI.SolidBtn(btnRow, "Post reply", XeninUI.Theme.Green, function()
		self:Submit(self.Entry:GetText() or "")
	end)
	self.SaveBtn:Dock(RIGHT)
	self.SaveBtn:SetWide(UI.Scale(130))
	self.SaveBtn:SetHoverColor(Color(50, 200, 80))

	self.RemoveBtn = UI.SolidBtn(btnRow, "Remove", XeninUI.Theme.Red, function()
		self:Submit("")
	end)
	self.RemoveBtn:Dock(RIGHT)
	self.RemoveBtn:DockMargin(0, 0, UI.Scale(8), 0)
	self.RemoveBtn:SetWide(UI.Scale(100))
	self.RemoveBtn:SetVisible(false)

	hook.Add("DupeMarket.ReplyReviewResult", self, function(s, success)
		if not IsValid(s) then return end
		if success then s:Close() end
	end)
end

function REPLY:Close()
	self:AlphaTo(0, 0.15, nil, function()
		if IsValid(self) then self:Remove() end
	end)
end

function REPLY:SetReview(review)
	self.ReviewId = tonumber(review.id) or 0

	local body = tostring(review.review_text or "")
	local quote = tostring(review.reviewer_name or "Unknown") .. " rated this " .. (tonumber(review.rating) or 0) .. "/5"
	if body ~= "" then
		quote = quote .. "\n\"" .. body .. "\""
	end
	self.QuoteLabel:SetText(quote)

	local existing = tostring(review.reply_text or "")
	self.Entry:SetText(existing)
	self.HadReply = existing ~= ""
	self.RemoveBtn:SetVisible(self.HadReply)
	self.SaveBtn:SetText(self.HadReply and "Save reply" or "Post reply")
end

function REPLY:Submit(text)
	if self.ReviewId == 0 then return end

	local maxLen = (DupeMarket.Config and DupeMarket.Config.MaxReplyLength) or 300
	if #text > maxLen then
		XeninUI:Notify("Reply is too long (max " .. maxLen .. " characters)", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
		return
	end

	if string.Trim(text) == "" and not self.HadReply then
		XeninUI:Notify("Write a reply first", NOTIFY_ERROR, 4, XeninUI.Theme.Red)
		return
	end

	net.Start("DupeMarket.ReplyReview")
	net.WriteUInt(self.ReviewId, 32)
	net.WriteString(text)
	net.SendToServer()
end

vgui.Register("DupeMarket.ReviewReply", REPLY, "XeninUI.Popup")

local CREATE = {}

local FALLBACK_TIMER = "DupeMarket.ReviewSubmitFallback"

function CREATE:Init()
	self:SetAlpha(0)
	self:AlphaTo(255, 0.15)

	self:SetSize(ScrW(), ScrH())
	self:MakePopup()
	self:SetTitle("Write a Review")

	self:SetBackgroundWidth(math.Round(math.Clamp(ScrW() * 0.24, UI.Scale(400), UI.Scale(480))))
	self:SetBackgroundHeight(math.Round(math.Clamp(ScrH() * 0.33, UI.Scale(320), UI.Scale(400))))

	self.SelectedRating = 0
	self.ListingId = 0
	self.Submitting = false

	self:BuildForm()

	hook.Add("DupeMarket.ReviewResult", self, function(s, success)
		if not IsValid(s) then return end
		if not s.Submitting then return end
		timer.Remove(FALLBACK_TIMER)
		if success then
			s:AlphaTo(0, 0.15, nil, function()
				if IsValid(s) then s:Remove() end
			end)
		else
			s.Submitting = false
		end
	end)
end

function CREATE:OnRemove()
	timer.Remove(FALLBACK_TIMER)
	if self.BaseClass and self.BaseClass.OnRemove then
		self.BaseClass.OnRemove(self)
	end
end

function CREATE:SetListingId(id)
	self.ListingId = id
end

function CREATE:BuildForm()
	local maxLen = (DupeMarket.Config and DupeMarket.Config.MaxReviewLength) or 300

	local content = self.background:Add("DPanel")
	content:Dock(FILL)
	content:DockMargin(UI.Scale(16), UI.Scale(8), UI.Scale(16), UI.Scale(16))
	content.Paint = function() end

	local ratingLabel = content:Add("DLabel")
	ratingLabel:Dock(TOP)
	ratingLabel:DockMargin(0, UI.Scale(8), 0, 0)
	ratingLabel:SetFont("DupeMarket.16")
	ratingLabel:SetTextColor(UI.Colors.TextSecondary)
	ratingLabel:SetText("Rating")
	ratingLabel:SizeToContents()

	local starSize = UI.Scale(30)
	local starGap = UI.Scale(8)

	local starPanel = content:Add("DButton")
	starPanel:Dock(TOP)
	starPanel:DockMargin(0, UI.Scale(8), 0, UI.Scale(8))
	starPanel:SetTall(starSize + UI.Scale(6))
	starPanel:SetText("")
	starPanel:SetCursor("hand")
	starPanel.HoverIdx = 0
	starPanel.Paint = function(pnl, w, h)
		local shown = pnl.HoverIdx > 0 and pnl.HoverIdx or self.SelectedRating
		UI.DrawStars(0, (h - starSize) / 2, starSize, shown, 5, starGap)
	end
	starPanel.OnCursorMoved = function(pnl, x, y)
		local idx = math.floor(x / (starSize + starGap)) + 1
		if x < 0 or idx > 5 then idx = 0 end
		pnl.HoverIdx = idx
	end
	starPanel.OnCursorExited = function(pnl)
		pnl.HoverIdx = 0
	end
	starPanel.DoClick = function(pnl)
		if pnl.HoverIdx > 0 then
			self.SelectedRating = pnl.HoverIdx
		end
	end

	local reviewLabel = content:Add("DLabel")
	reviewLabel:Dock(TOP)
	reviewLabel:SetFont("DupeMarket.16")
	reviewLabel:SetTextColor(UI.Colors.TextSecondary)
	reviewLabel:SetText("Review (optional)")
	reviewLabel:SizeToContents()

	self.ReviewText = content:Add("XeninUI.TextEntry")
	self.ReviewText:Dock(TOP)
	self.ReviewText:DockMargin(0, UI.Scale(6), 0, 0)
	self.ReviewText:SetTall(UI.Scale(84))
	self.ReviewText:SetMultiLine(true)
	UI.FixEntry(self.ReviewText)
	self.ReviewText.PaintOver = function(pnl, w, h)
		UI.DrawPlaceholder(pnl, w, UI.Scale(36), "What did you think of it?", "DupeMarket.14")
	end

	local counter = content:Add("DPanel")
	counter:Dock(TOP)
	counter:SetTall(UI.Scale(18))
	counter:DockMargin(0, UI.Scale(4), 0, 0)
	counter.Paint = function(pnl, w, h)
		local len = #(self.ReviewText:GetText() or "")
		local col = len > maxLen and UI.Colors.Red or UI.Colors.SubMuted
		draw.SimpleText(len .. "/" .. maxLen, "DupeMarket.14", w, h / 2, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	local btnRow = content:Add("DPanel")
	btnRow:Dock(BOTTOM)
	btnRow:SetTall(UI.Scale(38))
	btnRow.Paint = function() end

	local cancelBtn = UI.SolidBtn(btnRow, "Cancel", XeninUI.Theme.Primary, function()
		self:AlphaTo(0, 0.15, nil, function()
			if IsValid(self) then self:Remove() end
		end)
	end)
	cancelBtn:Dock(LEFT)
	cancelBtn:SetWide(UI.Scale(110))
	cancelBtn:SetTextColor(Color(200, 200, 200))
	cancelBtn:SetHoverColor(Color(65, 65, 65))

	self.SubmitBtn = UI.SolidBtn(btnRow, "Submit review", XeninUI.Theme.Green, function(btn)
		if self.Submitting then return end
		if (btn.NextUse or 0) > CurTime() then return end
		btn.NextUse = CurTime() + 0.5

		if self.SelectedRating == 0 then
			XeninUI:Notify("Please select a rating", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
			return
		end

		local text = self.ReviewText:GetText() or ""
		if #text > maxLen then
			XeninUI:Notify("Review is too long (max " .. maxLen .. " characters)", NOTIFY_ERROR, 5, XeninUI.Theme.Red)
			return
		end

		self.Submitting = true
		timer.Create(FALLBACK_TIMER, 5, 1, function()
			if IsValid(self) then self.Submitting = false end
		end)

		net.Start("DupeMarket.SubmitReview")
		net.WriteUInt(self.ListingId, 32)
		net.WriteUInt(self.SelectedRating, 3)
		net.WriteString(text)
		net.SendToServer()
	end)
	self.SubmitBtn:Dock(FILL)
	self.SubmitBtn:DockMargin(UI.Scale(8), 0, 0, 0)
	self.SubmitBtn.PaintOver = function(btn, w, h)
		if not self.Submitting then return end
		XeninUI:DrawRoundedBox(UI.R.Small, 0, 0, w, h, Color(0, 0, 0, 150))
		XeninUI:DrawLoadingCircle(w / 2, h / 2, UI.Scale(22))
	end
end

vgui.Register("DupeMarket.ReviewCreate", CREATE, "XeninUI.Popup")

