-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/ui/cl_dialogue.lua
MutinyUI.Dialogue = MutinyUI.Dialogue or { themes = {} }

local D = MutinyUI.Dialogue
local Wrap, ZFont = MutinyUI.Wrap, MutinyUI.ZFont

local LINE = Color(220, 224, 232)
local LABEL_HOVER = Color(235, 238, 245)
local GREY = "ui02_grey"

if IsValid(D.frame) then D.frame:Close() end
D.frame, D.body, D.content, D.revision, D.speaking = nil, nil, nil, nil, false

local function col(k) return zclib.colors[k] end
local function font(theme, kind) return zclib.GetFont(theme.fontNames[kind]) end

function D.Theme(id, theme)
	theme.fontNames = {}
	for _, f in ipairs(theme.fonts) do theme.fontNames[f[1]] = theme.prefix .. "_" .. f[1] end
	D.themes[id] = theme
	return theme
end

function D.EnsureFonts(theme)
	if theme.fontsReady then return end
	theme.fontsReady = true
	for _, f in ipairs(theme.fonts) do
		ZFont(theme.fontNames[f[1]], f[2], f[3])
	end
end

local function speaking() return D.speaking end

function D.Portrait(parent, theme)
	local mdl = vgui.Create("DModelPanel", parent)
	mdl:SetModel(theme.model)
	mdl:SetMouseInputEnabled(false)
	local ent = mdl.Entity
	if IsValid(ent) then
		local eyepos = Vector(3, 0, 64)
		local head = ent:LookupBone("ValveBiped.Bip01_Head1")
		if head then
			local p = ent:GetBonePosition(head)
			if p then eyepos = p end
		end
		mdl:SetLookAt(eyepos)
		mdl:SetCamPos(eyepos + Vector(26, 4, 1))
		mdl:SetFOV(34)
	end
	if TalkingPortrait then
		TalkingPortrait.Apply(mdl, speaking, Angle(0, 22, 0))
	else
		function mdl:LayoutEntity(e) e:SetAngles(Angle(0, 22, 0)) end
	end
	if theme.decorate then theme.decorate(mdl) end
	return mdl
end

function D.Speech(parent, text, theme)
	local cps = theme.cps or 80
	local sp = vgui.Create("DPanel", parent)
	sp:Dock(TOP)
	sp:SetTall(theme.speechTall * zclib.hM)
	sp:DockMargin(0, 0, 0, 12 * zclib.hM)
	sp.full = text
	sp.t0 = SysTime()
	sp.lines = nil
	sp.Paint = function(s, w, h)
		draw.RoundedBox(6, 0, 0, w, h, col("ui00"))
		surface.SetDrawColor(ColorAlpha(theme.accent(), 30))
		surface.DrawRect(0, 0, w, 2 * zclib.hM)
		draw.SimpleText(theme.name, font(theme, "name"), 18 * zclib.wM, 16 * zclib.hM, theme.light(), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

		if not s.lines then s.lines = Wrap(s.full, font(theme, "line"), w - 36 * zclib.wM) end

		local total = #s.full
		local shown = math.min(total, math.floor((SysTime() - s.t0) * cps))
		D.speaking = shown < total
		local count, y = 0, 52 * zclib.hM
		local fnt = font(theme, "line")
		for _, ln in ipairs(s.lines) do
			if count >= shown then break end
			local seg = ln
			if count + #ln > shown then seg = string.sub(ln, 1, shown - count) end
			draw.SimpleText(seg, fnt, 18 * zclib.wM, y, LINE, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			count = count + #ln + 1
			y = y + 24 * zclib.hM
		end
	end
	sp.OnMousePressed = function(s) s.t0 = s.t0 - 1000 end
	sp:SetCursor("hand")
	return sp
end

function D.Button(parent, idx, label, onClick, dim, theme)
	theme = theme or D.theme
	local index = theme.indexText and theme.indexText(idx) or tostring(idx)
	local labelX = theme.labelX or 38
	local indexColor = theme.indexColor
	local dimLabel = theme.dimLabel
	local b = vgui.Create("DButton", parent)
	b:Dock(TOP)
	b:DockMargin(0, 0, 0, 8 * zclib.hM)
	b:SetTall(40 * zclib.hM)
	b:SetText("")
	b.hv = 0
	b.Paint = function(s, w, h)
		s.hv = Lerp(FrameTime() * 12, s.hv, s:IsHovered() and 1 or 0)
		local accent = dim and col(GREY) or theme.accent()
		draw.RoundedBox(5, 0, 0, w, h, col("ui00"))
		draw.RoundedBox(5, 0, 0, 3 + s.hv * 3, h, ColorAlpha(accent, (dim and 60 or 120) + s.hv * 135))
		surface.SetDrawColor(ColorAlpha(accent, s.hv * 22))
		surface.DrawRect(3, 0, w - 3, h)
		draw.SimpleText(index, font(theme, "small"), 16 * zclib.wM, h * 0.5,
			indexColor and indexColor(dim, s.hv, accent) or ColorAlpha(dim and col(GREY) or theme.light(), 150 + s.hv * 90), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(label, font(theme, "resp"), labelX * zclib.wM, h * 0.5,
			zclib.util.LerpColor(s.hv, dim and col(GREY) or col("text01"), LABEL_HOVER),
			TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if dim and dimLabel then
			draw.SimpleText(dimLabel, font(theme, "small"), w - 14 * zclib.wM, h * 0.5,
				ColorAlpha(col(GREY), 150 + s.hv * 70), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end
	b.DoClick = function()
		surface.PlaySound("ui/buttonclickrelease.wav")
		onClick()
	end
	return b
end

function D.Layout(parent, theme)
	local left = vgui.Create("DPanel", parent)
	left:Dock(LEFT)
	left:SetWide((theme.leftWide or 232) * zclib.wM)
	left:DockMargin(0, 0, 14 * zclib.wM, 0)
	left.Paint = function(s, w, h) draw.RoundedBox(6, 0, 0, w, h, col("ui00")) end
	local pic = D.Portrait(left, theme)
	pic:Dock(FILL)
	pic:DockMargin(6 * zclib.wM, 6 * zclib.hM, 6 * zclib.wM, 6 * zclib.hM)

	local content = vgui.Create("DPanel", parent)
	content:Dock(FILL)
	content:SetPaintBackground(false)
	return content
end

function D.Window(theme, onClose)
	D.EnsureFonts(theme)
	local size = theme.size
	local frame, body, content
	zclib.vgui.Page(theme.title, function(main, top)
		main:SetSize((size and size[1] or 900) * zclib.wM, (size and size[2] or 540) * zclib.hM)
		frame = main

		local close = zclib.vgui.ImageButton(0, 0, 48 * zclib.wM, 48 * zclib.hM, top, zclib.Materials.Get("close"), onClose or function() main:Close() end, false)
		close:Dock(RIGHT)
		close:DockMargin(10 * zclib.wM, 0, 0, 0)
		close.IconColor = col("red01")

		body = vgui.Create("DPanel", main)
		body:Dock(FILL)
		body:DockMargin(20 * zclib.wM, 4 * zclib.hM, 20 * zclib.wM, 18 * zclib.hM)
		body:SetPaintBackground(false)

		if theme.layout ~= false then content = D.Layout(body, theme) end
	end, theme.subtitle)
	return frame, body, content
end

local function closeAll()
	if IsValid(D.frame) then D.frame:Close() end
	D.frame, D.body, D.content = nil, nil, nil
end

function D.Choose(revision, index)
	net.Start("MutinyUI.DialogueChoose")
	net.WriteUInt(revision, 32)
	net.WriteUInt(index, 8)
	net.SendToServer()
end

function D.Open(theme)
	if IsValid(D.frame) and D.theme == theme then return end
	closeAll()
	D.theme = theme
	D.frame, D.body, D.content = D.Window(theme, D.Leave)
end

function D.ClearBody()
	if IsValid(D.body) then D.body:Clear() end
	D.content = nil
end

function D.Leave()
	if D.revision then D.Choose(D.revision, 0) end
	D.revision = nil
	closeAll()
end

local function build(theme, line, options, revision, view, values)
	if IsValid(D.content) then
		D.content:Clear()
	elseif theme.layout == false and IsValid(D.body) then
		D.body:Clear()
		local row = vgui.Create("DPanel", D.body)
		row:Dock(FILL)
		row:SetPaintBackground(false)
		D.content = D.Layout(row, theme)
	else
		return
	end

	if theme.before then theme.before(D.content, view, values) end
	D.Speech(D.content, line, theme)

	local list = vgui.Create("DScrollPanel", D.content)
	list:Dock(FILL)
	local bar = list:GetVBar()
	bar:SetWide(0)
	function bar:Paint() end

	local function choose(index)
		if D.revision ~= revision then return end
		if options[index].close then D.Leave() else D.Choose(revision, index) end
	end

	local render = view ~= "" and theme.views and theme.views[view]
	if render then return render(list, values, options, choose) end

	for index, option in ipairs(options) do
		D.Button(list, index, option.text, function() choose(index) end, option.dim, theme)
	end
end

net.Receive("MutinyUI.DialoguePage", function()
	local opening = net.ReadBool()
	local theme = D.themes[net.ReadString()]
	local revision = net.ReadUInt(32)
	local line = net.ReadString()
	local options = {}
	for index = 1, net.ReadUInt(3) do
		options[index] = { text = net.ReadString(), dim = net.ReadBool(), close = net.ReadBool() }
	end
	local view = net.ReadString()
	local values = {}
	for i = 1, net.ReadUInt(3) do values[i] = net.ReadUInt(32) end
	if not theme then return end
	if opening then
		closeAll()
		D.theme = theme
		D.frame, D.body, D.content = D.Window(theme, D.Leave)
	elseif not D.revision or not IsValid(D.frame) or D.theme ~= theme then
		return
	end
	D.revision = revision
	build(theme, line, options, revision, view, values)
end)

net.Receive("MutinyUI.DialogueClosed", function()
	if D.revision ~= net.ReadUInt(32) then return end
	D.revision = nil
	closeAll()
end)

