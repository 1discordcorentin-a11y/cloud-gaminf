-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/sh_halloween_accessories.lua
local R = MutinySeasonal

local collection = {
    {id = "hw_pumpkin_king_crown", globalKey = "ITEM_801001", name = "Pumpkin King Crown", model = "models/mutiny/halloween_accessories/pumpkin_king_crown.mdl", slots = 1, bone = "ValveBiped.Bip01_Head1", pos = Vector(6, 0, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_coven_witch_hat", globalKey = "ITEM_801002", name = "Coven Witch Hat", model = "models/mutiny/halloween_accessories/coven_witch_hat.mdl", slots = 1, bone = "ValveBiped.Bip01_Head1", pos = Vector(6.6, 0, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_infernal_horns", globalKey = "ITEM_801003", name = "Infernal Horns", model = "models/mutiny/halloween_accessories/infernal_horns.mdl", slots = 1, bone = "ValveBiped.Bip01_Head1", pos = Vector(6, 0, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_widows_top_hat", globalKey = "ITEM_801004", name = "Widow's Top Hat", model = "models/mutiny/halloween_accessories/widows_top_hat.mdl", slots = 1, bone = "ValveBiped.Bip01_Head1", pos = Vector(6.6, 0, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_haunted_candle_crown", globalKey = "ITEM_801005", name = "Haunted Candle Crown", model = "models/mutiny/halloween_accessories/haunted_candle_crown.mdl", slots = 1, bone = "ValveBiped.Bip01_Head1", pos = Vector(6, 0, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_midnight_jester_hat", globalKey = "ITEM_801006", name = "Midnight Jester Hat", model = "models/mutiny/halloween_accessories/midnight_jester_hat.mdl", slots = 1, bone = "ValveBiped.Bip01_Head1", pos = Vector(6.6, 0, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_gravekeeper_hat", globalKey = "ITEM_801007", name = "Gravekeeper Hat", model = "models/mutiny/halloween_accessories/gravekeeper_hat.mdl", slots = 1, bone = "ValveBiped.Bip01_Head1", pos = Vector(6.6, 0, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_necromancer_circlet", globalKey = "ITEM_801008", name = "Necromancer Circlet", model = "models/mutiny/halloween_accessories/necromancer_circlet.mdl", slots = 1, bone = "ValveBiped.Bip01_Head1", pos = Vector(6, 0, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_batwing_spectacles", globalKey = "ITEM_801009", name = "Batwing Spectacles", model = "models/mutiny/halloween_accessories/batwing_spectacles.mdl", slots = 2, bone = "ValveBiped.Bip01_Head1", pos = Vector(3.43, 4.81, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_scarecrow_mask", globalKey = "ITEM_801010", name = "Scarecrow Mask", model = "models/mutiny/halloween_accessories/scarecrow_mask.mdl", slots = 6, bone = "ValveBiped.Bip01_Head1", pos = Vector(2.88, 4.45, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_bonegrin_mask", globalKey = "ITEM_801011", name = "Bonegrin Mask", model = "models/mutiny/halloween_accessories/bonegrin_mask.mdl", slots = 6, bone = "ValveBiped.Bip01_Head1", pos = Vector(2.88, 4.45, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_plague_raven_mask", globalKey = "ITEM_801012", name = "Plague Raven Mask", model = "models/mutiny/halloween_accessories/plague_raven_mask.mdl", slots = 6, bone = "ValveBiped.Bip01_Head1", pos = Vector(2.88, 4.45, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_pumpkin_visor", globalKey = "ITEM_801013", name = "Pumpkin Visor", model = "models/mutiny/halloween_accessories/pumpkin_visor.mdl", slots = 2, bone = "ValveBiped.Bip01_Head1", pos = Vector(3, 4.5, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_spiderweb_veil", globalKey = "ITEM_801014", name = "Spiderweb Veil", model = "models/mutiny/halloween_accessories/spiderweb_veil.mdl", slots = 6, bone = "ValveBiped.Bip01_Head1", pos = Vector(2.88, 4.45, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_vampire_fangs", globalKey = "ITEM_801015", name = "Vampire Fangs", model = "models/mutiny/halloween_accessories/vampire_fangs.mdl", slots = 4, bone = "ValveBiped.Bip01_Head1", pos = Vector(0.41, 5.09, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_spectral_monocle", globalKey = "ITEM_801016", name = "Spectral Monocle", model = "models/mutiny/halloween_accessories/spectral_monocle.mdl", slots = 2, bone = "ValveBiped.Bip01_Head1", pos = Vector(3.43, 4.81, 0), ang = Angle(0, -80.1, -90)},
    {id = "hw_coffin_backpack", globalKey = "ITEM_801017", name = "Coffin Backpack", model = "models/mutiny/halloween_accessories/coffin_backpack.mdl", slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = Vector(0.17, 5.3, 0), ang = Angle(0, -89.13, -90)},
    {id = "hw_crypt_bat_wings", globalKey = "ITEM_801018", name = "Crypt Bat Wings", model = "models/mutiny/halloween_accessories/crypt_bat_wings.mdl", slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = Vector(0.16, 4.4, 0), ang = Angle(0, -89.13, -90)},
    {id = "hw_witches_broom", globalKey = "ITEM_801019", name = "Witch's Broom", model = "models/mutiny/halloween_accessories/witches_broom.mdl", slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = Vector(0.15, 4, 0), ang = Angle(0, -89.13, -90)},
    {id = "hw_reapers_scythe", globalKey = "ITEM_801020", name = "Reaper's Scythe", model = "models/mutiny/halloween_accessories/reapers_scythe.mdl", slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = Vector(0.15, 3.8, 0), ang = Angle(0, -89.13, -90)},
    {id = "hw_haunted_lantern_pack", globalKey = "ITEM_801021", name = "Haunted Lantern Pack", model = "models/mutiny/halloween_accessories/haunted_lantern_pack.mdl", slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = Vector(0.19, 6.6, 0), ang = Angle(0, -89.13, -90)},
    {id = "hw_cursed_spellbook", globalKey = "ITEM_801022", name = "Cursed Spellbook", model = "models/mutiny/halloween_accessories/cursed_spellbook.mdl", slots = 8, bone = "ValveBiped.Bip01_Spine2", pos = Vector(0.17, 5.3, 0), ang = Angle(0, -89.13, -90)},
    {id = "hw_ghost_shoulder", globalKey = "ITEM_801023", name = "Shoulder Ghost", model = "models/mutiny/halloween_accessories/ghost_shoulder.mdl", slots = 16, bone = "ValveBiped.Bip01_Neck1", pos = Vector(-0.24, 1.65, -7), ang = Angle(0, -56.8, -90)},
    {id = "hw_spider_shoulder", globalKey = "ITEM_801024", name = "Shoulder Spider", model = "models/mutiny/halloween_accessories/spider_shoulder.mdl", slots = 16, bone = "ValveBiped.Bip01_Neck1", pos = Vector(-1.08, 2.2, 7), ang = Angle(0, -56.8, -90)},
}

MUTINY_HALLOWEEN_ACCESSORIES = {Accessories = collection}

local modelBase = "models/mutiny/halloween_accessories/"
local timerName = "MutinyHalloweenAccessories.Install"

local function InstallAccessories()
    if not SH_ACC or not SH_ACC.List or not SH_ACC.AddAccessory then return false end
    if CLIENT and (not SH_ACC.Offsets or not SH_ACC.DefineOffsetEasy) then return false end

    for _, item in ipairs(collection) do
        local accessory = SH_ACC.List[item.id]
        if not accessory then
            accessory = SH_ACC:AddAccessory(item.id, {
                name = item.name,
                mdl = item.model,
                slots = item.slots,
                price = 0,
                scale = 1,
            })
        end
        if accessory.mdl ~= item.model then
            ErrorNoHalt("[Halloween Accessories] Conflicting accessory ID: " .. item.id .. "\n")
            return false
        end
        accessory.canPurchase = false
        accessory.canSell = false
        if CLIENT then
            SH_ACC:DefineOffsetEasy(item.model, item.bone, item.pos, item.ang)
        end
    end

    if CLIENT then
        for _, ply in ipairs(player.GetAll()) do
            for _, accessory in pairs(ply.SH_Accessories or {}) do
                if IsValid(accessory) and string.StartWith(accessory.m_sModel or "", modelBase) then
                    accessory.m_Offset = SH_ACC:GetOffset(accessory.m_sModel, ply)
                end
            end
        end
    end

    return true
end

local function InstallCaseModel()
    if not BRICKS_SERVER or not BRICKS_SERVER.DEVCONFIG or not BRICKS_SERVER.DEVCONFIG.UnboxingCaseModels then return false end
    local models = BRICKS_SERVER.DEVCONFIG.UnboxingCaseModels
    local entry = models[8]
    if entry and entry.Model ~= modelBase .. "halloween_bag.mdl" then
        ErrorNoHalt("[Halloween Accessories] Conflicting case model ID: 8\n")
        return false
    end
    models[8] = {Name = "Halloween Accessory Bag", Model = modelBase .. "halloween_bag.mdl", FOV = 60}
    return true
end

local function Install()
    local accessoriesReady = InstallAccessories()
    local bagReady = InstallCaseModel()
    return accessoriesReady and bagReady
end

local function QueueInstall()
    timer.Remove(timerName)
    local attempts = 0
    timer.Create(timerName, 0.1, 100, function()
        attempts = attempts + 1
        if Install() then
            timer.Remove(timerName)
        elseif attempts == 100 then
            ErrorNoHalt("[Halloween Accessories] SH Accessories or Brick's Unboxing did not finish loading.\n")
        end
    end)
end

hook.Add("InitPostEntity", "MutinyHalloweenAccessories.Install", function()
    if not Install() then QueueInstall() end
end)

hook.Add("OnReloaded", "MutinyHalloweenAccessories.Install", QueueInstall)
hook.Add("BRS.Hooks.DevConfigLoad", "MutinyHalloweenAccessories.Install", QueueInstall)
hook.Add("BRS.Hooks.ConfigReceived", "MutinyHalloweenAccessories.Install", function()
    if not Install() then QueueInstall() end
end)

if not Install() then QueueInstall() end

