-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/scoreboard/cl_scoreboard.lua

if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local PlySteamID = PlyMeta.SteamID
local PlyNick = PlyMeta.Nick
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local pairs = pairs
local draw_SimpleText = draw.SimpleText
local surface_SetDrawColor = surface.SetDrawColor
local surface_DrawRect = surface.DrawRect

zpn = zpn or {}
zpn.Scoreboard = zpn.Scoreboard or {}

zpn.ScoreList = zpn.ScoreList or {}
local InsideTop10 = false

net.Receive("zpn_scoreboard_send", function(len)
	zclib.Debug("zpn_scoreboard_send Len: " .. len)

	local dataLength = net.ReadUInt(16)
	local boardDecompressed = util.Decompress(net.ReadData(dataLength))
	local scorelist = util.JSONToTable(boardDecompressed)

	local YourScore = net.ReadUInt(32)

	if scorelist then
		zpn.ScoreList = {}

		local id = PlySteamID(LocalPlayer())
		for k, v in pairs(scorelist) do
			if v and v.id == id then
				InsideTop10 = true
				v.name = v.name
				break
			end
		end

		if not InsideTop10 then

			local name = PlyNick(LocalPlayer())
			if string.len(name) > 15 then
				name = string.gsub( name, "[^%w_]", "" )
				name = string.sub(name, 1, 15)
			end

			scorelist[table.Count(scorelist)] = {
				name = name,
				val = YourScore,
				id = PlySteamID(LocalPlayer())
			}
		end

		table.CopyFromTo(scorelist, zpn.ScoreList)
	end
end)

function zpn.Scoreboard.Initialize(Scoreboard)
    zclib.Debug("zpn.Scoreboard.Initialize")
	zclib.EntityTracker.Add(Scoreboard)
	Scoreboard.HasEffect = false
end

local function DrawItem(textA, textB, first, pos)
	if first then
		surface.SetDrawColor(color_white)
		surface.SetMaterial(zpn.Theme.Scoreboard.materials["item"])
		surface.DrawTexturedRect(-100, -40, 250, 40)

		surface.SetDrawColor(color_white)
		surface.SetMaterial(zpn.Theme.Scoreboard.materials["icon"])
		surface.DrawTexturedRect(45, -32, 25, 25)

		draw.SimpleText(textA, zclib.GetFont("zpn_scoreboard_item_font01"), -85, -20, zpn.Theme.Design.color03, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(textB, zclib.GetFont("zpn_scoreboard_item_font01"), 80, -20, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		surface.SetDrawColor(color_white)
		surface.SetMaterial(zpn.Theme.Scoreboard.materials["first"])
		surface.DrawTexturedRect(-145, -35, 35, 35)
	else
		surface.SetDrawColor(color_white)
		surface.SetMaterial(zpn.Theme.Scoreboard.materials["item"])
		surface.DrawTexturedRect(-100, -65 + (35 * pos), 250, 30)

		surface.SetDrawColor(color_white)
		surface.SetMaterial(zpn.Theme.Scoreboard.materials["icon"])
		surface.DrawTexturedRect(47, -60 + (35 * pos), 20, 20)

		draw.SimpleText(textA, zclib.GetFont("zpn_scoreboard_item_font02"), -85, -50 + (35 * pos), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(textB, zclib.GetFont("zpn_scoreboard_item_font02"), 80, -50 + (35 * pos), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(pos, zclib.GetFont("zpn_scoreboard_item_font02"), -135, -48 + (35 * pos), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

function zpn.Scoreboard.OnDraw(Scoreboard)
	if zclib.Convar.Get("zclib_cl_drawui") ~= 1 then return end
	if not zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(Scoreboard), 500) then return end

	cam.Start3D2D(Scoreboard:LocalToWorld(zpn.Theme.Scoreboard.hud_pos), Scoreboard:LocalToWorldAngles(Angle(0, 90, 90)), 0.1)

	if Scoreboard.TextData == nil then
		local str = zpn.Theme.Scoreboard.title
		local font = zclib.util.FontSwitch(str, 17, zclib.GetFont("zpn_scoreboard_font01"), zclib.GetFont("zpn_scoreboard_font01_small"))

		Scoreboard.TextData = {
			txt = str,
			font = font
		}
	end

	draw.SimpleText(Scoreboard.TextData.txt, Scoreboard.TextData.font, 2, -78, zpn.Theme.Design.color02, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(Scoreboard.TextData.txt, Scoreboard.TextData.font, 0, -80, zpn.Theme.Design.color01, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	if #zpn.ScoreList > 0 then
		DrawItem(zpn.ScoreList[1].name, zpn.ScoreList[1].val, true, nil)

		for i = 2, #zpn.ScoreList do
			if zpn.ScoreList[i] then
				DrawItem(zpn.ScoreList[i].name, zpn.ScoreList[i].val, false, i)
			end
		end
	end

	cam.End3D2D()
end

