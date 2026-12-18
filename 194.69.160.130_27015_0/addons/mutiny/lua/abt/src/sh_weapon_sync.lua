-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/sh_weapon_sync.lua
local network = "ABT.WeaponTypes"

ABT.WeaponSyncVersion = 20261012

if SERVER then
    function ABT.SyncWeaponTypes(ply)
        if not IsValid(ply) or not ply:IsPlayer() then return end

        timer.Create("ABT.WeaponTypes." .. ply:EntIndex(), 0, 1, function()
            if not IsValid(ply) then return end
            local weapons = ply:GetWeapons()

            net.Start(network)
            net.WriteUInt(#weapons, 16)
            for _, weapon in ipairs(weapons) do
                net.WriteEntity(weapon)
                net.WriteString(ABT.GetWeaponType(weapon) or "")
            end
            net.Send(ply)
        end)
    end

    MutinyNet.Receive(network, {}, ABT.SyncWeaponTypes, { rate = 2, burst = 5, cooldown = 0.5 })

    hook.Add("WeaponEquip", network, function(_, ply)
        ABT.SyncWeaponTypes(ply)
    end)

    hook.Add("PlayerSwitchWeapon", network, function(ply)
        ABT.SyncWeaponTypes(ply)
    end)
else
    ABT.WeaponTypes = ABT.WeaponTypes or setmetatable({}, {__mode = "k"})

    function ABT.GetSyncedWeaponType(weapon)
        if not IsValid(weapon) or weapon:GetOwner() ~= LocalPlayer() then return nil end
        return ABT.WeaponTypes[weapon]
    end

    net.Receive(network, function()
        local types = setmetatable({}, {__mode = "k"})
        for _ = 1, net.ReadUInt(16) do
            local weapon, key = net.ReadEntity(), net.ReadString()
            if IsValid(weapon) then types[weapon] = key end
        end
        ABT.WeaponTypes = types
    end)

    hook.Add("EntityRemoved", network, function(weapon)
        ABT.WeaponTypes[weapon] = nil
    end)

    local lastWeapon, nextRequest = nil, 0
    timer.Create("ABT.WeaponTypes.Request", 0.25, 0, function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local weapon = ply:GetActiveWeapon()
        if not IsValid(weapon) then return end
        if weapon == lastWeapon and ABT.WeaponTypes[weapon] ~= nil then return end
        local now = RealTime()
        if nextRequest > now or util.NetworkStringToID(network) == 0 then return end
        lastWeapon, nextRequest = weapon, now + 1
        net.Start(network)
        net.SendToServer()
    end)
end

