-- oink.industries
-- lua source: addons/mutiny/lua/zbot/vault/sh_vault_earnings.lua
zbf = zbf or {}
zbf.MoneyTrack = zbf.MoneyTrack or {}

function zbf.MoneyTrack.Get(ply)
	return ply.zbf_MoneyTrack or {}
end

function zbf.MoneyTrack.GetDifference(ply,c_type)
	if ply.zbf_MoneyTrack == nil then ply.zbf_MoneyTrack = {} end

	local c_amount = ply.zbf_Wallet[c_type]
	if not c_amount then return 0 end

	local InvestedMoney = ply.zbf_MoneyTrack[ c_type ] or 0

	local CurrentMoney = math.Round(c_amount * zbf.Currency.GetValue(c_type))

	return CurrentMoney - InvestedMoney
end

if SERVER then

	function zbf.MoneyTrack.Set(ply,list)
		ply.zbf_MoneyTrack = list

		zbf.MoneyTrack.Update(ply)
	end

	function zbf.MoneyTrack.Add(ply,c_type,money)
		if ply.zbf_MoneyTrack == nil then ply.zbf_MoneyTrack = {} end
		ply.zbf_MoneyTrack[ c_type ] = (ply.zbf_MoneyTrack[ c_type ] or 0) + money

		zbf.MoneyTrack.Update(ply)
	end

	function zbf.MoneyTrack.Remove(ply,c_type,money)
		if ply.zbf_MoneyTrack == nil then ply.zbf_MoneyTrack = {} end
		ply.zbf_MoneyTrack[ c_type ] = math.Clamp((ply.zbf_MoneyTrack[ c_type ] or 0) - money, 0, 1000000000)

		zbf.MoneyTrack.Update(ply)
	end

	util.AddNetworkString("zbf_MoneyTrack_Update")
	function zbf.MoneyTrack.Update(ply)
		net.Start("zbf_MoneyTrack_Update")
		net.WriteUInt(table.Count(ply.zbf_MoneyTrack),8)
		for k,v in pairs(ply.zbf_MoneyTrack) do
			net.WriteUInt(k,8)
			net.WriteUInt(v,32)
		end
		net.Send(ply)
	end
else

	net.Receive("zbf_MoneyTrack_Update", function(len)
		zclib.Debug_Net("zbf_MoneyTrack_Update", len)

		LocalPlayer().zbf_MoneyTrack = {}

		local count = net.ReadUInt(8)
		for i = 1, count do
			local id = net.ReadUInt(8)
			local money = net.ReadUInt(32)
			LocalPlayer().zbf_MoneyTrack[ id ] = money
		end
	end)
end

