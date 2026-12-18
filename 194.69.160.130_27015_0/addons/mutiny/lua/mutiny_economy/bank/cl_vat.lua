-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_economy/bank/cl_vat.lua
local function OpenTaxMenu()
    if not LocalPlayer():IsSuperAdmin() then
        MutinyChat.AddText("Tax", Color(255, 0, 0), "Only superadmins can access the tax menu!")
        return
    end
    MutinyDelivery.Require("bank.vat", function(menu) menu.Open() end)
end

concommand.Add("tax_menu", function(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    OpenTaxMenu()
end)

hook.Add("PopulateToolMenu", "TaxSystemMenuOptions", function()
    spawnmenu.AddToolMenuOption("Utilities", "Admin", "TaxSystem", "Tax System", "", "", function(panel)
        panel:ClearControls()

        panel:Button("Open Tax Menu", "tax_menu")

        if LocalPlayer():IsSuperAdmin() then
            panel:Help("You are a superadmin and can access the tax system.")
        else
            panel:Help("Only superadmins can access the tax system.")
        end
    end)
end)
