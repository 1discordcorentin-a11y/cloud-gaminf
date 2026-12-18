-- oink.industries
-- lua source: addons/mutiny/lua/zbot/bot/sh_bot_level.lua
zbf = zbf or {}
zbf.Bot = zbf.Bot or {}

function zbf.Bot.GetLevelPerformance(Bot)
	if not zbf.config.LevelSystem.enabled then return 1 end
	return 1 + ((zbf.config.LevelSystem.max_performance / zbf.config.LevelSystem.max_level) * Bot:GetLevel())
end

