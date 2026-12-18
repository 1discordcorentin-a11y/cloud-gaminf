-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_tooltip.lua
MutinyHUD = MutinyHUD or {}

function MutinyHUD.Tooltip(panel, text)
	if not IsValid(panel) then return end

	panel:SetTooltip(text)
end

local fillColor = Color(22, 22, 22)
local edgeColor = Color(50, 50, 50)
local titleColor = Color(255, 255, 255)
local bodyColor = Color(160, 160, 160)
local panelMeta = FindMetaTable("Panel")
local S = {}

local function Fonts()
	local ss = math.max(ScrH() / 1080, 0.8)

	S.ss = ss
	S.PadX = math.Round(14 * ss)
	S.PadY = math.Round(11 * ss)
	S.Line = math.Round(3 * ss)
	S.Para = math.Round(4 * ss)
	S.Radius = math.Round(8 * ss)
	S.Edge = math.max(math.Round(ss), 1)
	S.Wrap = math.Round(360 * ss)
	S.Step = math.max(math.Round(6 * ss), 1)

	XeninUI:CreateFont("MutinyUI.TooltipTitle", math.Round(17 * ss))
	XeninUI:CreateFont("MutinyUI.TooltipBody", math.Round(15 * ss))

	surface.SetFont("MutinyUI.TooltipTitle")
	S.TitleH = select(2, surface.GetTextSize("Wq"))

	surface.SetFont("MutinyUI.TooltipBody")
	S.BodyH = select(2, surface.GetTextSize("Wq"))
end

local function Split(words, maxWidth)
	local lines, line = {}, ""

	for _, word in ipairs(words) do
		local try = line == "" and word or line .. " " .. word

		if line ~= "" and surface.GetTextSize(try) > maxWidth then
			lines[#lines + 1] = line
			line = word
		else
			line = try
		end
	end

	lines[#lines + 1] = line

	return lines
end

local function Layout(text)
	local paragraphs = string.Explode("\n", text)
	local titled = #paragraphs > 1
	local rows, widest, y = {}, 0, S.PadY

	for index, paragraph in ipairs(paragraphs) do
		local title = titled and index == 1
		local font = title and "MutinyUI.TooltipTitle" or "MutinyUI.TooltipBody"
		local color = (title or not titled) and titleColor or bodyColor
		local height = title and S.TitleH or S.BodyH
		local words = string.Explode(" ", paragraph)

		surface.SetFont(font)

		local lines = Split(words, S.Wrap)

		if #lines > 1 then
			for width = math.ceil(surface.GetTextSize(paragraph) / #lines), S.Wrap, S.Step do
				local even = Split(words, width)

				if #even == #lines then
					lines = even

					break
				end
			end
		end

		for _, line in ipairs(lines) do
			rows[#rows + 1] = {line, font, color, y}
			widest = math.max(widest, surface.GetTextSize(line))
			y = y + height + S.Line
		end

		if title then
			y = y + S.Para
		end
	end

	return {rows = rows, w = widest + S.PadX * 2, h = y - S.Line + S.PadY}
end

local function Box(w, h)
	draw.RoundedBox(S.Radius, 0, 0, w, h, edgeColor)
	draw.RoundedBox(math.max(S.Radius - S.Edge, 0), S.Edge, S.Edge, w - S.Edge * 2, h - S.Edge * 2, fillColor)
end

local function Text(block)
	for _, row in ipairs(block.rows) do
		draw.SimpleText(row[1], row[2], S.PadX, row[4], row[3])
	end
end

local function StyleDerma(PANEL)
	function PANEL:Init()
		self:SetDrawOnTop(true)
		self.DeleteContentsOnClose = false
		self:SetText("")
	end

	function PANEL:SetText(text)
		text = tostring(text or "")

		if string.sub(text, 1, 1) == "#" then
			text = language.GetPhrase(string.sub(text, 2))
		end

		self.Body = text
		self.Block = nil

		panelMeta.SetText(self, "")
		self:InvalidateLayout()
	end

	function PANEL:PerformLayout()
		if IsValid(self.Contents) then
			self:SetSize(self.Contents:GetWide() + S.PadX * 2, self.Contents:GetTall() + S.PadY * 2)
			self.Contents:SetPos(S.PadX, S.PadY)
			self.Contents:SetVisible(true)

			return
		end

		self.Block = self.Block or Layout(self.Body or "")
		self:SetSize(self.Block.w, self.Block.h)
	end

	function PANEL:Paint(w, h)
		self:PositionTooltip()

		if not IsValid(self.TargetPanel) then return end

		if IsValid(self.Contents) then
			Box(w, h)

			return
		end

		if self.Body == "" or not self.Block then return end

		Box(w, h)
		Text(self.Block)
	end

	derma.DefineControl("MutinyTooltip", "", {}, "DTooltip")
end

local function StyleXenin(XENIN)
	function XENIN:PerformLayout(w, h)
		local text = tostring(self.Str or "")

		if self.BlockText ~= text then
			self.BlockText = text
			self.Block = Layout(text)
		end

		local bw, bh = self.Block.w, self.Block.h

		if w == bw and h == bh then return end

		local x, y = self:GetPos()

		self:SetPos(x + math.Round((w - bw) * 0.5), y + h - bh - math.Round(4 * S.ss))
		self:SetSize(bw, bh)
	end

	function XENIN:Paint(w, h)
		if self.BlockText ~= tostring(self.Str or "") then
			self:InvalidateLayout(true)

			return
		end

		Box(w, h)
		Text(self.Block)
	end
end

local function InstallStyles()
	local standard = vgui.GetControlTable("DTooltip")
	local cooltip = vgui.GetControlTable("XeninUI.Tooltip")
	if not standard or not cooltip or not XeninUI or not XeninUI.CreateFont then return end

	Fonts()
	hook.Add("OnScreenSizeChanged", "MutinyUI.Tooltip", Fonts)
	StyleDerma(standard)
	StyleXenin(cooltip)
	hook.Remove("Think", "MutinyUI.Tooltip.Install")
end

hook.Add("Think", "MutinyUI.Tooltip.Install", InstallStyles)
InstallStyles()

