-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/pharma/cl_pharma.lua
include("mutiny_jobs/pharma/blues_pharm_config.lua")
include("mutiny_jobs/pharma/blues_pharm_translation.lua")

BLUES_PHARMA = BLUES_PHARMA or {}

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local PlyMeta = FindMetaTable("Player")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local PlyGetEyeTrace = PlyMeta.GetEyeTrace
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local pairs = pairs
local CurTime = CurTime
local FrameTime = FrameTime
local math_Clamp = math.Clamp

BLUES_PHARMA.PooledMaterials = BLUES_PHARMA.PooledMaterials or {}

BLUES_PHARMA.SelectedChemical = BLUES_PHARMA.SelectedChemical  or nil

BLUES_PHARMA.LiquidMaterialTable = {
	["$basetexture"] = "blues_pharm/beaker_liquid_color",
	["$envmap"] = "env_cubemap",
	["$envmaptint"] = Vector(255 * 0.2, 255 * 0.2, 255 * 0.2),
	["$envmapcontrast"] = 0.5,
	["$envmapsaturation"] = 0,
	["$envmapfresnel"] = 1,
	["$color2"] = Vector(1,1,1)
}

hook.Add( "PreDrawHalos", "BLUES_PHARMA_HOLOS", function()
	if IsValid(BLUES_PHARMA.SelectedChemical) then
		local rate = (math.sin(CurTime() * 8) + 1) / 2
		halo.Add({BLUES_PHARMA.SelectedChemical}, BLUES_PHARMA:LerpColor(Color(0, 0, 0), Color(255, 255, 255), rate), 10, 10, 3, true)
	end
end)

local UIOffset = -30

hook.Add("HUDPaint", "BLUES_PHARMA_DRAW_CHEMICAL", function()
	if IsValid(BLUES_PHARMA.SelectedChemical) then
		local ss = ScrH() / 1080
		UIOffset = Lerp(10 * FrameTime(), UIOffset, -40 * ss)

		surface.SetFont("BP_Chemical_UI_Name")
		local str = "'"..string.upper(BLUES_PHARMA.Chemicals[BLUES_PHARMA.SelectedChemical.ChemicalID].name).."' "..BLUES_PHARMA.TRANS.Selected
		local lenX, lenY = surface.GetTextSize(str)
		lenX = math.Clamp(lenX, 400 * ss, 1920)

		local round = math.floor(UIOffset)

		local backgroundXPos = math.floor(ScrW()/2 - ((lenX/2) + 10 * ss))

		draw.RoundedBoxEx(8 * ss, backgroundXPos, ScrH() - 155 * ss - round, lenX + 20 * ss, 60 * ss, Color(45, 52, 54, 240), true, true, false, false)
		draw.RoundedBox(0, backgroundXPos, ScrH() - 95 * ss - round, lenX + 20 * ss, 110 * ss, Color(45, 52, 54, 200))

		draw.SimpleText(str, "BP_Chemical_UI_Name", ScrW()/2  + 3 * ss, ScrH() - 123 * ss - round, Color(0,0, 0,255), 1, 1)
		draw.SimpleText(str, "BP_Chemical_UI_Name", ScrW()/2, ScrH() - 126 * ss - round, BLUES_PHARMA.Chemicals[BLUES_PHARMA.SelectedChemical.ChemicalID].color, 1, 1)

		draw.SimpleText(BLUES_PHARMA.TRANS.Pour, "BP_Chemical_UI_Name2", ScrW()/2 + 1 * ss, ScrH() - 78 * ss - round, Color(0,0, 0,255), 1, 1)
		draw.SimpleText(BLUES_PHARMA.TRANS.Pour, "BP_Chemical_UI_Name2", ScrW()/2, ScrH() - 80 * ss - round, Color(223, 230, 233), 1, 1)

		draw.SimpleText(BLUES_PHARMA.TRANS.Cancel, "BP_Chemical_UI_Name2", ScrW()/2 + 1 * ss, ScrH() - 55 * ss - round, Color(0,0, 0,255), 1, 1)
		draw.SimpleText(BLUES_PHARMA.TRANS.Cancel, "BP_Chemical_UI_Name2", ScrW()/2, ScrH() - 57 * ss - round, Color(223, 230, 233), 1, 1)
	else
		UIOffset = -200
	end
end)

hook.Add("Think","BLUES_PHARMA_DESELECT", function()
	if IsValid(BLUES_PHARMA.SelectedChemical) then
		if input.IsButtonDown(KEY_X) then
			BLUES_PHARMA:DeselectChemical()
		else

			if EntGetPos(LocalPlayer()):Distance(EntGetPos(BLUES_PHARMA.SelectedChemical)) > 250 then
				BLUES_PHARMA:DeselectChemical()
			end
		end
	end
end)

function BLUES_PHARMA:LerpColor(a, b, t)
	local vec = LerpVector(t, Vector(a.r, a.g, a.b), Vector(b.r, b.g, b.b))
	return Color(vec.x, vec.y, vec.z)
end

function BLUES_PHARMA:Berp(t, s, e)
	t = math.Clamp(t, 0, 1)
	t = (math.sin(t * math.pi * (2.7 * t * t * t)) * math.pow(1 - t, 2.2) + t) * (1 + (1.2 * (1 - t)))
	return s + (e - s) * t
end

function BLUES_PHARMA:Sinerp(t, s, e)
	return Lerp(math.sin(t * math.pi * 0.5), s, e)
end

function BLUES_PHARMA:CalcCubicSpline(p0, p1, p2, t)
	return LerpVector(t, LerpVector(t, p0, p1), LerpVector(t, p1, p2))
end

function BLUES_PHARMA:DeselectChemical()
	BLUES_PHARMA.SelectedChemical = nil
	net.Start("BLUES_PHARMA_SELECT")
	net.SendToServer()
end

function BLUES_PHARMA:GetPooledMaterial()
	for k, v in pairs(BLUES_PHARMA.PooledMaterials) do
		if not v.inUse then
			v.inUse = true
			return v
		end
	end

	local id = #BLUES_PHARMA.PooledMaterials + 1
	local mat = CreateMaterial("bp_liquid_"..id, "VertexLitGeneric", BLUES_PHARMA.LiquidMaterialTable)
	local pooledTable = {
		inUse = true,
		material = mat,
		materialName = "!bp_liquid_"..id,
		index = id
	}

	BLUES_PHARMA.PooledMaterials[id] = pooledTable

	return BLUES_PHARMA.PooledMaterials[id]
end

function BLUES_PHARMA:SetMaterialColor(pooledID, color)
	BLUES_PHARMA.PooledMaterials[pooledID].material:SetVector("$color2", Vector(color.r / 255, color.g /255, color.b / 255))
end

function BLUES_PHARMA:MixColors(colorTables)
	local newCol = Color(0,0,0)

	local r = 0
	local g = 0
	local b = 0

	for i = 1 , #colorTables do
		r = r + colorTables[i].r
		g = g + colorTables[i].g
		b = b + colorTables[i].b
	end

	local count = table.Count(colorTables)

	newCol = Color(r / count, g / count , b / count , 255)

	return newCol
end

local measure_overlay = Material("blues_pharm/ui/measure_overlay.png", "smooth")
local measure_liquid = Material("blues_pharm/ui/measure_liquid.png", "smooth")
local measure_bottom_mask = Material("blues_pharm/ui/measure_bottom_mask.png", "smooth")

BLUES_PHARMA.MeasureWindowOpen = false

function BLUES_PHARMA:ShowMeasurmentUI()
	if BLUES_PHARMA.MeasureWindowOpen then return end
	BLUES_PHARMA.MeasureWindowOpen = true

	local frame = vgui.Create("DFrame")
	frame:SetSize(ScrW(), ScrH())
	frame:Center()
	frame:MakePopup()
	frame:SetTitle("")
	frame:ShowCloseButton(false)
	frame.Close = function(s)
		BLUES_PHARMA.MeasureWindowOpen = false
		s:Remove()
		if IsValid(BLUES_PHARMA.SelectedChemical) then
			BLUES_PHARMA:DeselectChemical()
		end
	end

	frame.Paint = function() end

	local mesurePanel = vgui.Create("DPanel", frame)
	mesurePanel:SetSize(ScrW(), 614)
	mesurePanel:Center()
	mesurePanel.lerpPos = 0
	mesurePanel.truePos = 0
	mesurePanel.yPos = 0
	mesurePanel.Paint = function(s, w, h)
		if not IsValid(BLUES_PHARMA.SelectedChemical) then return end

		local mouseY = gui.MouseY()
		local x, _y = s:ScreenToLocal(0, mouseY)

		local y = (math.Round(((math.Clamp((_y - (210 * 0.6)) * 2, 0, h) / h) * 300) / 60) * 60) / 300

		local liquid = math.Clamp(BLUES_PHARMA.SelectedChemical:GetLiquidAmount(), 0, 300)

		s.lerpPos = Lerp(15 * FrameTime(), s.lerpPos, y)
		s.truePos = y
		s.yVal = y

		render.SetScissorRect(0, 0, ScrW(), (ScrH()/2) + 150, true)

		surface.SetMaterial(measure_liquid)
		surface.SetDrawColor(BLUES_PHARMA.Chemicals[BLUES_PHARMA.SelectedChemical.ChemicalID].color)
		surface.DrawTexturedRectRotated(w/2, (h/2) + Lerp(s.lerpPos, 0, 315), 488 * 0.6, 1023 * 0.6, 0)

		render.SetScissorRect(0,0,0,0,false)

		surface.SetMaterial(measure_bottom_mask)
		surface.DrawTexturedRectRotated(w/2, h/2, 488 * 0.6, 1023 * 0.6, 0)

		surface.SetMaterial(measure_overlay)
		surface.SetDrawColor(Color(255,255,255,255))
		surface.DrawTexturedRectRotated(w/2, h/2, 488 * 0.6, 1023 * 0.6, 0)
	end

	mesurePanel.Think = function(s)
		if input.IsButtonDown(KEY_ESCAPE) or
			input.IsButtonDown(KEY_X) or
			 input.IsButtonDown(MOUSE_RIGHT) then
			frame:Close()
			BLUES_PHARMA:DeselectChemical()
		elseif input.IsButtonDown(MOUSE_LEFT) then
			net.Start("BLUES_PHARMA_POUR")
			net.WriteFloat(s.yVal or 0)
			net.SendToServer()
			BLUES_PHARMA.SelectedChemical = nil
			frame:Close()
		end
	end
end

function BLUES_PHARMA:FormatTime(seconds)
	local seconds = tonumber(seconds)

	hours = string.format("%02.f", math.floor(seconds/3600))
	mins = string.format("%02.f", math.floor(seconds/60 - (hours*60)))
	secs = string.format("%02.f", math.floor(seconds - hours*3600 - mins *60))

	return mins..":"..secs
end

BLUES_PHARMA.BookPage = 1
BLUES_PHARMA.BookIsOpen = false

local bookMat = Material("blues_pharm/ui/book.png", "noclamp smooth")
local arrowMat = Material("blues_pharm/ui/arrow_right.png", "noclamp smooth")
local minPage = 1
local maxPage = #BLUES_PHARMA.Pages

local escapeKeys = {
	KEY_W,
	KEY_A,
	KEY_S,
	KEY_D,
	KEY_X,
	KEY_ESCAPE,
	MOUSE_RIGHT,
	KEY_E
}

function BLUES_PHARMA:OpenGuideBook()
	if BLUES_PHARMA.BookIsOpen then return end
	BLUES_PHARMA.BookIsOpen = true
	local scale = math.min(1, (ScrW() - 24) / 1024, (ScrH() - 24) / 768)
	local function S(n) return math.max(1, math.floor(n * scale)) end
	local titleFont = "BP_BOOK_TITLE_" .. S(36)
	local bodyFont = "BP_BOOK_BODY_" .. S(22)
	local pageFont = "BP_BOOK_PAGE_" .. S(20)
	surface.CreateFont(titleFont, {font = "Arial", size = S(36), weight = 700})
	surface.CreateFont(bodyFont, {font = "Arial", size = S(22), weight = 400})
	surface.CreateFont(pageFont, {font = "Arial", size = S(20), weight = 400})
	local frame = vgui.Create("DFrame")
	BLUES_PHARMA.BookFrame = frame
	frame:SetSize(S(1024), S(768))
	frame:Center()
	frame:SetTitle("")
	frame.openTime = CurTime() + 0.5
	frame:ShowCloseButton(false)
	frame.Paint = function(s, w, h)
		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(bookMat)
		surface.DrawTexturedRect(0, 0, w, h)
	end
	frame.OnRemove = function(s)
		BLUES_PHARMA.BookIsOpen = false
		if BLUES_PHARMA.BookFrame == s then BLUES_PHARMA.BookFrame = nil end
	end
	frame.Think = function(s)
		if CurTime() <= s.openTime then return end
		for _, key in ipairs(escapeKeys) do
			if input.IsButtonDown(key) then s:Close() return end
		end
		if input.IsButtonDown(MOUSE_LEFT) then
			local p = vgui.GetHoveredPanel()
			if not IsValid(p) or not (p == s or p:HasParent(s)) then s:Close() end
		end
	end
	local function Text(parent, text, font, gap)
		local label = vgui.Create("DLabel", parent)
		label:Dock(TOP)
		label:DockMargin(0, 0, S(8), S(gap or 16))
		label:SetFont(font or bodyFont)
		label:SetTextColor(Color(0, 0, 0))
		label:SetText(tostring(text or ""))
		label:SetWrap(true)
		label:SetAutoStretchVertical(true)
		label:SetContentAlignment(7)
		return label
	end
	frame.RenderPage = function(s, pageID)
		BLUES_PHARMA.BookPage = math.Clamp(pageID, minPage, maxPage)
		if IsValid(s.contentPanel) then s.contentPanel:Remove() end
		local content = vgui.Create("Panel", s)
		s.contentPanel = content
		content:SetSize(s:GetWide(), s:GetTall())
		local left = vgui.Create("DScrollPanel", content)
		left:SetPos(S(80), S(100))
		left:SetSize(S(370), S(545))
		local right = vgui.Create("DScrollPanel", content)
		right:SetPos(S(552), S(100))
		right:SetSize(S(370), S(545))
		local page = BLUES_PHARMA.Pages[BLUES_PHARMA.BookPage]
		if page.type == "header" then
			Text(left, page.title, titleFont, 28)
			Text(left, page.contents)
			Text(right, page.contentsRight)
		elseif page.type == "recipe" then
			local recipe = BLUES_PHARMA.Medicines[page.recipeID]
			Text(left, recipe.name, titleFont, 20)
			Text(left, page.desc)
			Text(left, "Effects", titleFont, 14)
			Text(left, page.effects)
			Text(right, "Recipe", titleFont, 20)
			Text(right, BLUES_PHARMA.TRANS.BOOK.Pour)
			for chemical, amount in SortedPairs(recipe.recipe) do
				Text(right, BLUES_PHARMA.Chemicals[chemical].name .. "  " .. amount .. "ml", bodyFont, 6)
			end
			Text(right, string.format(BLUES_PHARMA.TRANS.BOOK.PourComplete, BLUES_PHARMA:FormatTime(recipe.cookTime)))
			Text(right, string.format(BLUES_PHARMA.TRANS.BOOK.CookComplete, BLUES_PHARMA:FormatTime(recipe.freezeTime)))
			Text(right, BLUES_PHARMA.TRANS.BOOK.FreezeComplete)
		end
		for side = 0, 1 do
			local number = vgui.Create("DLabel", content)
			number:SetPos(S(40 + side * 472), S(668))
			number:SetSize(S(467), S(30))
			number:SetFont(pageFont)
			number:SetText((BLUES_PHARMA.BookPage - 1) * 2 + side + 1)
			number:SetTextColor(Color(0, 0, 0))
			number:SetContentAlignment(5)
		end
		for _, direction in ipairs({-1, 1}) do
			local step = direction
			local button = vgui.Create("DButton", content)
			button:SetPos(step == 1 and s:GetWide() - S(120) or S(56), s:GetTall() - S(120))
			button:SetSize(S(64), S(64))
			button:SetText("")
			button:SetEnabled(BLUES_PHARMA.BookPage + step >= minPage and BLUES_PHARMA.BookPage + step <= maxPage)
			button.Paint = function(p, w, h)
				surface.SetMaterial(arrowMat)
				surface.SetDrawColor(255, 255, 255, p:IsEnabled() and 255 or 60)
				local size = p:IsHovered() and w or w * 0.8
				surface.DrawTexturedRectRotated(w / 2, h / 2, size, size, step == 1 and 0 or 180)
			end
			button.DoClick = function()
				s:RenderPage(BLUES_PHARMA.BookPage + step)
			end
		end
	end
	frame:RenderPage(BLUES_PHARMA.BookPage)
	frame:MakePopup()
end


net.Receive("BLUES_PHARMA_OPEN_MEASURE", function() BLUES_PHARMA:ShowMeasurmentUI() end)

local beamMat = Material("blues_pharm/ui/beam")

hook.Add("PostDrawTranslucentRenderables", "BLUES_PHARMA_POUR_BEAM", function(sky)
	if sky then return end

	if IsValid(BLUES_PHARMA.SelectedChemical) then
		local origin = EntGetPos(BLUES_PHARMA.SelectedChemical)
		local hitPos = PlyGetEyeTrace(LocalPlayer()).HitPos
		local texturePos = 0

		local p0 = origin + Vector(0,0,17)
		local p1 = Lerp(0.5, hitPos, origin) + Vector(0,0,Lerp(math.Clamp(origin:Distance(hitPos) / 750, 0, 1), 40, 250))
		local p2 = hitPos + Vector(0,0,2)

		local steps = 32

		render.SetMaterial(beamMat)

		render.StartBeam(steps + 1)

		local _point =  1/steps
		local _point2 =  0
		local _vec1 = BLUES_PHARMA:CalcCubicSpline(p0, p1, p2, _point)
		local _vec2 = BLUES_PHARMA:CalcCubicSpline(p0, p1, p2, _point2)

		local dist = _vec2:Distance(_vec1) / 25

		for i = 0, steps do
			local point =  i/steps
			local vec1 = BLUES_PHARMA:CalcCubicSpline(p0, p1, p2, point)

			texturePos = texturePos + dist

			render.AddBeam(vec1, 8, texturePos, Color(255,255,255), true, true)
		end

		cam.IgnoreZ(true)
		render.SetColorModulation(0.1,0,0)
		render.EndBeam()
		cam.IgnoreZ(false)
	end
end)

net.Receive("BLUES_PHARMA_OPEN_BOOK", function()
	BLUES_PHARMA:OpenGuideBook()
end)

net.Receive("BLUES_PHARMA_SELECT", function()
	local ent = net.ReadEntity()
	BLUES_PHARMA.SelectedChemical = ent
end)

net.Receive("BLUES_PHARMA_BEAKER_CONTENTS", function()
	local e = net.ReadEntity()
	local contents = net.ReadTable()

	if IsValid(e) then
		e.BPContents = contents

		e:UpdateColor()
	end
end)

net.Receive("BLUES_PHARMA_BEAKER_CONTENTS_ALL", function()
	local data = net.ReadTable()

	for k, v in pairs(data) do
		if IsValid(v[1]) then
			v[1].BPContents = v[2]
			if v[1].UpdateColor then
				v[1]:UpdateColor()
			end
		end
	end
end)

net.Receive("BLUES_PHARMA_UPDATE_MAT", function()
	local state = net.ReadBool()
	local ent = net.ReadEntity()

	if not IsValid(ent) then return end

	local mat = ent.liquidMat.material

	if state then
		mat:SetTexture("$basetexture", "blues_pharm/beaker_liquid_frozen_color")
	else
		mat:SetTexture("$basetexture", "blues_pharm/beaker_liquid_color")
	end
end)

hook.Add( "InitPostEntity", "BLUES_PHARMA:RequestContents", function()
	net.Start("BLUES_PHARMA_BEAKER_CONTENTS_ALL")
	net.SendToServer()
end )

surface.CreateFont( "BP_BOOK_TITLE", {
	font = "Arial",
	extended = false,
	size = math.Round(50 * (ScrH() / 1080)),
	weight = 600,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "BP_BOOK_CONTENTS", {
	font = "Arial",
	extended = false,
	size = math.Round(23 * (ScrH() / 1080)),
	weight = 300,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "BP_BOOK_PAGE", {
	font = "Arial",
	extended = false,
	size = math.Round(24 * (ScrH() / 1080)),
	weight = 300,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "BP_Chemical_Title", {
	font = "Roboto",
	extended = false,
	size = math.Round(35 * (ScrH() / 1080)),
	weight = 500,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "BP_Chemical_Amount", {
	font = "Roboto",
	extended = false,
	size = math.Round(30 * (ScrH() / 1080)),
	weight = 500,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "BP_Chemical_Amount2", {
	font = "Roboto",
	extended = false,
	size = math.Round(25 * (ScrH() / 1080)),
	weight = 500,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "BP_Chemical_UI_Name", {
	font = "Roboto Lt",
	extended = false,
	size = math.Round(50 * (ScrH() / 1080)),
	weight = 300,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "BP_Chemical_UI_Name2", {
	font = "Roboto Lt",
	extended = false,
	size = math.Round(25 * (ScrH() / 1080)),
	weight = 200,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )

surface.CreateFont( "BP_Chemical_UI_Name3", {
	font = "Roboto Lt",
	extended = false,
	size = math.Round(80 * (ScrH() / 1080)),
	weight = 300,
	blursize = 0,
	scanlines = 0,
	antialias = true,
	underline = false,
	italic = false,
	strikeout = false,
	symbol = false,
	rotary = false,
	shadow = false,
	additive = false,
	outline = false,
} )
