-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/tarena/sh_tarena.lua
local meta = FindMetaTable("Player")

function meta:tArenaInArena()
	if SERVER then
		return self.tarenainfo
	else
		return self:GetNWString("tarena_arena", "") != ""
	end
end

function meta:tArenaGetArena()
	return self:GetNWString("tarena_arena", false)
end

function meta:tArenaActiveGetKills()
	return self:GetNWString("tarena_kills", 0)
end

function meta:tArenaIsInArena(arena)
	return self:GetNWString("tarena_arena", "") == arena
end

function tarena.GetLanguage(langstr)
	return tarena.lang and tarena.lang[tarena.config.lang] and tarena.lang[tarena.config.lang][langstr] or tarena.lang["en"][langstr]
end
