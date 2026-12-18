-- oink.industries
-- lua source: addons/mutiny/lua/zpiz/sh/zpiz_debug.lua
zpiz = zpiz || {}
zpiz.f = zpiz.f || {}

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function zpiz.f.Debug(mgs)
	if (zpiz.config.Debug) then
		if istable(mgs) then
			print("[    DEBUG    ] Table Start >")
			PrintTable(mgs)
			print("[    DEBUG    ] Table End <")
		else
			print("[    DEBUG    ] " .. mgs)
		end
	end
end

if SERVER then
	concommand.Add("zpiz_debug", function(ply, cmd, args)
		if zpiz.f.IsAdmin(ply) then
			local tr = ply:GetEyeTrace()
			local trEnt = tr.Entity

			if (IsValid(trEnt)) then
				if (trEnt:GetClass() == "zpiz_customertable") then
					PrintTable(trEnt.Customers)
				elseif (trEnt:GetClass() == "zpiz_opensign") then
					print("ActiveCustomerCount: " .. trEnt.ActiveCustomerCount)
					print("SignState: " .. tostring(trEnt:GetSignState()))
				end
			end
		end
	end)
end

