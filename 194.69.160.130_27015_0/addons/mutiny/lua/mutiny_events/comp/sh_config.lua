-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/comp/sh_config.lua
MutinyComp = MutinyComp or {}

MutinyComp.Config = {
    Teams = {
        attackers = {
            name = "Terrorists",
            shortName = "T",
            model = "models/player/phoenix.mdl"
        },
        defenders = {
            name = "Counter-Terrorists",
            shortName = "CT",
            model = "models/player/gasmask.mdl"
        }
    },
    BombTimer = 40,
    DefuseTime = 7,
    BuyTime = 30,
    BuyZoneRadius = 500,
    StartMoney = 800,
    MaxPlayers = 10,

    Rating = {
        PlacementWinsRequired = 10
    }
}

MutinyComp.Modes = {
    DISABLED = 0,
    ADMIN = 1,
    COMPETITIVE = 2
}

MutinyComp.Ranks = {
    {name = "Unranked", minRating = 0, color = Color(150, 150, 150)},
    {name = "Silver I", minRating = 500, color = Color(192, 192, 192)},
    {name = "Silver II", minRating = 650, color = Color(192, 192, 192)},
    {name = "Silver III", minRating = 800, color = Color(192, 192, 192)},
    {name = "Silver Elite", minRating = 950, color = Color(192, 192, 192)},
    {name = "Silver Elite Master", minRating = 1100, color = Color(192, 192, 192)},
    {name = "Gold Nova I", minRating = 1250, color = Color(255, 215, 0)},
    {name = "Gold Nova II", minRating = 1400, color = Color(255, 215, 0)},
    {name = "Gold Nova III", minRating = 1550, color = Color(255, 215, 0)},
    {name = "Gold Nova Master", minRating = 1700, color = Color(255, 215, 0)},
    {name = "Master Guardian I", minRating = 1850, color = Color(0, 150, 255)},
    {name = "Master Guardian II", minRating = 2000, color = Color(0, 150, 255)},
    {name = "Master Guardian Elite", minRating = 2150, color = Color(0, 150, 255)},
    {name = "Distinguished Master Guardian", minRating = 2300, color = Color(0, 150, 255)},
    {name = "Legendary Eagle", minRating = 2500, color = Color(160, 32, 240)},
    {name = "Legendary Eagle Master", minRating = 2700, color = Color(160, 32, 240)},
    {name = "Supreme Master First Class", minRating = 2900, color = Color(255, 100, 0)},
    {name = "Global Elite", minRating = 3100, color = Color(255, 0, 0)}
}

MutinyComp.Weapons = {
    pistols = {
        {class = "m9k_usp", name = "USP", price = 200},
        {class = "m9k_contender", name = "Thompson Contender", price = 250},
        {class = "m9k_remington1858", name = "Remington 1858", price = 250},
        {class = "m9k_sig_p229r", name = "SIG Sauer", price = 300},
        {class = "m9k_glocks", name = "Silenced Glock", price = 350},
        {class = "m9k_deagle", name = "Deagle", price = 400},
        {class = "m9k_luger", name = "P08 Luger", price = 400},
        {class = "m9k_glock", name = "Glock 18", price = 650},
        {class = "m9k_tec9", name = "Tec-9", price = 700},
        {class = "m9k_dragondeagle", name = "Dragon Deagle", price = 1800}
    },
    smgs = {
        {class = "m9k_sko", name = "Skorpion", price = 1000},
        {class = "m9k_uzi", name = "Uzi", price = 1200},
        {class = "m9k_bizonp19", name = "Bizon", price = 1200},
        {class = "m9k_mp7", name = "MP7", price = 1700},
        {class = "m9k_kac_pdw", name = "KAC PDW", price = 1400},
        {class = "m9k_mp5", name = "MP5", price = 1500},
        {class = "m9k_honeybadger", name = "Honey Badger", price = 1500},
        {class = "m9k_mp9", name = "MP9", price = 1800},
        {class = "m9k_smgp90", name = "P90", price = 2200},
        {class = "juju_ppsh", name = "PPSH", price = 2500}
    },
    rifles = {
        {class = "m9k_m4a1", name = "M4A1", price = 2000},
        {class = "m9k_fal", name = "FN FAL", price = 2200},
        {class = "m9k_val", name = "AS VAL", price = 2400},
        {class = "m9k_famas", name = "Famas", price = 2400},
        {class = "m9k_scar", name = "SCAR", price = 2800},
        {class = "m9k_acr", name = "ACR", price = 2800},
        {class = "m9k_ak47_metagaming_blue", name = "AK Metagaming", price = 2800},
        {class = "m9k_ak5", name = "AK-5C", price = 3200},
        {class = "m9k_l85", name = "L85", price = 3200},
        {class = "m9k_sl8", name = "SL8", price = 3800},
        {class = "atlas_m4a4_howl", name = "M4A4 Howl", price = 3800},
        {class = "m9k_fg42", name = "FG42", price = 4500}
    },
    snipers = {
        {class = "ryry_msr", name = "MSR", price = 1500},
        {class = "m9k_aw50", name = "AI AW50", price = 2000},
        {class = "m9k_m24", name = "M24", price = 2200},
        {class = "m9k_svt40", name = "SVT 40", price = 2500},
        {class = "m9k_barret_m82", name = "Barrett M82", price = 3000},
        {class = "m9k_svu", name = "SVU", price = 3000},
        {class = "m9k_psg1", name = "PSG", price = 3500},
        {class = "m9k_dragunov", name = "SVD", price = 4000},
        {class = "blast_jdj", name = "SSK JDJ", price = 5500}
    },
    heavy = {
        {class = "m9k_remington870", name = "Remington 870", price = 1800},
        {class = "m9k_ksg", name = "KSG", price = 2000},
        {class = "m9k_akimboshotguns", name = "Akimbo Shotguns", price = 2500},
        {class = "m9k_jackhammer", name = "Jackhammer", price = 2500},
        {class = "m9k_sawed-off", name = "Sawed Off", price = 2800},
        {class = "m9k_browningauto5", name = "Browning Auto", price = 2800},
        {class = "m9k_dbarrel", name = "Double Barrel", price = 3200},
        {class = "m9k_spas12", name = "SPAS-12", price = 3500},
        {class = "m9k_ares_shrike", name = "Ares Shrike", price = 3500},
        {class = "m9k_minigun", name = "Minigun", price = 4000},
        {class = "m9k_m60", name = "M60", price = 4000},
        {class = "m9k_pkm", name = "PKM", price = 4500},
        {class = "m9k_m249lmg", name = "M249", price = 5000},
        {class = "blast_lsat", name = "LSAT", price = 6000}
    },
    equipment = {
        {class = "item_kevlar", name = "Kevlar Vest", price = 650},
        {class = "weapon_csgo_hegrenade", name = "HE Grenade", price = 300, maxOwned = 1},
        {class = "weapon_csgo_flashbang", name = "Flashbang", price = 200, maxOwned = 2},
        {class = "weapon_csgo_smokegrenade", name = "Smoke Grenade", price = 300, maxOwned = 1},
        {class = "weapon_csgo_molotov", name = "Molotov", price = 400, attackerOnly = true, maxOwned = 1},
        {class = "weapon_csgo_incgrenade", name = "Incendiary", price = 400, defenderOnly = true, maxOwned = 1},
        {class = "weapon_csgo_decoy", name = "Decoy Grenade", price = 50, maxOwned = 1}
    }
}

function MutinyComp.GetRankFromElo(rating, placementWins)
    placementWins = placementWins or 0
    local requiredWins = MutinyComp.Config.Rating.PlacementWinsRequired

    if placementWins < requiredWins then
        return "Unranked", Color(150, 150, 150)
    end

    local result = MutinyComp.Ranks[1]
    for i = #MutinyComp.Ranks, 1, -1 do
        if rating >= MutinyComp.Ranks[i].minRating then
            result = MutinyComp.Ranks[i]
            break
        end
    end
    return result.name, result.color
end

function MutinyComp.IsPlacement(placementWins)
    return (placementWins or 0) < MutinyComp.Config.Rating.PlacementWinsRequired
end

function MutinyComp.GetTeamShortName(team)
    if MutinyComp.Config.Teams[team] then
        return MutinyComp.Config.Teams[team].shortName
    end
    return team
end

