-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_unboxing_player.lua
local defaultBoosterCard = nil
BRS_UNBOXING_INVENTORY = BRS_UNBOXING_INVENTORY or {}
BRS_UNBOXING_INVENTORYDATA = BRS_UNBOXING_INVENTORYDATA or {}

local SYNC_CHANNELS = {
    {
        full = "BRS.Net.SetUnboxingInventory",
        delta = "BRS.Net.UnboxingInventoryDelta",
        hook = "BRS.Hooks.FillUnboxingInventory",
        get = function() return BRS_UNBOXING_INVENTORY end,
        set = function( t ) BRS_UNBOXING_INVENTORY = t end,
        read = function() return net.ReadUInt( 32 ) end,
    },
    {
        full = "BRS.Net.SetUnboxingInventoryData",
        delta = "BRS.Net.UnboxingInventoryDataDelta",
        hook = "BRS.Hooks.InventoryDataUpdated",
        get = function() return BRS_UNBOXING_INVENTORYDATA end,
        set = function( t ) BRS_UNBOXING_INVENTORYDATA = t end,
        read = function() return util.JSONToTable( net.ReadString() ) or {} end,
    },
}

local function RequestResync()
    for _, channel in ipairs( SYNC_CHANNELS ) do
        if( next( channel.pending ) ) then
            net.Start( "BRS.Net.RetryUnboxingInventory" )
            net.SendToServer()
            return
        end
    end
end

local function Drain( channel )
    local tbl = channel.get()
    local changes = channel.pending[channel.version + 1]
    while changes do
        channel.pending[channel.version + 1] = nil
        channel.version = channel.version + 1
        for k, v in pairs( changes ) do tbl[k] = v or nil end
        changes = channel.pending[channel.version + 1]
    end
    if( next( channel.pending ) and not timer.Exists( "BRS.Unboxing.InventoryResync" ) ) then
        timer.Create( "BRS.Unboxing.InventoryResync", 5, 1, RequestResync )
    end
end

for _, channel in ipairs( SYNC_CHANNELS ) do
    channel.version, channel.pending = 0, {}

    express.Receive( channel.full, function( data )
        if( not istable( data ) or not isnumber( data.v ) or data.v <= channel.version ) then return end
        channel.version = data.v
        channel.set( istable( data.t ) and data.t or {} )
        for v in pairs( channel.pending ) do
            if( v <= channel.version ) then channel.pending[v] = nil end
        end
        Drain( channel )
        hook.Run( channel.hook )
    end )

    net.Receive( channel.delta, function()
        local v = net.ReadUInt( 32 )
        local changes = {}
        for i = 1, net.ReadUInt( 8 ) do
            local k = net.ReadString()
            changes[k] = net.ReadBool() and channel.read() or false
        end
        if( v <= channel.version ) then return end
        channel.pending[v] = changes
        Drain( channel )
        if( channel.version == v ) then hook.Run( channel.hook ) end
    end )
end

BRS_UNBOXING_REMOTE_ITEMDATA = BRS_UNBOXING_REMOTE_ITEMDATA or {}

BRICKS_SERVER.UNBOXING.Func = BRICKS_SERVER.UNBOXING.Func or {}

function BRICKS_SERVER.UNBOXING.Func.SetRemoteItemData(scope, globalKey, data)
    if not scope or not globalKey then return end
    BRS_UNBOXING_REMOTE_ITEMDATA[scope] = BRS_UNBOXING_REMOTE_ITEMDATA[scope] or {}
    BRS_UNBOXING_REMOTE_ITEMDATA[scope][globalKey] = data
end

function BRICKS_SERVER.UNBOXING.Func.ClearRemoteItemScope(scope)
    if not scope then return end
    BRS_UNBOXING_REMOTE_ITEMDATA[scope] = nil
end

function BRICKS_SERVER.UNBOXING.Func.GetRemoteItemData(scope, globalKey)
    if not scope or not globalKey then return nil end
    local pool = BRS_UNBOXING_REMOTE_ITEMDATA[scope]
    return pool and pool[globalKey] or nil
end

function BRICKS_SERVER.UNBOXING.Func.ResolveItemInstanceData(globalKey, override)
    if not globalKey then return nil end
    if override then return override end
    return (BRS_UNBOXING_INVENTORYDATA or {})[globalKey]
end

BRS_UNBOXING_STATS = BRS_UNBOXING_STATS or {}
net.Receive( "BRS.Net.SetUnboxingStats", function()
    BRS_UNBOXING_STATS = net.ReadTable() or {}
end )

net.Receive( "BRS.Net.UpdateUnboxingStat", function()
    local key, value = net.ReadString(), net.ReadUInt( 32 )

    if( not key ) then return end

    BRS_UNBOXING_STATS[key] = value
end )
net.Receive("BRS.Net.RefreshUnboxingInventory", function()

    hook.Run("BRS.Hooks.FillUnboxingInventory")
end)
net.Receive( "BRS.Net.SendUnboxingItemNotification", function()
    local reason = net.ReadString()
    local items = net.ReadTable()

    BRICKS_SERVER.Func.CreateUnboxingItemNotification( reason, unpack( items ) )
end )

function GetDefaultBoosterCard()
    return defaultBoosterCard
end

net.Receive("BRS.Net.GetDefaultBoosterCard", function()
    defaultBoosterCard = net.ReadString()
    if defaultBoosterCard == "" then
        defaultBoosterCard = nil
    end
end)

BRS_PristinePrimaryCL = {}

local PRISTINE_FIELDS_CL = {"Damage", "RPM", "Spread", "KickUp", "KickDown", "KickHorizontal", "ClipSize", "DefaultClip"}

local function captureClientPristine(class, weapon)
    if BRS_PristinePrimaryCL[class] then return BRS_PristinePrimaryCL[class] end

    local source = weapons.Get(class)
    local stored = source and source.Primary or nil
    local live = (IsValid(weapon) and not weapon.BRS_PrimaryIsolated) and weapon.Primary or nil
    if not stored and not live then return nil end

    local base = {}
    for _, field in ipairs(PRISTINE_FIELDS_CL) do
        local value = stored and stored[field]
        if value == nil and live then value = live[field] end
        base[field] = value
    end

    BRS_PristinePrimaryCL[class] = base
    return base
end

local function setBoosts(weapon, boosts)
    if (not weapon.Primary) then return end

    local base = captureClientPristine(weapon:GetClass(), weapon)
    if not base then return end

    if not weapon.BRS_PrimaryIsolated then
        weapon.Primary = table.Copy(weapon.Primary)
        weapon.BRS_PrimaryIsolated = true
    end

    if boosts.damage   and base.Damage then weapon.Primary.Damage = base.Damage * boosts.damage   end
    if boosts.rpm      and base.RPM    then weapon.Primary.RPM    = base.RPM    * boosts.rpm      end
    if boosts.accuracy and base.Spread then weapon.Primary.Spread = base.Spread / boosts.accuracy end
    if boosts.recoil   then
        if base.KickUp         then weapon.Primary.KickUp         = base.KickUp         / boosts.recoil end
        if base.KickDown       then weapon.Primary.KickDown       = base.KickDown       / boosts.recoil end
        if base.KickHorizontal then weapon.Primary.KickHorizontal = base.KickHorizontal / boosts.recoil end
    end

    if (weapon.PrintName ~= "SSK .950 JDJ") and boosts.mag then
        if base.ClipSize    then weapon.Primary.ClipSize    = math.floor(base.ClipSize    * boosts.mag) end
        if base.DefaultClip then weapon.Primary.DefaultClip = math.floor(base.DefaultClip * boosts.mag) end
    end

    if LeyHitreg and LeyHitreg.WeaponSpreads then
        LeyHitreg.WeaponSpreads[weapon:GetClass()] = nil
    end
end

net.Receive("BRS.Net.SyncBoosterCard", function()
    local wep = net.ReadUInt(13)
    local wepClass = net.ReadString()
    local boosts = net.ReadTable()

    local tries = 0
    local timerIndex = "BRS.ApplyBoostsTo" .. wep
    timer.Create(timerIndex, 0.1, 0, function()
        local ent = Entity(wep)

        if (IsValid(ent)) then
            if (ent:GetClass() ~= wepClass) then
                timer.Remove(timerIndex)
                return
            end

            setBoosts(ent, boosts)
            timer.Remove(timerIndex)
        end

        tries = tries + 1
        if (tries >= 10) then
            timer.Remove(timerIndex)
        end
    end)
end)

concommand.Add("brs_reload" , function()
    hook.Run("BRS.Hooks.RefreshUnboxMenu")
end)

net.Receive("BRS.Net.EquipPrint", function()
 local rarCol = net.ReadColor()
 local wepName = net.ReadString()
 chat.AddText(Color(255, 0, 0), "{red MUTINY Unbox | } ", rarCol, wepName, color_white, " equipped!")
end)

net.Receive("BRS.Net.FinishedWeaponEquip", function()
if LocalPlayer().Unboxing_PurgeEquipped then
    RunConsoleCommand( "use", LocalPlayer().Unboxing_PurgeEquipped )
end

end)

local CachedTerritories = {}

local function CacheTerritories()
    CachedTerritories = ents.FindByClass("bricks_server_territory")
end

hook.Add("InitPostEntity", "BRS.CacheTerritoriesOnJoin", function()
    CacheTerritories()
end)

playerStatTrakData = {}
statActive = false
currentStatTrakKey = nil

net.Receive("BRS.Net.SyncStatTrak", function()
    local dataLength = net.ReadUInt(32)
    local compressedData = net.ReadData(dataLength)
    local jsonData = util.Decompress(compressedData)

    if jsonData then
        playerStatTrakData = util.JSONToTable(jsonData) or {}
    else
        playerStatTrakData = {}
        print("Failed to decompress StatTrak data.")
    end

end)

net.Receive("BRS.Net.SyncSingleStatTrak", function()
    local globalKey = net.ReadString()
    local kills = net.ReadUInt(32)

    playerStatTrakData[globalKey] = kills
end)

net.Receive("SetStatHUD", function()
    statActive = net.ReadBool()
    if statActive then
        currentStatTrakKey = net.ReadString()
    else
        net.ReadString()
        currentStatTrakKey = nil
    end
end)

net.Receive("IncrementKillStat", function()
    if not currentStatTrakKey then return end
    playerStatTrakData[currentStatTrakKey] = (playerStatTrakData[currentStatTrakKey] or 0) + 1
end)

function GetStatTrakKills(globalKey)
    return playerStatTrakData[globalKey] or 0
end

playerPetGrowthData = playerPetGrowthData or {}

net.Receive("BRS.Net.SyncPetGrowth", function()
    local dataLength = net.ReadUInt(32)
    local compressedData = net.ReadData(dataLength)
    local jsonData = util.Decompress(compressedData)
    if jsonData then
        playerPetGrowthData = util.JSONToTable(jsonData) or {}
    else
        playerPetGrowthData = {}
    end
end)

net.Receive("PetGrowth.Progress", function()
    local key = net.ReadString()
    local progress = net.ReadFloat()
    local growing = net.ReadBool()

    if key ~= "" then
        playerPetGrowthData = playerPetGrowthData or {}
        playerPetGrowthData[key] = progress
    end

    if PetGrowth then
        PetGrowth.LocalGrowing = growing
        PetGrowth.LocalProgress = progress
    end
end)

local function PetGrowthReady()
    net.Start("PetGrowth.Ready")
    net.SendToServer()
end

hook.Add("InitPostEntity", "PetGrowth.Ready", PetGrowthReady)

if IsValid(LocalPlayer()) then
    PetGrowthReady()
end

function GetPetGrowthProgress(globalKey)
    return (playerPetGrowthData or {})[globalKey] or 0
end

function GetPetGrowthStage(globalKey)
    if not PetGrowth then return "" end
    return PetGrowth.GetStage(GetPetGrowthProgress(globalKey))
end

function GetPetGrowthNamePrefix(globalKey)
    if not PetGrowth then return "" end
    local p = playerPetGrowthData and playerPetGrowthData[globalKey]
    if p == nil then return "" end
    local stage = PetGrowth.GetStage(p)
    return stage ~= "" and (stage .. " ") or ""
end

playerHUDRarity = {}

net.Receive("BRS.Net.ClientRarity", function()
    local class = net.ReadString()
    local rarity = net.ReadString()
    local color = net.ReadColor()

    playerHUDRarity[class] = {
        rarity = rarity,
        color = color
    }
end)

net.Receive("BRS.Net.RClientRarity", function()
    playerHUDRarity = {}
end)
