-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/tarena/cl_lib.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

tarena.ui = tarena.ui or {}

local blur = Material( "pp/blurscreen" )
function surface.BlurPanel( panel, amount )
	local x, y = panel:LocalToScreen( 0, 0 )
	surface.SetDrawColor( 255, 255, 255 )
	surface.SetMaterial( blur )
	for i = 1, 3 do
		blur:SetFloat( "$blur", ( i / 3 ) * ( amount or 6 ) )
		blur:Recompute()
		render.UpdateScreenEffectTexture()
		surface.DrawTexturedRect( x * -1, y * -1, ScrW(), ScrH() )
	end
end

function tarena.ui.FormatTime(time)
	local t = {}
	local w = math.floor(time / (86400 * 7))
	if (w > 0) then table.insert(t, w .. "w") time = time - w * (86400 * 7) end
	local d = math.floor(time / 86400)
	if (d > 0) then table.insert(t, d .. "d") time = time - d * 86400 end
	local h = math.floor(time / 3600)
	if (h > 0) then table.insert(t, h .. "h") time = time - h * 3600 end
	local m = math.floor(time / 60)
	if (m > 0) then table.insert(t, m .. "m") time = time - m * 60 end
	local s = math.floor(time)
	if (s > 0) then table.insert(t, s .. "s") end

	return table.concat(t, " ")
end

function tarena.ui.CreateFonts()
	local design = tarena.config.design

	local font = design.font

	local fontsizes = {14, 16, 18, 20, 22, 24, 30, 32, 35, 100}

	for _, v in pairs(fontsizes) do
		surface.CreateFont("tarena"..v, {font = font, size = tarena.ui.Scale(v), weight = 400, antialias = true})
	end

	for _, v in pairs(fontsizes) do
		surface.CreateFont("tarena"..v.."b", {font = font, size = tarena.ui.Scale(v), weight = 800, antialias = true})
	end
end

function tarena.ui.Scale(n)
	return n * math.Clamp(ScrH() / 1080, 0.8, 1)
end

function tarena.ui.CreateMenu(w, h, ht)
	local design = tarena.config.design

	local frame = vgui.Create("EditablePanel")
	frame:SetSize(tarena.ui.Scale(w), tarena.ui.Scale(h))
	frame:MakePopup()
	frame:Center()
	frame.Paint = function(s, w, h)
		if design.bgblur then surface.BlurPanel(s, 5) end
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.bgcolor)
	end
	frame:SetAlpha(0)
	frame:AlphaTo(255, 0.1, 0)
	frame.Close = function(s)
		s:AlphaTo(0, 0.1, 0, function()
			s:Remove()
		end)
	end

	local header = vgui.Create("DPanel", frame)
	header:Dock(TOP)
	header:SetTall(tarena.ui.Scale(40))
	header.Paint = function(s, w, h)
		draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.headercolor, true, true)
	end

	local title = vgui.Create("DLabel", header)
	title:SetText(ht)
	title:SetFont("tarena24b")
	title:SetTextColor(design.headertextcolor)
	title:SizeToContents()
	title:Dock(LEFT)
	title:DockMargin(tarena.ui.Scale(10), tarena.ui.Scale(2), 0, 0)

	local border = vgui.Create("DPanel", frame)
	border:SetTall(3)
	border:Dock(TOP)
	local a = design.headercolor
	border.Paint = function(me, w, h)
		draw.RoundedBox(0, 0, 0, w, h, Color(a.r * 0.65, a.g * 0.65, a.b * 0.65))
	end

	if !frame.DisableClose then
		local close = vgui.Create("DButton", header)
		close:Dock(RIGHT)
		close:SetWide(header:GetTall())
		close:SetText("X")
		close:SetFont("tarena35b")
		close.Paint = function(s, w, h)
			if s:IsHovered() then
				draw.RoundedBoxEx(design.roundcorners, 0, 0, w, h, design.closehover, _, true)
				s:SetTextColor(Color(255, 255, 255))
			else
				s:SetTextColor(Color(230, 230, 230))
			end
		end
		close.DoClick = function()
			frame:Close()
		end
	end

	return frame, header
end

function tarena.ui.ScrollPanel(parent)
	local design = tarena.config.design

	local sp = vgui.Create("DScrollPanel", parent)
	sp.Paint = function() end

	local vbar = sp:GetVBar()
	vbar:SetWide(tarena.ui.Scale(8))
	vbar:SetHideButtons( true )
	vbar.Paint = function(s, w, h)
		draw.RoundedBox(0, 0, 0, w - tarena.ui.Scale(4), h, design.primarycolor)
	end
	vbar.btnGrip.Paint = function(s, w ,h)
		draw.RoundedBox(0, 0, 2, w - tarena.ui.Scale(4), h, design.secondarycolor)
		if s:IsHovered() then
			draw.RoundedBox(0, 0, 2, w - tarena.ui.Scale(4), h, design.secondarycolor)
		end
	end

	return sp
end

function tarena.ui.CreateButton(txt, font, col, parent)
	local design = tarena.config.design

	local button = vgui.Create("DButton", parent)
	button:SetText(txt)
	button:SetFont(font)
	button:SetTextColor(col)
	button.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)
		if s:IsHovered() then
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttonhover)
		end
	end

	return button
end

function tarena.ui.TextEntry(txt, font, col, parent)
	local design = tarena.config.design

	local tholder = vgui.Create("DPanel", parent)
	tholder:Dock(TOP)
	tholder:SetTall(tarena.ui.Scale(45))
	tholder.Paint = function(s, w, h)
		draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
	end

	local tentry = vgui.Create("DTextEntry", tholder)
	tentry:SetText(txt)
	tentry:SetFont(font)
	tentry:Dock(TOP)
	tentry:SetTall(tholder:GetTall())
	tentry:DockMargin(tarena.ui.Scale(10), 0, tarena.ui.Scale(10), 0)
	tentry.Paint = function(s, w, h)
		s:DrawTextEntryText(col, Color(30, 130, 255), col)
	end

	return tholder, tentry
end

function tarena.ui.TextEntrySetting(txt, smalltxt, placeholder, parent)
	local design = tarena.config.design

	local margin = tarena.ui.Scale(10)
	local margin2 = tarena.ui.Scale(5)

	local holder = tarena.ui.CreateHolder(parent)
	holder:Dock(TOP)
	holder:SetTall(tarena.ui.Scale(45))

		local text = tarena.ui.CreateHolder(holder)
		text:Dock(FILL)
		text:DockMargin(0, margin, 0, 0)
		text.Paint = function(s, w, h)
			surface.SetFont("tarena20")
			local x, y = surface.GetTextSize(txt)
			draw.SimpleText(txt, "tarena20", tarena.ui.Scale(10), h / 2, Color(240, 240, 240), 0, 1)
			draw.SimpleText(smalltxt, "tarena16", tarena.ui.Scale(15) + x, h / 2, Color(210, 210, 210), 0, 1)
		end

		local tholder = vgui.Create("DPanel", holder)
		tholder:Dock(RIGHT)
		tholder:SetWide(tarena.ui.Scale(150))
		tholder:DockMargin(margin, margin, margin, 0)
		tholder.Paint = function(s, w, h)
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.secondarycolor)
		end

		local tentry = vgui.Create("DTextEntry", tholder)
		tentry:SetText(placeholder)
		tentry:SetFont("tarena20")
		tentry:Dock(TOP)
		tentry:SetTall(tholder:GetTall())
		tentry:DockMargin(margin2, margin2, margin2, margin2)
		tentry.Paint = function(s, w, h)
			s:DrawTextEntryText(Color(240, 240, 240), Color(30, 130, 255), Color(240, 240, 240))
		end

	return holder, tentry
end

function tarena.ui.CreateCheckBox(t, lt, var, p, old)
	local design = tarena.config.design
	local section = tarena.ui.CreateHolder(p)
	section:SetTall(tarena.ui.Scale(35))
	section:DockMargin(0, tarena.ui.Scale(10), 0, 0)
	section.Paint = function(s, w, h)
		surface.SetFont("tarena20")
		local x, y = surface.GetTextSize(t)

		draw.SimpleText(t, "tarena20", tarena.ui.Scale(10), h / 2, Color(240, 240, 240), 0, 1)
		draw.SimpleText(lt, "tarena16", tarena.ui.Scale(15) + x, h / 2, Color(210, 210, 210), 0, 1)
	end

	local checkbox = vgui.Create("DCheckBox", section)
	if var and var != "" then checkbox:SetConVar(var) end
	checkbox:Dock(RIGHT)
	checkbox:DockMargin(tarena.ui.Scale(8), 0, tarena.ui.Scale(8), 0)
	checkbox:SetWide(tarena.ui.Scale(80))
	local icon = Material("icon16/tick.png", "noclamp smooth")
	checkbox.Paint = function(s, w, h)
		if old then
			draw.RoundedBox(design.roundcorners, 0, 0, w, h, design.buttoncolor)
			if s:GetChecked() then
				surface.SetDrawColor(Color(255, 255, 255))
				surface.SetMaterial(icon)
				surface.DrawTexturedRect(tarena.ui.Scale(5), tarena.ui.Scale(5), w - tarena.ui.Scale(10), h - tarena.ui.Scale(10))
			end
		else
			if s:GetChecked() then
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(0, 195, 165, 10))
				draw.SimpleText("ENABLED", "tarena18", w / 2, h / 2, Color(255, 255, 255), 1, 1)
			else
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(255, 50, 50, 10))
				draw.SimpleText("DISABLED", "tarena18", w / 2, h / 2, Color(255, 255, 255), 1, 1)
			end
			if s:IsHovered() then
				draw.RoundedBox(design.roundcorners, 0, 0, w, h, Color(0, 0, 0, 50))
			end
		end
	end

	return section, checkbox
end

function tarena.ui.CreateHolder(parent)
	local holder = vgui.Create("DPanel", parent)
	holder.Paint = function() end

	return holder
end

net.Receive("tarena_sendtext", function()
	local t = net.ReadTable()
	chat.AddText(unpack(t))
end)

function tarena.Notify(msg)
	notification.AddLegacy(msg, 2, 4)
	surface.PlaySound("buttons/lightswitch2.wav")
end

net.Receive("tarena_notify", function()
	local typ = net.ReadInt(3)
	if typ == 0 then
		tarena.Notify(net.ReadString())
	else
		chat.AddText(unpack(net.ReadTable()))
	end
end)

tarena.ui.CreateFonts()
