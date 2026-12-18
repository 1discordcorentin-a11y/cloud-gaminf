-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_seize/shared.lua
SWEP.PrintName = "Seizure Tool"
SWEP.Author = "MUTINY"
SWEP.Category = "MUTINY PD"
SWEP.Spawnable = true
SWEP.AdminOnly = true

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.Weight = 5
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.Slot = 1
SWEP.SlotPos = 5
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

SWEP.ViewModel = ""
SWEP.WorldModel = ""
SWEP.UseHands = true
SWEP.HoldType = "normal"

function SWEP:Initialize()
    self:SetHoldType("normal")
end

SEIZE_REGISTRY = SEIZE_REGISTRY or {}

local function Static(val)
    return function() return val end
end

local function WeedValue(weedID, amount)
    if not (zgo2 and zgo2.Plant and zgo2.Plant.GetSellValue) then return nil end
    local sellVal = zgo2.Plant.GetSellValue(weedID)
    if not sellVal or sellVal <= 0 or not amount or amount <= 0 then return nil end
    local rate = 100
    if zgo2.config and zgo2.config.NPC and zgo2.config.NPC.QuickSell then
        rate = zgo2.config.NPC.QuickSell.Rate or 100
    end
    return math.floor(sellVal * amount / 100 * rate)
end

SEIZE_REGISTRY["zbf_controller"] = {value = Static(1000), owner = "zclib", name = "Bot Controller"}
SEIZE_REGISTRY["zbf_rack"] = {value = Static(1000), owner = "zclib", name = "Bot Rack"}

SEIZE_REGISTRY["lean_barrel"] = {value = Static(5000), owner = "darkrp", name = "Lean Barrel"}
SEIZE_REGISTRY["lean_crate"] = {value = Static(7500), owner = "darkrp", name = "Lean Crate"}
SEIZE_REGISTRY["lean_smallcrate"] = {value = Static(2500), owner = "darkrp", name = "Lean Small Crate"}

SEIZE_REGISTRY["zmlab2_machine_filler"] = {value = Static(1000), owner = "zclib", name = "Meth Filler"}
SEIZE_REGISTRY["zmlab2_machine_filter"] = {value = Static(1000), owner = "zclib", name = "Meth Filter"}
SEIZE_REGISTRY["zmlab2_machine_frezzer"] = {value = Static(1000), owner = "zclib", name = "Meth Freezer"}
SEIZE_REGISTRY["zmlab2_machine_furnace"] = {value = Static(1000), owner = "zclib", name = "Meth Furnace"}
SEIZE_REGISTRY["zmlab2_machine_mixer"] = {value = Static(1000), owner = "zclib", name = "Meth Mixer"}
SEIZE_REGISTRY["zmlab2_machine_ventilation"] = {value = Static(1000), owner = "zclib", name = "Meth Ventilation"}
SEIZE_REGISTRY["zmlab2_storage"] = {value = Static(1000), owner = "zclib", name = "Meth Storage"}
SEIZE_REGISTRY["zmlab2_table"] = {value = Static(1000), owner = "zclib", name = "Meth Table"}
SEIZE_REGISTRY["zmlab2_tent"] = {value = Static(3000), owner = "zclib", name = "Meth Tent"}

SEIZE_REGISTRY["zgo2_pot"] = {value = Static(1000), owner = "zclib", name = "Weed Pot"}
SEIZE_REGISTRY["zgo2_seedlibary"] = {value = Static(1000), owner = "zclib", name = "Seed Library"}
SEIZE_REGISTRY["zgo2_generator"] = {value = Static(2000), owner = "zclib", name = "Weed Generator"}
SEIZE_REGISTRY["zgo2_watertank"] = {value = Static(1500), owner = "zclib", name = "Water Tank"}
SEIZE_REGISTRY["zgo2_pump"] = {value = Static(3000), owner = "zclib", name = "Water Pump"}
SEIZE_REGISTRY["zgo2_dryline"] = {value = Static(1000), owner = "zclib", name = "Dry Line"}
SEIZE_REGISTRY["zgo2_clipper"] = {value = Static(5000), owner = "zclib", name = "Weed Clipper"}
SEIZE_REGISTRY["zgo2_packer"] = {value = Static(5000), owner = "zclib", name = "Weed Packer"}
SEIZE_REGISTRY["zgo2_tent"] = {value = Static(2000), owner = "zclib", name = "Weed Tent"}
SEIZE_REGISTRY["zgo2_lamp"] = {value = Static(1000), owner = "zclib", name = "Grow Lamp"}
SEIZE_REGISTRY["zgo2_rack"] = {value = Static(1000), owner = "zclib", name = "Weed Rack"}
SEIZE_REGISTRY["zgo2_motor"] = {value = Static(1000), owner = "zclib", name = "Weed Motor"}

SEIZE_REGISTRY["zcm_crackermachine"] = {value = Static(5000), owner = "zcm", name = "Firework Machine"}

SEIZE_REGISTRY["zyb_distillery"] = {value = Static(5000), owner = "zyb", name = "Distillery"}
SEIZE_REGISTRY["zyb_fermbarrel"] = {value = Static(3000), owner = "zyb", name = "Fermentation Barrel"}
SEIZE_REGISTRY["zyb_yeastgrinder"] = {value = Static(2000), owner = "zyb", name = "Yeast Grinder"}
SEIZE_REGISTRY["zyb_distillery_cooler"] = {value = Static(3000), owner = "zyb", name = "Distillery Cooler"}
SEIZE_REGISTRY["zyb_distillery_condenser"] = {value = Static(3000), owner = "zyb", name = "Distillery Condenser"}

SEIZE_REGISTRY["bp_pill_press"] = {value = Static(8000), owner = "darkrp", name = "Pill Press"}
SEIZE_REGISTRY["bp_freezer"] = {value = Static(20000), owner = "darkrp", name = "Pharma Freezer"}
SEIZE_REGISTRY["bp_bunsen_burner"] = {value = Static(5000), owner = "darkrp", name = "Bunsen Burner"}
SEIZE_REGISTRY["bp_beaker"] = {value = Static(500), owner = "darkrp", name = "Beaker"}

local BANK_MIN = Vector(-4540.740234, -2217.567139, -270.380219)
local BANK_MAX = Vector(-3591.170654, -1067.912476, 223.829422)

SEIZE_REGISTRY["sprinter_rack"] = {
    value = function(ent)
        if ent:GetPos():WithinAABox(BANK_MIN, BANK_MAX) then return nil end
        return 10000
    end,
    owner = "darkrp",
    name = "Printer Rack"
}

local function PrinterSeizeValue(ent)
    local pos = ent:GetPos()
    if pos:WithinAABox(BANK_MIN, BANK_MAX) then return nil end
    local total = 0
    if ent.GetMoney then
        total = total + (ent:GetMoney() or 0)
    end
    if ent.data then
        total = total + (ent.data.price or 0)
        if ent.data.upgrades then
            for _, upgrade in pairs(ent.data.upgrades) do
                if upgrade.baseprice and upgrade.stage then
                    total = total + (upgrade.baseprice * upgrade.stage)
                end
            end
        end
    end
    if total <= 0 then return 40000 end
    return math.floor(total)
end

SEIZE_REGISTRY["sprinter_bronze_printer"] = {value = PrinterSeizeValue, owner = "darkrp", name = "Money Printer"}
SEIZE_REGISTRY["sprinter_silver_printer"] = {value = PrinterSeizeValue, owner = "darkrp", name = "Money Printer"}
SEIZE_REGISTRY["sprinter_diamond_printer"] = {value = PrinterSeizeValue, owner = "darkrp", name = "Money Printer"}
SEIZE_REGISTRY["sprinter_platinum_printer"] = {value = PrinterSeizeValue, owner = "darkrp", name = "Money Printer"}
SEIZE_REGISTRY["sprinter_obsidian_printer"] = {value = PrinterSeizeValue, owner = "darkrp", name = "Money Printer"}
SEIZE_REGISTRY["sprinter_plutonium_printer"] = {value = PrinterSeizeValue, owner = "darkrp", name = "Money Printer"}
SEIZE_REGISTRY["sprinter_mint_printer"] = {value = PrinterSeizeValue, owner = "darkrp", name = "Money Printer"}

SEIZE_REGISTRY["zbf_bot"] = {
    value = function(ent)
        if zbf and zbf.Bot and zbf.Bot.GetPrice and zbf.config and zbf.config.Controller then
            local price = zbf.Bot.GetPrice(ent:GetBotID())
            if price and price > 0 then
                return math.floor(price * (zbf.config.Controller.sell_refund or 0.7))
            end
        end
        return 1000
    end,
    owner = "zclib",
    name = "Crypto Bot"
}

SEIZE_REGISTRY["zmlab2_item_meth"] = {
    value = function(ent)
        if zmlab2 and zmlab2.Meth and zmlab2.Meth.GetValue then
            local val = zmlab2.Meth.GetValue(ent:GetMethType(), ent:GetMethAmount(), ent:GetMethQuality())
            if val and val > 0 then return math.floor(val) end
        end
        return 1000
    end,
    owner = "zclib",
    name = "Meth"
}

SEIZE_REGISTRY["zmlab2_item_methylamine"] = {value = Static(300), owner = "zclib", name = "Methylamine"}
SEIZE_REGISTRY["zmlab2_item_acid"] = {value = Static(200), owner = "zclib", name = "Acid"}
SEIZE_REGISTRY["zmlab2_item_aluminium"] = {value = Static(200), owner = "zclib", name = "Aluminium"}
SEIZE_REGISTRY["zmlab2_item_crate"] = {
    value = function(ent)
        if zmlab2 and zmlab2.Meth and zmlab2.Meth.GetValue then
            local val = zmlab2.Meth.GetValue(ent:GetMethType(), ent:GetMethAmount(), ent:GetMethQuality())
            if val and val > 0 then return math.floor(val) end
        end
        return 200
    end,
    owner = "zclib",
    name = "Meth Crate"
}
SEIZE_REGISTRY["zmlab2_item_palette"] = {value = Static(200), owner = "zclib", name = "Meth Palette"}
SEIZE_REGISTRY["zmlab2_item_autobreaker"] = {value = Static(1000), owner = "zclib", name = "Ice Breaker"}
SEIZE_REGISTRY["zmlab2_item_frezzertray"] = {value = Static(500), owner = "zclib", name = "Freezer Tray"}
SEIZE_REGISTRY["zmlab2_item_lox"] = {value = Static(200), owner = "zclib", name = "Liquid Oxygen"}
SEIZE_REGISTRY["zmlab2_tent_door"] = {value = Static(500), owner = "zclib", name = "Meth Tent Door"}

SEIZE_REGISTRY["zgo2_jar"] = {
    value = function(ent)
        if ent.GetWeedID and ent.GetWeedAmount then
            local val = WeedValue(ent:GetWeedID(), ent:GetWeedAmount())
            if val then return val end
        end
        return 500
    end,
    owner = "zclib",
    name = "Weed Jar"
}

SEIZE_REGISTRY["zgo2_baggy"] = {
    value = function(ent)
        if ent.GetWeedID and ent.GetWeedAmount then
            local val = WeedValue(ent:GetWeedID(), ent:GetWeedAmount())
            if val then return val end
        end
        return 250
    end,
    owner = "zclib",
    name = "Weed Baggy"
}

SEIZE_REGISTRY["zgo2_weedblock"] = {
    value = function(ent)
        if ent.GetWeedID and ent.GetWeedAmount then
            local val = WeedValue(ent:GetWeedID(), ent:GetWeedAmount())
            if val then return val end
        end
        return 1000
    end,
    owner = "zclib",
    name = "Weed Block"
}

SEIZE_REGISTRY["zgo2_weedbranch"] = {
    value = function(ent)
        if ent.GetPlantID and zgo2 and zgo2.Plant and zgo2.Plant.GetSellValue then
            local plantID = ent:GetPlantID()
            if plantID and plantID > 0 then
                local sellVal = zgo2.Plant.GetSellValue(plantID)
                if sellVal and sellVal > 0 then return math.floor(sellVal) end
            end
        end
        return 500
    end,
    owner = "zclib",
    name = "Weed Branch"
}

SEIZE_REGISTRY["zgo2_plant"] = {
    value = function(ent)
        if ent.GetPlantID and zgo2 and zgo2.Plant and zgo2.Plant.GetSellValue then
            local plantID = ent:GetPlantID()
            if plantID and plantID > 0 then
                local sellVal = zgo2.Plant.GetSellValue(plantID)
                if sellVal and sellVal > 0 then return math.floor(sellVal) end
            end
        end
        return 500
    end,
    owner = "zclib",
    name = "Weed Plant"
}

SEIZE_REGISTRY["zgo2_edible"] = {
    value = function(ent)
        if ent.GetWeedID and ent.GetWeedAmount then
            local val = WeedValue(ent:GetWeedID(), ent:GetWeedAmount())
            if val then return val end
        end
        return 500
    end,
    owner = "zclib",
    name = "Weed Edible"
}

SEIZE_REGISTRY["zgo2_joint_ent"] = {
    value = function(ent)
        if ent.GetWeedID and ent.GetWeedAmount then
            local val = WeedValue(ent:GetWeedID(), ent:GetWeedAmount())
            if val then return val end
        end
        return 250
    end,
    owner = "zclib",
    name = "Joint"
}

SEIZE_REGISTRY["zgo2_backmix"] = {value = Static(500), owner = "zclib", name = "Weed Backmix"}
SEIZE_REGISTRY["zgo2_crate"] = {value = Static(1000), owner = "zclib", name = "Weed Crate"}
SEIZE_REGISTRY["zgo2_jarcrate"] = {value = Static(1000), owner = "zclib", name = "Jar Crate"}
SEIZE_REGISTRY["zgo2_soil"] = {value = Static(100), owner = "zclib", name = "Soil"}
SEIZE_REGISTRY["zgo2_seed"] = {value = Static(500), owner = "zclib", name = "Weed Seed"}
SEIZE_REGISTRY["zgo2_doobytable"] = {value = Static(1000), owner = "zclib", name = "Dooby Table"}
SEIZE_REGISTRY["zgo2_palette"] = {value = Static(1000), owner = "zclib", name = "Weed Palette"}
SEIZE_REGISTRY["zgo2_oven"] = {value = Static(2000), owner = "zclib", name = "Weed Oven"}
SEIZE_REGISTRY["zgo2_splicer"] = {value = Static(3000), owner = "zclib", name = "Weed Splicer"}
SEIZE_REGISTRY["zgo2_battery"] = {value = Static(500), owner = "zclib", name = "Battery"}
SEIZE_REGISTRY["zgo2_bulb"] = {value = Static(500), owner = "zclib", name = "Grow Bulb"}
SEIZE_REGISTRY["zgo2_fuel"] = {value = Static(500), owner = "zclib", name = "Generator Fuel"}

SEIZE_REGISTRY["zcm_firecracker"] = {value = Static(26500), owner = "zcm", name = "Firecracker"}

SEIZE_REGISTRY["zcm_box"] = {
    value = function(ent)
        if ent.GetFireworkCount then
            local count = ent:GetFireworkCount() or 0
            if count > 0 then return count * 26500 end
        end
        return 26500
    end,
    owner = "zcm",
    name = "Firework Box"
}

SEIZE_REGISTRY["zcm_palette"] = {
    value = function(ent)
        if ent.GetFireworkCount then
            local count = ent:GetFireworkCount() or 0
            if count > 0 then return count * 26500 end
        end
        return 26500
    end,
    owner = "zcm",
    name = "Firework Palette"
}

SEIZE_REGISTRY["zcm_crackerpack"] = {
    value = function(ent)
        if ent.GetCrackerCount then
            local count = ent:GetCrackerCount() or 0
            if count > 0 then return count * 26500 end
        end
        return 26500
    end,
    owner = "zcm",
    name = "Cracker Pack"
}

SEIZE_REGISTRY["zcm_blackpowder"] = {value = Static(1000), owner = "zcm", name = "Black Powder"}
SEIZE_REGISTRY["zcm_paperroll"] = {value = Static(1000), owner = "zcm", name = "Paper Roll"}

SEIZE_REGISTRY["zyb_jar"] = {value = Static(90000), owner = "zyb", name = "Moonshine Jar"}
SEIZE_REGISTRY["zyb_jarcrate"] = {value = Static(90000), owner = "zyb", name = "Moonshine Crate"}
SEIZE_REGISTRY["zyb_jarpack"] = {value = Static(90000), owner = "zyb", name = "Moonshine Pack"}

SEIZE_REGISTRY["zyb_yeast"] = {value = Static(500), owner = "zyb", name = "Yeast"}
SEIZE_REGISTRY["zyb_sugar"] = {value = Static(300), owner = "zyb", name = "Sugar"}
SEIZE_REGISTRY["zyb_water"] = {value = Static(200), owner = "zyb", name = "Water"}
SEIZE_REGISTRY["zyb_fuel"] = {value = Static(500), owner = "zyb", name = "Fuel"}
SEIZE_REGISTRY["zyb_motor"] = {value = Static(1000), owner = "zyb", name = "Motor"}
SEIZE_REGISTRY["zyb_paperbag"] = {value = Static(200), owner = "zyb", name = "Paper Bag"}
SEIZE_REGISTRY["zyb_upgrade"] = {value = Static(1000), owner = "zyb", name = "Moonshine Upgrade"}
SEIZE_REGISTRY["zyb_constructionkit_condenser"] = {value = Static(3000), owner = "zyb", name = "Condenser Kit"}
SEIZE_REGISTRY["zyb_constructionkit_cooler"] = {value = Static(3000), owner = "zyb", name = "Cooler Kit"}

SEIZE_REGISTRY["lean_cup"] = {
    value = function(ent)
        if ent.Getliquid and ent:Getliquid() then
            return 21500
        end
        return 500
    end,
    owner = "none",
    name = "Lean Cup"
}

SEIZE_REGISTRY["durgz_alcohol"] = {value = Static(3500), owner = "none", name = "Alcohol"}
SEIZE_REGISTRY["durgz_aspirin"] = {value = Static(2500), owner = "none", name = "Aspirin"}
SEIZE_REGISTRY["durgz_cigarette"] = {value = Static(1500), owner = "none", name = "Cigarette"}
SEIZE_REGISTRY["durgz_cocaine"] = {value = Static(5500), owner = "none", name = "Cocaine"}
SEIZE_REGISTRY["durgz_heroine"] = {value = Static(4500), owner = "none", name = "Heroine"}
SEIZE_REGISTRY["durgz_lsd"] = {value = Static(6500), owner = "none", name = "LSD"}
SEIZE_REGISTRY["durgz_meth"] = {value = Static(7500), owner = "none", name = "Meth Bag"}
SEIZE_REGISTRY["durgz_mushroom"] = {value = Static(6500), owner = "none", name = "Mushrooms"}
SEIZE_REGISTRY["durgz_weed"] = {value = Static(5000), owner = "none", name = "Weed Bag"}
SEIZE_REGISTRY["durgz_pcp"] = {value = Static(6000), owner = "none", name = "PCP"}

SEIZE_REGISTRY["bp_pill_bottle"] = {
    value = function(ent)
        if BLUES_PHARMA and BLUES_PHARMA.CONFIG and BLUES_PHARMA.CONFIG.SellPrices and ent.GetRecipeID then
            return BLUES_PHARMA.CONFIG.SellPrices[ent:GetRecipeID()] or 25000
        end
        return 25000
    end,
    owner = "darkrp",
    name = "Pill Bottle"
}

SEIZE_REGISTRY["bp_chemical_a"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_b"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_c"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_d"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_17alph"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_2nap"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_acet"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_acet2"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_deio"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_keto_acid"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_prog"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_prop_acid"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_sali_acid"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}
SEIZE_REGISTRY["bp_chemical_sele"] = {value = Static(1000), owner = "darkrp", name = "Chemical"}

SEIZE_REGISTRY["sprinter_base"] = {
    value = function(ent)
        local total = 0
        if ent.GetMoney then
            total = total + (ent:GetMoney() or 0)
        end
        if ent.data then
            total = total + (ent.data.price or 0)
            if ent.data.upgrades then
                for _, upgrade in pairs(ent.data.upgrades) do
                    if upgrade.baseprice and upgrade.stage then
                        total = total + (upgrade.baseprice * upgrade.stage)
                    end
                end
            end
        end
        if total <= 0 then return 40000 end
        return math.floor(total)
    end,
    owner = "darkrp",
    name = "Money Printer"
}

SEIZE_REGISTRY["sprinter_base_phys"] = {
    value = function(ent)
        local total = 0
        if ent.GetMoney then
            total = total + (ent:GetMoney() or 0)
        end
        if ent.data then
            total = total + (ent.data.price or 0)
            if ent.data.upgrades then
                for _, upgrade in pairs(ent.data.upgrades) do
                    if upgrade.baseprice and upgrade.stage then
                        total = total + (upgrade.baseprice * upgrade.stage)
                    end
                end
            end
        end
        if total <= 0 then return 40000 end
        return math.floor(total)
    end,
    owner = "darkrp",
    name = "Money Printer"
}

SEIZE_REGISTRY["spawned_shipment"] = {
    value = function(ent)
        if ent.dt and ent.dt.contents then
            local tbl = CustomShipments and CustomShipments[ent.dt.contents]
            if tbl and tbl.price then
                local count = ent.dt.count or 1
                local perUnit = tbl.price / (tbl.amount or 1)
                return math.floor(perUnit * count)
            end
        end
        return 5000
    end,
    owner = "darkrp",
    name = "Weapon Shipment"
}

function SWEP:GetSeizeData(ent)
    if not IsValid(ent) then return nil end
    local class = ent:GetClass()
    if SEIZE_REGISTRY[class] then return SEIZE_REGISTRY[class] end
    local base = ent.Base
    if base and SEIZE_REGISTRY[base] then return SEIZE_REGISTRY[base] end
    return nil
end

