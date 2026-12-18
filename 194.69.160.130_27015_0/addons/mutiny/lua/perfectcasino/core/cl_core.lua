-- oink.industries
-- lua source: addons/mutiny/lua/perfectcasino/core/cl_core.lua
if not file.Exists("pcasino_data", "DATA") then
	file.CreateDir("pcasino_data")
	file.CreateDir("pcasino_data/ui")
end

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntGetClass = EntMeta.GetClass
local PlyGetVehicle = PlyMeta.GetVehicle
local LocalPlayer = LocalPlayer

local PCASINO_PLACEHOLDER = Material("vgui/white")

local function PCasinoValidPNG(diskPath)
	local f = file.Open(diskPath, "rb", "DATA")
	if not f then return false end
	if f:Size() < 64 then f:Close() return false end
	local magic = f:Read(4)
	f:Close()
	return magic == "\137PNG"
end

PerfectCasino.Icons = {}
PerfectCasino.IconsList = {}
function PerfectCasino.Core.AddIcon(id, name, url)
	local diskPath = "pcasino_data/ui/"..id..".png"
	local valid = PCasinoValidPNG(diskPath)
	PerfectCasino.Icons[id] = {
		name = name,
		url = url,
		diskPath = diskPath,
		matPath = "data/"..diskPath,
		mat = valid and Material("data/"..diskPath, "noclamp smooth") or PCASINO_PLACEHOLDER,
		loaded = valid
	}

	table.insert(PerfectCasino.IconsList, id)
end

PerfectCasino.Core.AddIcon("anything", "Anything", "https://cdn.mty.gg/pcasino/anything.png")

PerfectCasino.Core.AddIcon("bell", "Bell", "https://cdn.mty.gg/pcasino/bell.png")
PerfectCasino.Core.AddIcon("berry", "Strawberry", "https://cdn.mty.gg/pcasino/berry.png")
PerfectCasino.Core.AddIcon("cherry", "Cherry", "https://cdn.mty.gg/pcasino/cherry.png")
PerfectCasino.Core.AddIcon("clover", "Clover", "https://cdn.mty.gg/pcasino/clover.png")
PerfectCasino.Core.AddIcon("diamond", "Diamond", "https://cdn.mty.gg/pcasino/diamond.png")
PerfectCasino.Core.AddIcon("dollar", "Dollar", "https://cdn.mty.gg/pcasino/dollar.png")
PerfectCasino.Core.AddIcon("melon", "Watermelon", "https://cdn.mty.gg/pcasino/melon.png")
PerfectCasino.Core.AddIcon("seven", "Seven", "https://cdn.mty.gg/pcasino/seven.png")

PerfectCasino.Core.AddIcon("gold", "Gold Bars", "https://cdn.mty.gg/pcasino/gold.png")
PerfectCasino.Core.AddIcon("coins", "Coins", "https://cdn.mty.gg/pcasino/coins.png")
PerfectCasino.Core.AddIcon("emerald", "Emerald", "https://cdn.mty.gg/pcasino/emerald.png")
PerfectCasino.Core.AddIcon("bag", "Money Bag", "https://cdn.mty.gg/pcasino/bag.png")
PerfectCasino.Core.AddIcon("bar", "Gold Bar", "https://cdn.mty.gg/pcasino/bar.png")
PerfectCasino.Core.AddIcon("coin", "Coin", "https://cdn.mty.gg/pcasino/coin.png")
PerfectCasino.Core.AddIcon("vault", "Vault", "https://cdn.mty.gg/pcasino/vault.png")
PerfectCasino.Core.AddIcon("chest", "Treasure Chest", "https://cdn.mty.gg/pcasino/chest.png")

PerfectCasino.Core.AddIcon("mystery_1", "Mystery Wheel 1", "https://cdn.mty.gg/pcasino/mystery_1.png")
PerfectCasino.Core.AddIcon("mystery_2", "Mystery Wheel 2", "https://cdn.mty.gg/pcasino/mystery_2.png")
PerfectCasino.Core.AddIcon("mystery_3", "Mystery Wheel 3", "https://cdn.mty.gg/pcasino/mystery_3.png")
PerfectCasino.Core.AddIcon("dolla", "Dolla", "https://cdn.mty.gg/pcasino/dolla.png")

local function PCasinoFetchIcon(k, v)
	http.Fetch(v.url, function(body, len, headers, code)
		if code ~= 200 or not body or #body < 64 or string.sub(body, 1, 4) ~= "\137PNG" then return end
		file.Write(v.diskPath, body)
		if PCasinoValidPNG(v.diskPath) then
			v.mat = Material(v.matPath, "noclamp smooth")
			v.loaded = true
		end
	end)
end

function PerfectCasino.Core.LoadIcons()
	for k, v in pairs(PerfectCasino.Icons) do
		if PCasinoValidPNG(v.diskPath) then
			if not v.loaded then
				v.mat = Material(v.matPath, "noclamp smooth")
				v.loaded = true
			end
			continue
		end
		if file.Exists(v.diskPath, "DATA") then
			file.Delete(v.diskPath)
		end
		PCasinoFetchIcon(k, v)
	end
end

hook.Add("HUDPaint", "pVault:LoadIcons", function()
	hook.Remove("HUDPaint", "pVault:LoadIcons")
	PerfectCasino.Core.LoadIcons()
end)

local draw_simpletext = draw.SimpleText
hook.Add("HUDPaint", "pVault:ChairLeave", function()
	local myChair = PlyGetVehicle(LocalPlayer())
	if (not IsValid(myChair)) or (not IsValid(myChair:GetParent())) then return end
	if not (EntGetClass(myChair:GetParent()) == "pcasino_chair") then return end

	draw_simpletext(PerfectCasino.Translation.UI.LeaveSeat, "pCasino.Entity.Bid", ScrW()*0.5, ScrH(), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
end)

net.Receive("pCasino:FreeSpin", function()
	PerfectCasino.Spins = net.ReadUInt(6)
end)


