-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/gangturf/cl_popup.lua
GANGTURF.JoinPopup = GANGTURF.JoinPopup or {}
GANGTURF.JoinPopup.Active = false

function GANGTURF:CloseJoinPopup()
    self.JoinPopup.Active = false
end

function GANGTURF:ShowJoinPopup()
end

