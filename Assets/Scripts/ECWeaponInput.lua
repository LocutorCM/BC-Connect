-- EC ACTION - weapon input state scaffold.
-- Attach to the weapon/player entity and map Fire, Aim and Reload input events.
-- Weapon visuals, ballistics, hit detection and animation are separate gameplay tasks.
local ECWeaponInput = {}

function ECWeaponInput:OnActivate()
    self.isFiring = false
    self.isAiming = false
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
        OnPressed = function()
            -- Reload event is exposed here for the weapon system to consume.
            GameplayNotificationBus.Event.OnEventBegin(
                self.entityId, GameplayNotificationId(self.entityId, "EC_ACTION_RELOAD"), nil)
        end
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
