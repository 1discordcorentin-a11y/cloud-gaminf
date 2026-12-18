-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/sh_christmas_accessories.lua
local R = MutinySeasonal

MUTINY_CHRISTMAS_ACCESSORIES = MUTINY_CHRISTMAS_ACCESSORIES or {}
local C = MUTINY_CHRISTMAS_ACCESSORIES
C.ReleaseID = "christmas_accessories_2026"
C.CaseID = 805000
C.CaseSlot = 13
C.CaseName = "Christmas Accessory Bag"
C.WorkshopID = "3519876518"
C.ModelBase = "models/mutiny/christmas_accessories/"
C.MaterialBase = "materials/models/mutiny/christmas_accessories/"
C.IconBase = "materials/mutiny/christmas_accessories/"
local originalBag = C.ModelBase .. "christmas_bag.mdl"
C.BagModel = "models/mutiny/christmas/trader/outfitter_bag.mdl"
C.Fallback = "models/props_junk/cardboard_box004a.mdl"
C.GateKey = "MutinyXmas.AccessoryGate"
C.CaseColor = {r = 62, g = 158, b = 106, a = 255}

C.Accessories = {
    {slug = "star_topper_halo", id = "xmas_star_topper_halo", item = 805001, name = "Star Topper Halo", model = "models/mutiny/christmas_accessories/star_topper_halo.mdl", rarity = "Festive", weight = 400, slots = 1, bone = "ValveBiped.Bip01_Head1", pos = {6, 0, 0}, ang = {0, -80.1, -90}, scale = 1},
    {slug = "snow_globe_pack", id = "xmas_snow_globe_pack", item = 805002, name = "Snow Globe Pack", model = "models/mutiny/christmas_accessories/snow_globe_pack.mdl", rarity = "Festive", weight = 400, slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = {0.17, 5.3, 0}, ang = {0, -89.13, -90}, scale = 1},
    {slug = "string_lights_scarf", id = "xmas_string_lights_scarf", item = 805003, name = "Twinkle Lights Scarf", model = "models/mutiny/christmas_accessories/string_lights_scarf.mdl", rarity = "Mythical", weight = 800, slots = 16, bone = "ValveBiped.Bip01_Neck1", pos = {-0.506, 3.256, 0}, ang = {0, -56.8, -90}, scale = 1},
    {slug = "icicle_wings", id = "xmas_icicle_wings", item = 805004, name = "Icicle Wings", model = "models/mutiny/christmas_accessories/icicle_wings.mdl", rarity = "Legendary", weight = 1600, slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = {0.16, 4.4, 0}, ang = {0, -89.13, -90}, scale = 1},
    {slug = "reindeer_antlers", id = "xmas_reindeer_antlers", item = 805005, name = "Reindeer Antlers", model = "models/mutiny/christmas_accessories/reindeer_antlers.mdl", rarity = "Epic", weight = 4500, slots = 1, bone = "ValveBiped.Bip01_Head1", pos = {6, 0, 0}, ang = {0, -80.1, -90}, scale = 1},
    {slug = "snowflake_earmuffs", id = "xmas_snowflake_earmuffs", item = 805006, name = "Snowflake Earmuffs", model = "models/mutiny/christmas_accessories/snowflake_earmuffs.mdl", rarity = "Epic", weight = 4500, slots = 1, bone = "ValveBiped.Bip01_Head1", pos = {6, 0, 0}, ang = {0, -80.1, -90}, scale = 1},
    {slug = "holly_crown", id = "xmas_holly_crown", item = 805007, name = "Holly Crown", model = "models/mutiny/christmas_accessories/holly_crown.mdl", rarity = "Rare", weight = 16000, slots = 1, bone = "ValveBiped.Bip01_Head1", pos = {6, 0, 0}, ang = {0, -80.1, -90}, scale = 1},
    {slug = "candy_cane_cross", id = "xmas_candy_cane_cross", item = 805008, name = "Candy Cane Cross", model = "models/mutiny/christmas_accessories/candy_cane_cross.mdl", rarity = "Rare", weight = 16000, slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = {0.17, 5.3, 0}, ang = {0, -89.13, -90}, scale = 1},
    {slug = "frost_specs", id = "xmas_frost_specs", item = 805009, name = "Frost Specs", model = "models/mutiny/christmas_accessories/frost_specs.mdl", rarity = "Rare", weight = 16000, slots = 2, bone = "ValveBiped.Bip01_Head1", pos = {3.43, 4.81, 0}, ang = {0, -80.1, -90}, scale = 1},
    {slug = "elf_hat", id = "xmas_elf_hat", item = 805010, name = "Elf Hat", model = "models/mutiny/christmas_accessories/elf_hat.mdl", rarity = "Uncommon", weight = 66667, slots = 1, bone = "ValveBiped.Bip01_Head1", pos = {6, 0, 0}, ang = {0, -80.1, -90}, scale = 1},
    {slug = "wreath_necklace", id = "xmas_wreath_necklace", item = 805011, name = "Wreath Necklace", model = "models/mutiny/christmas_accessories/wreath_necklace.mdl", rarity = "Uncommon", weight = 66667, slots = 16, bone = "ValveBiped.Bip01_Neck1", pos = {-0.506, 3.256, 0}, ang = {0, -56.8, -90}, scale = 1},
    {slug = "fn_tacticalsanta", id = "xmas_fn_tacticalsanta", item = 805012, name = "Santa's Satchel", model = "models/konnie/asapgaming/fortnite/backpacks/tacticalsanta.mdl", rarity = "Legendary", weight = 1600, slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = {-13.164, 4.207, -0.349}, ang = {0.0002, 90.8709, 90}, scale = 0.95, pose = true},
    {slug = "fn_winterholiday", id = "xmas_fn_winterholiday", item = 805013, name = "Tactical Wreath", model = "models/konnie/asapgaming/fortnite/backpacks/winterholiday.mdl", rarity = "Epic", weight = 4500, slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = {-7.734, 3.288, -0.371}, ang = {0.0002, 90.8709, 90}, scale = 0.9, pose = true},
    {slug = "fn_snowman", id = "xmas_fn_snowman", item = 805014, name = "Snowman Buddy", model = "models/konnie/asapgaming/fortnite/backpacks/snowman.mdl", rarity = "Epic", weight = 4500, slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = {-6.132, 4.172, 0.542}, ang = {0.0002, 90.8709, 90}, scale = 0.9, pose = true},
    {slug = "fn_penguin", id = "xmas_fn_penguin", item = 805015, name = "Penguin Pal", model = "models/konnie/asapgaming/fortnite/backpacks/penguin.mdl", rarity = "Rare", weight = 16000, slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = {-1.188, 3.664, -0.025}, ang = {0.0002, 90.8709, 90}, scale = 0.9, pose = true},
    {slug = "santa_hat", id = "xmas_santa_hat", item = 805016, name = "Santa Hat", model = "models/captainbigbutt/skeyler/hats/santa.mdl", rarity = "Uncommon", weight = 66667, slots = 1, bone = "ValveBiped.Bip01_Head1", pos = {6.042, -0.458, 0.101}, ang = {0, -80.1016, -90}, scale = 0.9},
    {slug = "snowboard_goggles", id = "xmas_snowboard_goggles", item = 805017, name = "Snowboard Goggles", model = "models/gmod_tower/snowboardgoggles.mdl", rarity = "Uncommon", weight = 66667, slots = 2, bone = "ValveBiped.Bip01_Head1", pos = {2.323, -1.821, 0.062}, ang = {0, -80.1016, -90}, scale = 1.253},
}

local alpineNames = {
    star_topper_halo = "Solstice Conductor Cap",
    snow_globe_pack = "Snow Globe Rucksack",
    string_lights_scarf = "Rinkside Scarf",
    icicle_wings = "North Slope Skis",
    reindeer_antlers = "Reindeer Field Cap",
    snowflake_earmuffs = "Snowline Earmuffs",
    holly_crown = "Holly Flat Cap",
    candy_cane_cross = "Candy Stripe Poles",
    frost_specs = "Glacier Glasses",
    elf_hat = "Workshop Watch Cap",
    wreath_necklace = "Pine Needle Kerchief",
    fn_tacticalsanta = "Father Christmas's Satchel",
    fn_winterholiday = "Trail Wreath Pack",
    fn_snowman = "Snowman Daypack",
    fn_penguin = "Penguin Daypack",
    santa_hat = "Father Christmas Hat",
    snowboard_goggles = "Summit Goggles",
}
local originals = C.Accessories
local additions = {
    {slug = "snow_patrol_trapper", item = 805018, name = "Snow Patrol Trapper", slots = 1, donor = 805005},
    {slug = "winter_field_camera", item = 805019, name = "Winter Field Camera", slots = 16, donor = 805009},
    {slug = "lamplighter_pack", item = 805020, name = "Lamplighter Pack", slots = 8, donor = 805012},
    {slug = "birch_snowshoes", item = 805021, name = "Birch Snowshoes", slots = 8, donor = 805008},
}
local anchors = {[1] = C.Accessories[1], [2] = C.Accessories[9], [8] = C.Accessories[2], [16] = C.Accessories[3]}
C.ByID, C.ByModel, C.ByItem, C.ByKey = {}, {}, {}, {}
for _, item in ipairs(C.Accessories) do
    item.fullWeight = item.weight
    item.key = "ITEM_" .. item.item
    item.alpineModel = C.ModelBase .. "alpine/" .. item.slug .. ".mdl"
    item.legacyModel, item.legacyName = item.model, item.name
    item.legacyFit = {bone = item.bone, pos = item.pos, ang = item.ang, scale = item.scale, pose = item.pose}
    C.ByID[item.id], C.ByItem[item.item], C.ByKey[item.key] = item, item, item
end

for _, item in ipairs(additions) do
    item.id = "xmas_" .. item.slug
    item.model = C.ModelBase .. "alpine/" .. item.slug .. ".mdl"
    item.alpineModel, item.key = item.model, "ITEM_" .. item.item
    local donor, fit = C.ByItem[item.donor], anchors[item.slots].legacyFit
    item.rarity, item.weight = donor.rarity, math.floor(donor.fullWeight / 2)
    item.bone, item.pos, item.ang, item.scale = fit.bone, fit.pos, fit.ang, 1
    C.ByID[item.id], C.ByItem[item.item], C.ByKey[item.key], C.ByModel[item.model] = item, item, item, item
end

local function RefreshRoster()
    local mounted = true
    C.Accessories = {}
    for _, item in ipairs(originals) do
        if not file.Exists(item.alpineModel, "WORKSHOP") then mounted = false break end
    end
    for _, item in ipairs(originals) do
        local fit = mounted and anchors[item.slots].legacyFit or item.legacyFit
        item.bone, item.pos, item.ang = fit.bone, fit.pos, fit.ang
        item.scale, item.pose = mounted and 1 or fit.scale, not mounted and fit.pose or false
        item.name = mounted and alpineNames[item.slug] or item.legacyName
        item.model = mounted and item.alpineModel or item.legacyModel
        item.weight = item.fullWeight
        C.Accessories[#C.Accessories + 1] = item
        C.ByModel[item.legacyModel], C.ByModel[item.alpineModel] = item, item
    end
    for _, item in ipairs(additions) do
        item.mounted = file.Exists(item.model, "WORKSHOP")
        if item.mounted then
            local donor = C.ByItem[item.donor]
            donor.weight = donor.fullWeight - item.weight
            C.Accessories[#C.Accessories + 1] = item
        end
    end
    C.AlpineMounted = mounted
end
RefreshRoster()

local HasModel = R.HasModel

local function BuildDefinitions()
    local items, loot = {}, {}
    for _, item in ipairs(C.Accessories) do
        items[tostring(item.item)] = {Type = "Accessory", ReqInfo = {item.id}, Name = item.name, Rarity = item.rarity, Model = HasModel(item.model) and item.model or C.Fallback, MutinyRelease = C.ReleaseID}
        loot[item.key] = {item.weight, false}
    end
    local case = {Keys = {}, Rarity = "Festive", Color = C.CaseColor, Items = loot, Model = C.CaseSlot, Name = C.CaseName, Visible = true, MutinyRelease = C.ReleaseID}
    return {Items = items, Cases = {[tostring(C.CaseID)] = case}}
end
C.Definitions = BuildDefinitions()

local ReadID, Key = R.ReadID, R.Key
local Fail = R.Failer(C, "Christmas accessories")
local Matches = R.Matcher({Visible = true, Model = true, Color = true, Items = true})

local function Unbox()
    local cfg = BRICKS_SERVER and BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING
    local dev = BRICKS_SERVER and BRICKS_SERVER.DEVCONFIG
    if not cfg or not cfg.Items or not cfg.Cases or not dev or not dev.UnboxingCaseModels then return end
    return cfg, dev
end

local rigFits = {
    ["models/player/group01/female_02.mdl"] = {[1] = Vector(.24, .46, 0), [8] = Vector(0, -.46, 0), winter_field_camera = Vector(-1.54, -2.35, 0), sling = 1},
    ["models/player/group01/female_04.mdl"] = {[1] = Vector(.16, .23, 0), [8] = Vector(0, -.47, 0), winter_field_camera = Vector(-1.54, -2.35, 0), sling = 1},
    ["models/player/group03/female_02.mdl"] = {[8] = Vector(.06, 3.71, 0), winter_field_camera = Vector(-1.20, -1.84, 0), sling = 2},
    ["models/player/police.mdl"] = {[1] = Vector(.90, .41, 0), [2] = Vector(.44, 2.52, 0), [16] = Vector(.17, 2.28, 0), hatScale = 1.07, scarfScale = 1.21, winter_field_camera = Vector(.47, .71, 0), sling = 3},
    ["models/player/combine_soldier.mdl"] = {[1] = Vector(1.35, -1.45, 0), [2] = Vector(.18, 1.01, 0), [8] = Vector(.05, 3.14, 0), [16] = Vector(.66, 3.57, 0), hatScale = 1.18, scarfScale = 1.34, winter_field_camera = Vector(1.78, 2.71, 0), sling = 4},
}

local function FitAccessory(item)
    local pos = Vector(unpack(item.pos))
    local ang = Angle(unpack(item.ang))
    SH_ACC:DefineOffsetEasy(item.model, item.bone, pos, ang)
    if item.model ~= item.alpineModel then return end
    local offsets = SH_ACC.Offsets[item.model]
    offsets.default.scale = item.scale
    local camera = item.slug == "winter_field_camera"
    if camera then offsets.default.sling = 0 end
    for model, adjustments in pairs(rigFits) do
        local delta = adjustments[item.slug] or adjustments[item.slots]
        if delta then
            local scale = item.slots == 1 and adjustments.hatScale or item.slots == 16 and item.slug ~= "winter_field_camera" and adjustments.scarfScale
            offsets[model] = {bone = item.bone, pos = pos + delta, ang = ang, scale = scale or item.scale, sling = camera and adjustments.sling or nil}
        end
    end
end

local function InstallAccessories()
    for _, item in ipairs(C.Accessories) do
        local acc = SH_ACC.List[item.id] or SH_ACC:AddAccessory(item.id, {name = item.name, mdl = item.model, slots = item.slots, price = 0, skin = 0, bodygroups = {}, scale = item.scale})
        acc.canPurchase, acc.canSell = false, false
        acc.mdl, acc.name, acc.scale = item.model, item.name, item.scale
        if CLIENT then FitAccessory(item) end
    end
    if not CLIENT then return end
    for _, ply in ipairs(player.GetAll()) do
        for id, cs in pairs(ply.SH_Accessories or {}) do
            local item = C.ByID[id]
            if item and IsValid(cs) then
                if cs.m_sModel ~= item.model then
                    cs:SetModel(item.model)
                    cs.m_LastFitScale, cs.m_LastSling = nil, nil
                    cs:SetModelScale(item.scale, 0)
                    cs.m_sModel = item.model
                    cs.m_bAwaitingContent = not HasModel(item.model)
                end
                cs.m_Offset = SH_ACC:GetOffset(item.model, ply)
            end
        end
    end
end

function C.RefreshModels()
    local cfg, dev = Unbox()
    if not cfg then return false end
    local complete = true
    for _, item in ipairs(C.Accessories) do
        local entry = cfg.Items[Key(cfg.Items, item.item)]
        if entry and entry.MutinyRelease == C.ReleaseID then
            local found = HasModel(item.model)
            entry.Model = found and item.model or C.Fallback
            entry.Name = item.name
            complete = complete and found
        end
    end
    local slot = dev.UnboxingCaseModels[C.CaseSlot]
    if slot and (slot.Model == C.BagModel or slot.Model == originalBag or slot.Model == C.Fallback) then
        local found = file.Exists(C.BagModel, "WORKSHOP")
        slot.Model = found and C.BagModel or HasModel(originalBag) and originalBag or C.Fallback
        complete = complete and slot.Model ~= C.Fallback
    end
    return complete
end

function C.Available()
    if SERVER then
        local kept = {}
        for _, item in ipairs(C.Accessories) do
            if HasModel(item.model) then kept[#kept + 1] = item.item end
        end
        return kept
    end
    local gate = GetGlobalString(C.GateKey, "")
    if string.sub(gate, 1, 3) ~= "ok:" then return end
    local kept = {}
    for id in string.gmatch(string.sub(gate, 4), "%d+") do
        local item = C.ByItem[tonumber(id)]
        if item and (not item.donor or item.mounted) then kept[#kept + 1] = item.item end
    end
    return kept
end

function C.ApplyGate()
    local cfg = Unbox()
    if not cfg then return false end
    local case = cfg.Cases[Key(cfg.Cases, C.CaseID)]
    if not case or case.MutinyRelease ~= C.ReleaseID then return false end
    local kept = C.Available()
    if not kept then return false end
    if SERVER then SetGlobalString(C.GateKey, "ok:" .. table.concat(kept, ",")) end
    if #kept == 0 then
        case.Visible = false
        C.Gated = true
        return true
    end
    local loot = {}
    for _, id in ipairs(kept) do
        local item = C.ByItem[id]
        loot[item.key] = {item.weight, false}
    end
    case.Items = loot
    case.Visible = true
    C.Gated = true
    return true
end

function C.Install()
    C.Installed = false
    local cfg, dev = Unbox()
    if not cfg then return false end
    if not SH_ACC or not SH_ACC.List or not SH_ACC.AddAccessory then return false end
    if CLIENT and (not SH_ACC.Offsets or not SH_ACC.DefineOffsetEasy or not SH_ACC.GetOffset) then return false end
    RefreshRoster()
    C.Definitions = BuildDefinitions()
    for _, item in ipairs(C.Accessories) do
        local old = SH_ACC.List[item.id]
        if old and old.mdl ~= item.alpineModel and old.mdl ~= item.legacyModel then
            return Fail("occupied accessory ID " .. item.id)
        end
    end
    for section, definitions in pairs(C.Definitions) do
        for id, definition in pairs(definitions) do
            local old, valid = ReadID(cfg[section], tonumber(id))
            if not valid then return Fail("duplicate numeric/string " .. section .. " ID " .. id) end
            if old and old.MutinyRelease ~= C.ReleaseID then return Fail("occupied " .. section .. " ID " .. id) end
            if old and not Matches(old, definition, true, true) then
                local item = section == "Items" and C.ByItem[tonumber(id)]
                if not item or (old.Name ~= item.legacyName and old.Name ~= alpineNames[item.slug]) then return Fail("release roster mismatch " .. id) end
                local legacy = table.Copy(definition)
                legacy.Name = old.Name
                if not Matches(old, legacy, true, true) then return Fail("legacy accessory mismatch " .. id) end
            end
        end
    end
    local oldSlot, validSlot = ReadID(dev.UnboxingCaseModels, C.CaseSlot)
    if not validSlot or dev.UnboxingCaseModels[tostring(C.CaseSlot)] ~= nil then return Fail("invalid case model slot " .. C.CaseSlot) end
    if oldSlot and oldSlot.Model ~= C.BagModel and oldSlot.Model ~= originalBag and oldSlot.Model ~= C.Fallback then return Fail("occupied case model slot " .. C.CaseSlot) end
    for section, definitions in pairs(C.Definitions) do
        for id, definition in pairs(definitions) do
            local key = Key(cfg[section], tonumber(id))
            if not cfg[section][key] then
                local copy = table.Copy(definition)
                if copy.Color then copy.Color = Color(copy.Color.r, copy.Color.g, copy.Color.b, copy.Color.a) end
                cfg[section][key] = copy
            end
        end
    end
    dev.UnboxingCaseModels[C.CaseSlot] = dev.UnboxingCaseModels[C.CaseSlot] or {Name = C.CaseName, Model = C.Fallback, FOV = 60}
    InstallAccessories()
    BRS_UNBOXING_HIDDEN_CASES = BRS_UNBOXING_HIDDEN_CASES or {}
    BRS_UNBOXING_HIDDEN_CASES[C.CaseID], BRS_UNBOXING_HIDDEN_CASES[tostring(C.CaseID)] = nil, nil
    cfg.Cases[Key(cfg.Cases, C.CaseID)].Visible = true
    local complete = C.RefreshModels()
    local gated = C.ApplyGate()
    if CLIENT and not (complete and gated) then C.WatchContent() end
    C.Installed = true
    return true
end

function C.WatchContent()
    timer.Create("MutinyChristmasAccessories.Content", 5, 360, function()
        if not C.Installed then return end
        local complete = C.RefreshModels()
        if C.ApplyGate() and complete then timer.Remove("MutinyChristmasAccessories.Content") end
    end)
end

R.Arm(C, "MutinyChristmasAccessories.Install", {"GameContentChanged", "InitPostEntity", "OnReloaded", "BRS.Hooks.ConfigLoad", "BRS.Hooks.DevConfigLoad", "BRS.Hooks.ConfigReceived"})
if CLIENT then
    timer.Create("MutinyChristmasAccessories.Workshop", 5, 120, function()
        local pending = not C.AlpineMounted
        if pending and file.Exists(originals[1].alpineModel, "WORKSHOP") then C.Install() end
        for _, item in ipairs(additions) do
            if item.mounted ~= file.Exists(item.model, "WORKSHOP") then C.Install() return end
            pending = pending or not item.mounted
        end
        if not pending then timer.Remove("MutinyChristmasAccessories.Workshop") end
    end)
end

