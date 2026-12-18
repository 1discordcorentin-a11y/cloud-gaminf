-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/sh_language.lua

jBlacklist.LoadedLanguage = {}
jBlacklist.RegistredLanguages = {}

function jBlacklist.RegisterLang(lang)

	lang.Name = lang.Name or "UNKNOWN"

	jBlacklist.RegistredLanguages[lang.Name] = lang

	hook.Run("jBlacklist_LanguageRegistered", lang)

end

if SERVER then AddCSLuaFile("jblacklist/languages/sh_english.lua") end

include("jblacklist/languages/sh_english.lua")

hook.Run("jBlacklist_LanguagesFinishedLoading")

jBlacklist.LoadedLanguage = jBlacklist.RegistredLanguages["English"]
