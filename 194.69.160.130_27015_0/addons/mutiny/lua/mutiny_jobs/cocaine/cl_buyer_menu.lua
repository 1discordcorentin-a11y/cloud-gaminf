-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/cocaine/cl_buyer_menu.lua
local D = MutinyUI.Dialogue

local GLASSES = "models/craphead_scripts/the_cocaine_factory/utility/sunglasses.mdl"
local GLASSES_LIFT = Vector(0, 0, 2.2)
local PACKS = Color(225, 229, 236)

local function col(k) return zclib.colors[k] end
local function accent() return col("green01") end

local function decorate(mdl)
	local glasses = ClientsideModel(GLASSES, RENDERGROUP_OPAQUE)
	if not IsValid(glasses) then return end
	glasses:SetNoDraw(true)
	mdl.glasses = glasses
	mdl.OnRemove = function() if IsValid(glasses) then glasses:Remove() end end
	function mdl:PostDrawModel(e)
		if not IsValid(self.glasses) then return end
		local b = e:LookupBone("ValveBiped.Bip01_Head1")
		local att = e:GetAttachment(1)
		if not b or not att then return end
		local p = e:GetBonePosition(b)
		if not p then return end
		self.glasses:SetPos(p + GLASSES_LIFT)
		self.glasses:SetAngles(att.Ang)
		self.glasses:SetupBones()
		self.glasses:DrawModel()
	end
end

local function offer(list, values, options, choose)
	local packs, payout = values[1] or 0, values[2] or 0

	local card = vgui.Create("DPanel", list)
	card:Dock(TOP)
	card:SetTall(96 * zclib.hM)
	card:DockMargin(0, 0, 0, 12 * zclib.hM)
	card.Paint = function(s, w, h)
		draw.RoundedBox(6, 0, 0, w, h, col("ui00"))
		surface.SetDrawColor(ColorAlpha(accent(), 26))
		surface.DrawRect(0, 0, 3, h)
		draw.SimpleText("THE OFFER", zclib.GetFont("mcoke_small"), 18 * zclib.wM, 16 * zclib.hM, accent(), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
		draw.SimpleText("Packs in the box", zclib.GetFont("mcoke_resp"), 18 * zclib.wM, h * 0.5 + 4 * zclib.hM, col("text01"), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText(tostring(packs), zclib.GetFont("mcoke_resp"), 18 * zclib.wM, h - 10 * zclib.hM, PACKS, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
		draw.SimpleText("PAYOUT", zclib.GetFont("mcoke_small"), w - 18 * zclib.wM, 18 * zclib.hM, col("text01"), TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
		draw.SimpleText("+" .. zclib.Money.Display(payout), zclib.GetFont("mcoke_money"), w - 18 * zclib.wM, h - 14 * zclib.hM, accent(), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
	end

	local accept = vgui.Create("DButton", list)
	accept:Dock(TOP)
	accept:DockMargin(0, 0, 0, 8 * zclib.hM)
	accept:SetTall(46 * zclib.hM)
	accept:SetText("")
	accept.hv = 0
	accept.Paint = function(s, w, h)
		s.hv = Lerp(FrameTime() * 12, s.hv, s:IsHovered() and 1 or 0)
		draw.RoundedBox(5, 0, 0, w, h, ColorAlpha(accent(), 26 + s.hv * 50))
		zclib.util.DrawOutlinedBox(0, 0, w, h, 2, accent())
		draw.SimpleText("SELL IT", zclib.GetFont("mcoke_resp"), w * 0.5, h * 0.5, accent(), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	accept.DoClick = function()
		surface.PlaySound("ui/buttonclickrelease.wav")
		net.Start("MCocaine_Sell")
		net.SendToServer()
		D.Leave()
	end

	D.Button(list, "", options[1].text, function() choose(1) end)
end

D.Theme("tyrone", {
	title = "TYRONE JOHNSON",
	name = "TYRONE JOHNSON",
	subtitle = "Cartel buyer. Bring product, leave rich.",
	model = "models/Humans/Group03/Male_01.mdl",
	prefix = "mcoke",
	fonts = { { "title", 17 }, { "name", 13 }, { "line", 9 }, { "resp", 7.5 }, { "small", 6, "Nexa Light" }, { "money", 11 } },
	speechTall = 184,
	accent = accent,
	light = accent,
	decorate = decorate,
	views = { offer = offer },
})

