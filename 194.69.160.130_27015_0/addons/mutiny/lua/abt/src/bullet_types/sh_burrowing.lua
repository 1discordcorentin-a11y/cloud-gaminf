-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_burrowing.lua

local TYPE = ABT.RegisterBulletType("burrowing", true)

local function Publish(target, charges)
    local first, count
    for charge in pairs(charges) do
        count = (count or 0) + 1
        if not first or charge.expires < first.expires then first = charge end
    end
    if not first then ABT.Feedback.ClearStatus(target, "burrowing") return end
    ABT.Feedback.SetStatus(target, "burrowing", first.expires, first.duration,
        target:LocalToWorld(first.pos), count)
end

function TYPE:PlayerHit(attacker, target, tr, dmginfo)
    if CLIENT or not target:Alive() then return end
    local cfg = self:Config()
    local charges = target.ABTBurrowCharges or {}
    target.ABTBurrowCharges = charges
    if table.Count(charges) >= cfg.maxCharges then return end

    local amount = dmginfo and dmginfo:GetDamage() * cfg.damageFraction or math.Rand(cfg.damage[1], cfg.damage[2])
    local delay = math.Rand(cfg.delay[1], cfg.delay[2])
    local charge = {pos = target:WorldToLocal(tr.HitPos), expires = CurTime() + delay, duration = delay}
    charges[charge] = true
    Publish(target, charges)

    timer.Simple(delay, function()
        if not IsValid(target) or target.ABTBurrowCharges ~= charges or not target:Alive() then return end
        charges[charge] = nil
        Publish(target, charges)
        if not IsValid(attacker) then return end
        local pos = target:LocalToWorld(charge.pos)
        ABT.Feedback.Event("burrowing", 2, attacker, target, pos, pos, vector_up)
        local wep = attacker:GetActiveWeapon()
        local d = DamageInfo()
        d:SetDamage(amount)
        d:SetDamageType(DMG_BLAST)
        d:SetAttacker(attacker)
        d:SetInflictor(IsValid(wep) and wep or attacker)
        d:SetDamagePosition(pos)
        d:SetDamageForce(vector_up * amount * 20)
        target:TakeDamageInfo(d)
        sound.Play("ABTExplosion", pos)
    end)
end

