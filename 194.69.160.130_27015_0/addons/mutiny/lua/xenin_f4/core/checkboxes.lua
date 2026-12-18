-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/core/checkboxes.lua
local PlyMeta = FindMetaTable("Player")
local GetPData = PlyMeta.GetPData
local SetPData = PlyMeta.SetPData

function F4Menu:GetCheckboxState(id)
  if (!F4Menu.Config.SaveCheckboxStates) then
    return F4Menu.Config.CheckboxStates[id]
  end

  return tobool(GetPData(LocalPlayer(), "xenin.f4menu.checkbox." .. id, F4Menu.Config.CheckboxStates[id]))
end

function F4Menu:SetCheckboxState(id, state)
  if (!F4Menu.Config.SaveCheckboxStates) then return end

  SetPData(LocalPlayer(), "xenin.f4menu.checkbox." .. id, tostring(state))
end

