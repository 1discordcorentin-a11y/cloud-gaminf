-- oink.industries
-- lua source: addons/mutiny/lua/reality_development/functions/sh_products.lua
local PRODUCTS = {}
local SPRODUCTS = {}

function RDV.LIBRARY.RegisterProduct(name, requirements, icon)
    PRODUCTS[name] = requirements

    table.insert(SPRODUCTS, {
        Name = name,
        Requirements = requirements,
        Icon = icon
    })

    for k, v in ipairs(requirements) do
        if v.Check and ( v.Check() == false ) then
            MsgC(Color(255,0,0), "["..name.."] ", Color(255,255,255), "Unable to register product, missing requirement(s): "..v.Name.."\n")

            return false
        end
    end

    MsgC(Color(75,170,200), "["..name.."] ", Color(255,255,255), "Successfully registered product.\n")

    return true
end

function RDV.LIBRARY.GetProduct(name)
    for k, v in ipairs(SPRODUCTS) do
        if ( v.Name ~= name ) then continue end

        return SPRODUCTS[k]
    end
end
