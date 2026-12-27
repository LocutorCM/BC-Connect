-- EC ACTION - touch-control bridge.
-- Connect Android UI widgets to this entity using Gameplay Notifications:
-- EC_TOUCH_MOVE (Vector2), EC_TOUCH_LOOK (Vector2 delta), and button events
-- EC_TOUCH_FIRE_DOWN/UP, EC_TOUCH_AIM_DOWN/UP, EC_TOUCH_RELOAD, EC_TOUCH_JUMP.
-- The UI layer is authored separately in the O3DE level.
local ECMobileControls = {
    Properties = {
        PlayerEntity = { default = EntityId() },
        MoveEvent = { default = "EC_TOUCH_MOVE" },
        LookEvent = { default = "EC_TOUCH_LOOK" },
        FireDownEvent = { default = "EC_TOUCH_FIRE_DOWN" },
        FireUpEvent = { default = "EC_TOUCH_FIRE_UP" },
        AimDownEvent = { default = "EC_TOUCH_AIM_DOWN" },
        AimUpEvent = { default = "EC_TOUCH_AIM_UP" },
        ReloadEvent = { default = "EC_TOUCH_RELOAD" },
        JumpEvent = { default = "EC_TOUCH_JUMP" }
    }
}
function ECMobileControls:OnActivate()
    self.handlers = {}
    local function listen(eventName, callback)
        local id = GameplayNotificationId(self.entityId, eventName)
        table.insert(self.handlers, GameplayNotificationBus.Connect({ OnEventBegin = callback }, id))
    end
    listen(self.Properties.MoveEvent, function(value)
        self:SendInput("EC_ACTION_TOUCH_MOVE", value)
    end)
    listen(self.Properties.LookEvent, function(value)
        self:SendInput("EC_ACTION_TOUCH_LOOK", value)
    end)
    listen(self.Properties.FireDownEvent, function() self:SendInput("Fire", true) end)
    listen(self.Properties.FireUpEvent, function() self:SendInput("Fire", false) end)
    listen(self.Properties.AimDownEvent, function() self:SendInput("Aim", true) end)
    listen(self.Properties.AimUpEvent, function() self:SendInput("Aim", false) end)
    listen(self.Properties.ReloadEvent, function() self:SendInput("Reload", true) end)
    listen(self.Properties.JumpEvent, function() self:SendInput("Jump", true) end)
end
function ECMobileControls:SendInput(eventName, value)
    if not self.Properties.PlayerEntity:IsValid() then return end
    GameplayNotificationBus.Event.OnEventBegin(
        self.Properties.PlayerEntity,
        GameplayNotificationId(self.Properties.PlayerEntity, eventName),
        value)
end
function ECMobileControls:OnDeactivate()
    if self.handlers then
        for _, handler in ipairs(self.handlers) do handler:Disconnect() end
        self.handlers = {}
    end
end
return ECMobileControls
