-- EC ACTION - weapon input state scaffold.
-- Attach to the weapon/player entity and map Fire, Aim and Reload input events.
-- Ballistics, hit detection, damage, ammunition and animation are separate systems.
local ECWeaponInput = {}

function ECWeaponInput:OnActivate()
    self.isFiring = false
    self.isAiming = false
    self.reloadRequested = false
    self.handlers = {}

    local fire = {
        OnPressed = function() self.isFiring = true end,
        OnHeld = function() self.isFiring = true end,
        OnReleased = function() self.isFiring = false end
    }
    local aim = {
        OnPressed = function() self.isAiming = true end,
        OnReleased = function() self.isAiming = false end
    }
    local reload = {
        OnPressed = function() self.reloadRequested = true end
    }
    table.insert(self.handlers, InputEventNotificationBus.Connect(fire, InputEventNotificationId("Fire")))
    table.insert(self.handlers, InputEventNotificationBus.Connect(aim, InputEventNotificationId("Aim")))
    table.insert(self.handlers, InputEventNotificationBus.Connect(reload, InputEventNotificationId("Reload")))
end

function ECWeaponInput:OnDeactivate()
    if self.handlers then
        for _, handler in ipairs(self.handlers) do handler:Disconnect() end
        self.handlers = {}
    end
end

return ECWeaponInput
