-- oink.industries
-- lua source: addons/mutiny/lua/zbot/wallet/cl_wallet.lua
if SERVER then return end
zbf = zbf or {}
zbf.Wallet = zbf.Wallet or {}

net.Receive("zbf_Wallet_UpdateCurrency", function(len)
	zclib.Debug_Net("zbf_Wallet_UpdateCurrency", len)
	local ent = net.ReadEntity()
	if not IsValid(ent) then return end

	if ent.zbf_Wallet then
		ent.zbf_LastWallet = table.Copy(ent.zbf_Wallet)
	end

	ent.zbf_Wallet = {}

	local count = net.ReadUInt(8)
	for i = 1, count do
		local id = net.ReadUInt(8)
		local amount = math.Round(net.ReadDouble(),zbf.Currency.GetPrecision(id))
		ent.zbf_Wallet[ id ] = amount
	end

	hook.Run("zbf_Wallet_OnCurrencyUpdated",ent,ent.zbf_Wallet)
end)

