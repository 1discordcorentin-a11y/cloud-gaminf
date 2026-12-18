-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/net.lua

ABT.Net = {}

function ABT.RegisterNet(name)
	local msg = Threebow.RegisterNet("ABT"..name)
	if SERVER then
		net.Receivers[string.lower(msg.Name)] = nil
	end
	return msg
end

ABT.Net.BulletsFired = ABT.RegisterNet("BulletsFired")
	:Readers(net.ReadString, net.ReadEntity, function()
		return {
			Entity = net.ReadEntity(),
			HitNormal = net.ReadVector(),
			HitPos = net.ReadVector(),
			StartPos = net.ReadVector()
		}
	end)
	:Writers(net.WriteString, net.WriteEntity, function(tr)
		net.WriteEntity(tr.Entity)
		net.WriteVector(tr.HitNormal)
		net.WriteVector(tr.HitPos)
		net.WriteVector(tr.StartPos)
	end)

