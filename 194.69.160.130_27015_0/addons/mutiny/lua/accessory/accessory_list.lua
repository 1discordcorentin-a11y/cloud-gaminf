-- oink.industries
-- lua source: addons/mutiny/lua/accessory/accessory_list.lua

SH_SLOT_HEAD = 1
SH_SLOT_EYES = 2
SH_SLOT_MOUTH = 4
SH_SLOT_BACK = 8
SH_SLOT_NECK = 16

SH_ACC.List = {}

local precached = {}

function SH_ACC:AddAccessory(id, data)
	local mdl = data.mdl
	local slots = data.slot or data.slots

	assert(id and id ~= "", "empty accessory id")
	assert(mdl and id ~= "", "empty model name")
	assert(slots and slots > 0, "unassigned slot")

	local name = data.name or "Accessory"
	local price = data.price or 0

	local skin = data.skin or 0
	local bodygroups = data.bodygroups or {}
	local material = data.material or ""
	local color = data.color or Color(255, 255, 255)
	local scale = data.scale or 1
	local canPurchase = data.canPurchase or nil
	local canSell = data.canSell or nil
	local usergroups = data.usergroups or nil
	local steamids = data.steamids or nil

	assert(self.List[id] == nil, "accessory with id '" .. id .. "' already exists")

	self.List[id] = {
		id = id,
		mdl = mdl:lower(),
		slots = slots,

		name = name,
		price = price,

		skin = skin,
		bodygroups = bodygroups,
		material = material,
		color = color,
		scale = scale,

		canPurchase = canPurchase,
		canSell = canSell,
		usergroups = usergroups,
		steamids = steamids,
	}

	return self.List[id]
end

function SH_ACC:GetAccessory(id)
	return self.List[id]
end

function SH_ACC:CopyAccessory(id, acc, data)
	local newacc = table.Copy(acc)
	for k, v in pairs (data) do
		newacc[k] = v
	end

	return self:AddAccessory(id, newacc)
end

local New = function(...)
	return SH_ACC:AddAccessory(...)
end

local Copy = function(...)
	return SH_ACC:CopyAccessory(...)
end

	local a = New("symbolcap1", {name = "Cap [Gray F]", price = 5000, mdl = "models/modified/hat07.mdl", slot = SH_SLOT_HEAD})
	Copy("symbolcap2", a, {name = "Cap [Black F]", skin = 1})
	Copy("symbolcap3", a, {name = "Cap [Light Gray C]", skin = 2})
	Copy("symbolcap4", a, {name = "Cap [White LS]", skin = 3})
	Copy("symbolcap5", a, {name = "Cap [Green Feud]", skin = 4})
	Copy("symbolcap6", a, {name = "Cap [Kaki Magnetics]", skin = 5})
	Copy("symbolcap7", a, {name = "Cap [Brown OG]", skin = 6})
	Copy("symbolcap8", a, {name = "Cap [Blue Stank]", skin = 7})
	Copy("symbolcap9", a, {name = "Cap [Olive Knight]", skin = 8})
	Copy("symbolcap10", a, {name = "Cap [Dark Blue Monkey]", skin = 9})
	Copy("symbolcap11", a, {name = "Cap [Dark Green Football]", skin = 10})

	local a = New("symbolcap12", {name = "Cap [Orange LH]", price = 5000, mdl = "models/modified/hat08.mdl", slot = SH_SLOT_HEAD})
	Copy("symbolcap13", a, {name = "Cap [Censored]", skin = 1})
	Copy("symbolcap14", a, {name = "Cap [The Nut House]", skin = 2})
	Copy("symbolcap15", a, {name = "Cap [Rusty Browns]", skin = 3})
	Copy("symbolcap16", a, {name = "Cap [Bishop's]", skin = 4})
	Copy("symbolcap17", a, {name = "Cap [247]", skin = 5})
	Copy("symbolcap18", a, {name = "Cap [Fruit Basket]", skin = 6})
	Copy("symbolcap19", a, {name = "Cap [Ron]", skin = 7})
	Copy("symbolcap20", a, {name = "Cap [Meteorite]", skin = 8})
	Copy("symbolcap21", a, {name = "Cap [Dusche Gold]", skin = 9})
	Copy("symbolcap22", a, {name = "Cap [Vespucci Beach]", skin = 10})
	Copy("symbolcap23", a, {name = "Cap [Orang-O-Tang]", skin = 11})

	local a = New("beerhat1", {name = "Beer Hat [Pisswasser]", price = 7500, mdl = "models/sal/acc/fix/beerhat.mdl", slot = SH_SLOT_HEAD})
	Copy("beerhat2", a, {name = "Beer Hat [Supa Wet]", skin = 1})
	Copy("beerhat3", a, {name = "Beer Hat [Patriot]", skin = 2})
	Copy("beerhat4", a, {name = "Beer Hat [Benedict]", skin = 3})
	Copy("beerhat5", a, {name = "Beer Hat [Blarneys]", skin = 4})
	Copy("beerhat6", a, {name = "Beer Hat [J Lager]", skin = 5})

	local a = New("headphones1", {name = "Headphones [Red]", price = 2500, mdl = "models/modified/headphones.mdl", slot = SH_SLOT_HEAD})
	Copy("headphones2", a, {name = "Headphones [Pink]", skin = 1})
	Copy("headphones3", a, {name = "Headphones [Green]", skin = 2})
	Copy("headphones4", a, {name = "Headphones [Yellow]", skin = 3})

	New("chefhat", {name = "Chef's Hat", price = 2500, mdl = "models/sal/acc/fix/cheafhat.mdl", slot = SH_SLOT_HEAD})

	local a = New("fedora1", {name = "Fedora [Gray]", price = 2500, mdl = "models/modified/hat01_fix.mdl", slot = SH_SLOT_HEAD})
	Copy("fedora2", a, {name = "Fedora [Black]", skin = 1})
	Copy("fedora3", a, {name = "Fedora [White]", skin = 2})
	Copy("fedora4", a, {name = "Fedora [Yellow]", skin = 3})
	Copy("fedora5", a, {name = "Fedora [Red]", skin = 4})
	Copy("fedora6", a, {name = "Fedora [Black/Red]", skin = 5})
	Copy("fedora7", a, {name = "Fedora [Brown/White]", skin = 6})
	Copy("fedora8", a, {name = "Fedora [Blue/Black]", skin = 7})

	local a = New("beanie1", {name = "Beanie [Red Stripes]", price = 2500, mdl = "models/modified/hat03.mdl", slot = SH_SLOT_HEAD})
	Copy("beanie2", a, {name = "Beanie [Blue]", skin = 1})
	Copy("beanie3", a, {name = "Beanie [Red]", skin = 2})
	Copy("beanie4", a, {name = "Beanie [White]", skin = 3})
	Copy("beanie5", a, {name = "Beanie [Black Stripes]", skin = 4})

	local a = New("woolhat1", {name = "Wool Hat [Black]", price = 2500, mdl = "models/modified/hat04.mdl", slot = SH_SLOT_HEAD})
	Copy("woolhat2", a, {name = "Wool Hat [Gray]", skin = 1})
	Copy("woolhat3", a, {name = "Wool Hat [Gray Stripes]", skin = 2})
	Copy("woolhat4", a, {name = "Wool Hat [Jamaica]", skin = 3})
	Copy("woolhat5", a, {name = "Wool Hat [Dark Blue]", skin = 4})

	New("flatcap", {name = "Flat Cap", price = 2500, mdl = "models/modified/hat06.mdl", slot = SH_SLOT_HEAD})

	local a = New("glasses1", {name = "Glasses [Gray]", price = 1250, mdl = "models/modified/glasses01.mdl", slot = SH_SLOT_EYES})
	Copy("glasses2", a, {name = "Glasses [White]", skin = 1})
	Copy("glasses3", a, {name = "Glasses [Green]", skin = 2})
	Copy("glasses4", a, {name = "Glasses [Brown]", skin = 3})
	Copy("glasses5", a, {name = "Glasses [Orange]", skin = 4})
	Copy("glasses6", a, {name = "Glasses [Light Gray]", skin = 5})

	New("plaguedoctor", {name = "Plague Doctor Mask", price = 5000, slot = SH_SLOT_EYES, mdl = "models/sal/halloween/doctor.mdl"})

	local a = New("balletmask1", {name = "Ballet Mask [White]", price = 2500, slot = SH_SLOT_EYES, mdl = "models/sal/acc/fix/mask_1.mdl"})
	Copy("balletmask2", a, {name = "Ballet Mask [Blue]", skin = 1})
	Copy("balletmask3", a, {name = "Ballet Mask [Black]", skin = 2})
	Copy("balletmask4", a, {name = "Ballet Mask [Gray]", skin = 3})
	Copy("balletmask5", a, {name = "Ballet Mask [Yellow]", skin = 4})
	Copy("balletmask6", a, {name = "Ballet Mask [Black 2]", skin = 5})

	New("bandana", {name = "Black Bandana", price = 2500, slot = SH_SLOT_MOUTH, mdl = "models/modified/bandana.mdl"})

	local a = New("scarf1", {name = "Scarf [White]", price = 2500, mdl = "models/sal/acc/fix/scarf01.mdl", slot = SH_SLOT_NECK})
	Copy("scarf2", a, {name = "Scarf [Gray]", skin = 1})
	Copy("scarf3", a, {name = "Scarf [Black]", skin = 2})
	Copy("scarf4", a, {name = "Scarf [Dark Blue]", skin = 3})
	Copy("scarf5", a, {name = "Scarf [Red]", skin = 4})
	Copy("scarf6", a, {name = "Scarf [Green]", skin = 5})
	Copy("scarf7", a, {name = "Scarf [Pink]", skin = 6})

	New("catmask", {name = "Cat Mask", price = 10000, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/cat.mdl"})
	New("bearmask", {name = "Bear Mask", price = 10000, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/bear.mdl"})
	New("foxmask", {name = "Fox Mask", price = 10000, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/fox.mdl"})
	New("owlmask", {name = "Owl Mask", price = 10000, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/owl.mdl"})
	New("wolfmask", {name = "Wolf Mask", price = 10000, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/wolf.mdl"})

	local a = New("monkeymask1", {name = "Monkey Mask [Normal]", price = 10000, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/halloween/monkey.mdl"})
	Copy("monkeymask2", a, {name = "Monkey Mask [Gorilla]", skin = 1})
	Copy("monkeymask3", a, {name = "Monkey Mask [Zombie]", skin = 2})
	Copy("monkeymask4", a, {name = "Monkey Mask [Old]", skin = 3})

	local a = New("santapenguin", {name = "Santa Penguin", price = 5000, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/penguin.mdl"})
	a.canPurchase = function(ply)
		if (os.date("%m") == "12") then
			return true
		else
			return false, "You can only purchase this accessory in December!"
		end
	end

	local a = New("eaglemask1", {name = "Eagle Mask [White]", price = 10000, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/hawk_1.mdl"})
	Copy("eaglemask2", a, {name = "Eagle Mask [Brown]", mdl = "models/sal/hawk_2.mdl"})

	local a = New("paperbag1", {name = "Paper Bag", price = 750, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/halloween/bag.mdl"})
	Copy("paperbag2", a, {name = "Paper Bag [Grin]", skin = 1})
	Copy("paperbag3", a, {name = "Paper Bag [Crying]", skin = 2})
	Copy("paperbag4", a, {name = "Paper Bag [Smile]", skin = 3})
	Copy("paperbag5", a, {name = "Paper Bag [Boss]", skin = 4})
	Copy("paperbag6", a, {name = "Paper Bag [Teeth]", skin = 5})
	Copy("paperbag7", a, {name = "Paper Bag [Timid]", skin = 6})
	Copy("paperbag8", a, {name = "Paper Bag [Burger Shot]", skin = 7})
	Copy("paperbag9", a, {name = "Paper Bag [Please Kill Me]", skin = 8})
	Copy("paperbag10", a, {name = "Paper Bag [Satan]", skin = 9})
	Copy("paperbag11", a, {name = "Paper Bag [Pig]", skin = 10})
	Copy("paperbag12", a, {name = "Paper Bag [Tongue Out]", skin = 11})
	Copy("paperbag13", a, {name = "Paper Bag [Angry]", skin = 12})
	Copy("paperbag14", a, {name = "Paper Bag [Confused]", skin = 13})
	Copy("paperbag15", a, {name = "Paper Bag [Death]", skin = 14})
	Copy("paperbag16", a, {name = "Paper Bag [Dog]", skin = 15})
	Copy("paperbag17", a, {name = "Paper Bag [Ghos]", skin = 16})
	Copy("paperbag18", a, {name = "Paper Bag [Alien]", skin = 17})
	Copy("paperbag19", a, {name = "Paper Bag [Help Me]", skin = 18})
	Copy("paperbag20", a, {name = "Paper Bag [Rectangles]", skin = 19})
	Copy("paperbag21", a, {name = "Paper Bag [Middle Finger]", skin = 20})
	Copy("paperbag22", a, {name = "Paper Bag [Gentleman]", skin = 21})
	Copy("paperbag23", a, {name = "Paper Bag [Stickers]", skin = 22})
	Copy("paperbag24", a, {name = "Paper Bag [Picasso]", skin = 23})
	Copy("paperbag25", a, {name = "Paper Bag [Black Heart]", skin = 24})
	Copy("paperbag26", a, {name = "Paper Bag [Black]", skin = 25})

	New("gingerbread", {name = "Gingerbread Mask", price = 10000, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/gingerbread.mdl"})

	local a = New("headwrap1", {name = "Headwrap [Gray Bandages]", price = 2500, mdl = "models/sal/halloween/headwrap2.mdl", slot = SH_SLOT_EYES + SH_SLOT_MOUTH})
	a.scale = 0.9
	Copy("headwrap2", a, {name = "Headwrap [Black Bandages]", skin = 1})
	Copy("headwrap3", a, {name = "Headwrap [White Bandages]", skin = 2})
	Copy("headwrap4", a, {name = "Headwrap [Rainbow Bandages]", skin = 3})
	Copy("headwrap5", a, {name = "Headwrap [Do Not Cross]", mdl = "models/sal/halloween/headwrap1.mdl"})

	local a = New("hockeymask1", {name = "Hockey Mask [Please Stop Me]", price = 5000, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/modified/mask5.mdl"})
	a.scale = 0.9

	local a = New("hockeymask2", {name = "Hockey Mask [Bullet Holes]", price = 5000, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/acc/fix/mask_2.mdl"})
	a.scale = 0.9

	Copy("hockeymask3", a, {name = "Hockey Mask [Dog]", skin = 1})
	Copy("hockeymask4", a, {name = "Hockey Mask [Cat]", skin = 2})
	Copy("hockeymask5", a, {name = "Hockey Mask [Dog 2]", skin = 3})
	Copy("hockeymask6", a, {name = "Hockey Mask [Dog 3]", skin = 4})
	Copy("hockeymask7", a, {name = "Hockey Mask [Crown]", skin = 5})
	Copy("hockeymask8", a, {name = "Hockey Mask [Rotten Zombie]", skin = 6})
	Copy("hockeymask9", a, {name = "Hockey Mask [Vile Zombie]", skin = 7})
	Copy("hockeymask10", a, {name = "Hockey Mask [Flame Skull]", skin = 8})
	Copy("hockeymask11", a, {name = "Hockey Mask [Nightmare Skull]", skin = 9})
	Copy("hockeymask12", a, {name = "Hockey Mask [Electric Skull]", skin = 10})
	Copy("hockeymask13", a, {name = "Hockey Mask [Skull]", skin = 11})
	Copy("hockeymask14", a, {name = "Hockey Mask [Stitched]", skin = 12})
	Copy("hockeymask15", a, {name = "Hockey Mask [Pale Stitched]", skin = 13})
	Copy("hockeymask16", a, {name = "Hockey Mask [X]", skin = 14})

	local a = New("skullmask1", {name = "Skull Mask [Black]", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/modified/mask6.mdl"})
	a.scale = 0.9
	Copy("skullmask2", a, {name = "Skull Mask [Gray]", skin = 1})
	Copy("skullmask3", a, {name = "Skull Mask [White]", skin = 2})
	Copy("skullmask4", a, {name = "Skull Mask [Dark Green]", skin = 3})

	local a = New("pigmask1", {name = "Pig Mask [Normal]", price = 5000, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/pig.mdl"})
	Copy("pigmask2", a, {name = "Pig Mask [Bloody]", skin = 1})

	local a = New("warriormask1", {name = "Warrior Mask [Metal]", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/acc/fix/mask_4.mdl"})
	Copy("warriormask2", a, {name = "Warrior Mask [Circuit]", skin = 1})
	Copy("warriormask3", a, {name = "Warrior Mask [Molten]", skin = 2})
	Copy("warriormask4", a, {name = "Warrior Mask [Purple]", skin = 3})
	Copy("warriormask5", a, {name = "Warrior Mask [Carbon]", skin = 4})
	Copy("warriormask6", a, {name = "Warrior Mask [Target]", skin = 5})
	Copy("warriormask7", a, {name = "Warrior Mask [Concrete]", skin = 6})
	Copy("warriormask8", a, {name = "Warrior Mask [Thunder]", skin = 7})

	local a = New("ninja1", {name = "Ninja Mask [Black]", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/sal/halloween/ninja.mdl"})
	Copy("ninja2", a, {name = "Ninja Mask [White]", skin = 1})
	Copy("ninja3", a, {name = "Ninja Mask [Tan]", skin = 2})
	Copy("ninja4", a, {name = "Ninja Mask [L.S Benders]", skin = 3})
	Copy("ninja5", a, {name = "Ninja Mask [Justice]", skin = 4})
	Copy("ninja6", a, {name = "Ninja Mask [Woodland Camo]", skin = 5})
	Copy("ninja7", a, {name = "Ninja Mask [Red Stripes]", skin = 6})
	Copy("ninja8", a, {name = "Ninja Mask [Love Fist]", skin = 7})
	Copy("ninja9", a, {name = "Ninja Mask [T.P.I]", skin = 8})
	Copy("ninja10", a, {name = "Ninja Mask [Pink Camo]", skin = 9})
	Copy("ninja11", a, {name = "Ninja Mask [Police]", skin = 10})

	local a = New("backpack1", {name = "Backpack [Red]", price = 5000, mdl = "models/modified/backpack_1.mdl", slot = SH_SLOT_BACK})
	Copy("backpack2", a, {name = "Backpack [Black]", skin = 1})
	Copy("backpack3", a, {name = "Backpack [Orange]", skin = 2})

	local a = New("backpackcamp1", {name = "Camping Backpack [Blue]", price = 10000, mdl = "models/modified/backpack_2.mdl", slot = SH_SLOT_BACK})
	Copy("backpackcamp2", a, {name = "Camping Backpack [Green]", skin = 1})
	Copy("backpackcamp3", a, {name = "Camping Backpack [Red/White]", skin = 2})

	local a = New("backpackmil1", {name = "Military Backpack [Black]", price = 10000, mdl = "models/modified/backpack_3.mdl", slot = SH_SLOT_BACK})
	Copy("backpackmil2", a, {name = "Military Backpack [Gray]", skin = 1})

	local a = New("strawhat", {name = "Straw Hat", price = 2500, slot = SH_SLOT_HEAD, mdl = "models/captainbigbutt/skeyler/hats/strawhat.mdl"})
	a.scale = 0.9

	local a = New("sunhat", {name = "Sunshine Hat", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/captainbigbutt/skeyler/hats/sunhat.mdl"})
	a.scale = 0.9

	local a = New("cowboyhat", {name = "Cowboy Hat", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/captainbigbutt/skeyler/hats/cowboyhat.mdl"})
	a.scale = 0.8

	local a = New("catears", {name = "Cat Ears", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/captainbigbutt/skeyler/hats/cat_ears.mdl"})
	a.scale = 0.5

	New("bunnyears", {name = "Bunny Ears", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/captainbigbutt/skeyler/hats/bunny_ears.mdl"})

	local a = New("afro", {name = "Afro", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/captainbigbutt/skeyler/hats/afro.mdl"})
	a.scale = 0.8

	local a = New("cathat1", {name = "Cat Hat [Black]", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/captainbigbutt/skeyler/hats/cat_hat.mdl"})
	a.scale = 0.7
	Copy("cathat2", a, {name = "Cat Hat [White]", skin = 1})

	local a = New("bearhat", {name = "Bear Hat", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/captainbigbutt/skeyler/hats/bear_hat.mdl"})
	a.scale = 0.75
	Copy("froghat", a, {name = "Frog Hat", mdl = "models/captainbigbutt/skeyler/hats/frog_hat.mdl", scale = 0.59})

	local a = New("maidheadband", {name = "Maid's Headband", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/captainbigbutt/skeyler/hats/maid_headband.mdl"})
	a.scale = 0.75
	Copy("heartband", a, {name = "Heartband", mdl = "models/captainbigbutt/skeyler/hats/heartband.mdl"})
	Copy("starband", a, {name = "Starband", mdl = "models/captainbigbutt/skeyler/hats/starband.mdl"})

	local a = New("zcap", {name = "Cap [Z]", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/captainbigbutt/skeyler/hats/zhat.mdl"})
	a.scale = 0.8

	New("partyhat", {name = "Party Hat", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/gmod_tower/partyhat.mdl"})

	local a = New("sunglasses", {name = "Sunglasses", price = 5000, slot = SH_SLOT_EYES, mdl = "models/captainbigbutt/skeyler/accessories/glasses04.mdl"})
	a.scale = 0.8

	New("aviators", {name = "Aviators", price = 5000, slot = SH_SLOT_EYES, mdl = "models/gmod_tower/aviators.mdl"})
	New("shuttershades", {name = "Shutter Shades", price = 2500, slot = SH_SLOT_EYES, mdl = "models/captainbigbutt/skeyler/accessories/glasses03.mdl"})
	New("starglasses", {name = "Star Glasses", price = 5000, slot = SH_SLOT_EYES, mdl = "models/gmod_tower/starglasses.mdl"})

	local a = New("3dglasses", {name = "3D Glasses", price = 5000, slot = SH_SLOT_EYES, mdl = "models/gmod_tower/3dglasses.mdl"})
	a.scale = 1.1

	local a = New("deadmaus", {name = "Deadmau5 Hat", price = 10000, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/captainbigbutt/skeyler/hats/deadmau5.mdl"})
	a.scale = 0.9

	New("fairywings", {name = "Fairy Wings", price = 10000, slot = SH_SLOT_BACK, mdl = "models/gmod_tower/fairywings.mdl"})

	local a = New("horsemask1", {name = "Horse Mask [Brown]", price = 7500, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/horsie/horsiemask.mdl"})
	Copy("horsemask2", a, {name = "Horse Mask [Black]", skin = 1})

	New("alienwaremask", {name = "Alienware Mask", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/snowzgmod/payday2/masks/maskalienware.mdl"})

	local a = New("freddymask", {name = "Freddy Mask", price = 10000, slot = SH_SLOT_HEAD + SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/errolliamp/five_nights_at_freddys/freddy_mask.mdl"})
	a.scale = 1.1

	New("piratehat", {name = "Pirate Hat", price = 2500, slot = SH_SLOT_HEAD, mdl = "models/piratehat/piratehat.mdl"})

	local a = New("detectivehat", {name = "Detective Hat", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/ttt/deerstalker.mdl"})
	a.scale = 0.97

	New("chickenhat", {name = "Chicken Hat", price = 7500, slot = SH_SLOT_HEAD, mdl = "models/chicken_hat/chicken_hat.mdl"})

	local a = New("beret1", {name = "Beret [Red]", price = 7500, slot = SH_SLOT_HEAD, mdl = "models/fallout 3/polish_beret.mdl"})
	Copy("beret2", a, {name = "Beret [Black]", skin = 1})
	Copy("beret3", a, {name = "Beret [Green]", skin = 2})

	local a = New("pd2mask_arnold", {name = "Arnold Mask", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/snowzgmod/payday2/masks/maskarnold.mdl"})
	a.scale = 0.95
	local a = New("pd2mask_babyrhino", {name = "Baby Rhino Mask", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/snowzgmod/payday2/masks/maskbabyrhino.mdl"})
	a.scale = 0.95
	local a = New("pd2mask_chuck", {name = "Chuck Mask", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/snowzgmod/payday2/masks/maskchuck.mdl"})
	a.scale = 0.95
	local a = New("pd2mask_dolph", {name = "Dolph Mask", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/snowzgmod/payday2/masks/maskdolph.mdl"})
	a.scale = 0.95
	local a = New("pd2mask_jeanclaude", {name = "Jean-Claude Mask", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/snowzgmod/payday2/masks/maskjeanclaude.mdl"})
	a.scale = 0.95
	local a = New("pd2mask_mark", {name = "Mark Mask", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/snowzgmod/payday2/masks/maskmark.mdl"})
	a.scale = 0.95
	local a = New("pd2mask_monkeybusiness", {name = "Monkey Business Mask", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/snowzgmod/payday2/masks/maskmonkeybusiness.mdl"})
	a.scale = 0.95
	local a = New("pd2mask_thehog", {name = "The Hog Mask", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/snowzgmod/payday2/masks/maskthehog.mdl"})
	a.scale = 0.95

	local a = New("wrenchmask", {name = "Wrench Mask", price = 7500, slot = SH_SLOT_EYES + SH_SLOT_MOUTH, mdl = "models/models/wrenchmask.mdl"})
	a.scale = 0.47

	New("ushanka", {name = "Ushanka", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/russianhat1.mdl"})

	local a = New("bikehelmet1", {name = "Bike Helmet [Black]", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/dean/gtaiv/helmet.mdl"})
	Copy("bikehelmet2", a, {name = "Bike Helmet [Gray]", skin = 1})
	Copy("bikehelmet3", a, {name = "Bike Helmet [White]", skin = 2})
	Copy("bikehelmet4", a, {name = "Bike Helmet [Red]", skin = 3})
	Copy("bikehelmet5", a, {name = "Bike Helmet [Orange]", skin = 4})
	Copy("bikehelmet6", a, {name = "Bike Helmet [Yellow]", skin = 5})
	Copy("bikehelmet7", a, {name = "Bike Helmet [Green]", skin = 6})
	Copy("bikehelmet8", a, {name = "Bike Helmet [Blue]", skin = 7})
	Copy("bikehelmet9", a, {name = "Bike Helmet [Pink]", skin = 8})
	Copy("bikehelmet10", a, {name = "Bike Helmet [Rainbow]", skin = 9, price = 10000})
	Copy("bikehelmet11", a, {name = "Bike Helmet [Stars]", skin = 10, price = 10000})
	Copy("bikehelmet12", a, {name = "Bike Helmet [Gradient]", skin = 11, price = 10000})
	Copy("bikehelmet13", a, {name = "Bike Helmet [America]", skin = 12, price = 10000})
	Copy("bikehelmet14", a, {name = "Bike Helmet [Black Stripe]", skin = 13, price = 10000})
	Copy("bikehelmet15", a, {name = "Bike Helmet [White Stripe]", skin = 14, price = 10000})

	local a = New("pumpkinhat", {name = "Pumpkin Hat", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/props/pumpkin_z.mdl"})
	a.scale = 0.5

local a = New("tophat", {name = "Top Hat", price = 5000, slot = SH_SLOT_HEAD, mdl = "models/player/items/humans/top_hat.mdl"})
a.jobs = {
	["Admin On Duty"] = true,
}
a.usergroups = {
	["admin"] = true,
	["superadmin"] = true,
}
