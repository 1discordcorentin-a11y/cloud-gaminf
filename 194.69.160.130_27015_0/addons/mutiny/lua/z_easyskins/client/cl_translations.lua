-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/client/cl_translations.lua
local translations = include( "z_easyskins/languages/cl_en.lua" )

function CL_EASYSKINS.Translate(str)

	return translations[str] or str

end

