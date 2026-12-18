-- oink.industries
-- lua source: addons/mutiny/lua/zerosyeastbeast/sv/zyb_damage_sv.lua
if not SERVER then return end
zyb = zyb or {}
zyb.f = zyb.f or {}

function zyb.f.Entity_OnTakeDamage(ent,dmg)
	ent:TakePhysicsDamage(dmg)
	local damage = dmg:GetDamage()
	local class = ent:GetClass()
	local entHealth = zyb.config.Damageable[class]

	if entHealth and entHealth > 0 then
		ent.CurrentHealth = (ent.CurrentHealth or entHealth) - damage

		if (ent.CurrentHealth <= 0) then

			if class == "zyb_distillery" then
				local cooler = ent:GetCooler()
				local condenser = ent:GetCondenser()

				zyb.f.CreateEffectTable("yb_explosion", "zyb_explosion", ent, Angle(0, 0, 0), ent:GetPos() + ent:GetUp() * 50, nil)

				if IsValid(cooler) then
					SafeRemoveEntity(cooler)
				end

				if IsValid(condenser) then
					SafeRemoveEntity(condenser)
				end
			end

			SafeRemoveEntity(ent)
		end
	end
end

