-- oink.industries
-- lua source: addons/mutiny/lua/zbot/sh_zbf_hooks.lua

hook.Add("zbf_Job_Block","zbf_Job_Block_test",function(ply,JobID)

end)

hook.Add("zbf_Job_BlockFinish","zbf_Job_PreventFinish_test",function(Controller,JobID)

end)

hook.Add("zbf_Controller_GetWalletSize","zbf_Controller_GetWalletSize_test",function(Controller,ply,walletsize)

end)

hook.Add("zbf_Controller_GetBotLimit","zbf_Controller_GetBotLimit_test",function(Controller,ply,limit)

end)

hook.Add("zbf_Modify_JobPayment","zbf_Modify_JobPayment_test",function(ply,Controller,JobID,CurrencyType,CurrencyAmount)

	if IsValid(ply) and not ply:Alive() then CurrencyAmount = 0 end

end)

hook.Add("zbf_Crypto_CanMine","zbf_Crypto_CanMine_test",function(ply,CryptoShort)

end)

hook.Add("zbf_Crypto_CanBuy","zbf_Crypto_CanBuy_test",function(ply,CryptoShort)

end)

hook.Add("zbf_Crypto_OnBuy","zbf_Crypto_OnBuy_test",function(ply,CryptoShort,CryptoAmount,PurchaseCost)

end)

hook.Add("zbf_Crypto_CanSell","zbf_Crypto_CanSell_test",function(ply,CryptoShort)

end)

hook.Add("zbf_Crypto_OnSell","zbf_Crypto_OnSell_test",function(ply,CryptoShort,CryptoAmount,SellPrice)

end)

hook.Add("zbf_Crypto_CanSend","zbf_Crypto_CanSend_test",function(ply,CryptoShort)

end)

hook.Add("zbf_Crypto_OnSend","zbf_Crypto_OnSend_test",function(ply,CryptoShort,CryptoAmount,Target)

end)

hook.Add("zbf_BotNet_Ping","zbf_BotNet_Ping_test",function(Attacker_Ctrl,Attacker_Ply,Target_Ctrl,Target_Ply)

end)

hook.Add("zbf_BotNet_Steal","zbf_BotNet_Steal_test",function(Attacker_Ctrl,Attacker_Ply,Target_Ctrl,Target_Ply,CurrencyList)

end)

hook.Add("zbf_BotNet_Reboot","zbf_BotNet_Reboot_test",function(Attacker_Ctrl,Attacker_Ply,Target_Ctrl,Target_Ply,AttackBotCount)

end)

hook.Add("zbf_BotNet_Crash","zbf_BotNet_Crash_test",function(Attacker_Ctrl,Attacker_Ply,Target_Ctrl,Target_Ply,AttackBotCount,AttackDamagePerBot)

end)

hook.Add("zbf_BotNet_Highjack","zbf_BotNet_Highjack_test",function(Attacker_Ctrl,Attacker_Ply,Target_Ctrl,Target_Ply,AttackBotCount,HighjackTimePerBot)

end)

hook.Add("zbf_Neuro_CanTarget","zbf_Neuro_CanTarget_test",function(Attacker_Ply,Target_Ply)

end)

hook.Add("zbf_Neuro_PreventAttack","zbf_Neuro_PreventAttack_test",function(Attacker_Ply,Target_Ply)

end)

hook.Add("zbf_Neuro_Boost","zbf_Neuro_Boost_test",function(Attacker_Ply,Target_Ply)

end)

hook.Add("zbf_Neuro_Vitality","zbf_Neuro_Vitality_test",function(Attacker_Ply,Target_Ply)

end)

hook.Add("zbf_Neuro_Shield","zbf_Neuro_Shield_test",function(Attacker_Ply,Target_Ply)

end)

hook.Add("zbf_Neuro_Cripple","zbf_Neuro_Cripple_test",function(Attacker_Ply,Target_Ply)

end)

hook.Add("zbf_Neuro_Overheat","zbf_Neuro_Overheat_test",function(Attacker_Ply,Target_Ply)

end)

hook.Add("zbf_Vault_save","zbf_Vault_save_test",function(ply,Data,steamID64)

end)

hook.Add("zbf_Vault_load","zbf_Vault_load_test",function(ply)

end)

hook.Add("zbf_Vault_remove","zbf_Vault_remove_test",function(ply)

end)

local w, h = 270, 180
local vec = Vector(12.6, 0, 51.4)
local ang = Angle(0, 90, 85)
hook.Add("zbf_Controller_DisableInteraction", "zbf_Controller_DisableInteraction_test", function(Controller, ply)
	if not IsValid(Controller) then return end

end)

