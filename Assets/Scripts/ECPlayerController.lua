-- EC ACTION - O3DE Lua first-person controller.
-- Requires Input + PhysX Character Controller; assign child CameraEntity.
local ECPlayerController = {
    Properties = {
        CameraEntity = { default = EntityId() },
        MoveSpeed = { default = 4.5 },
        Gravity = { default = 18.0 },
        JumpSpeed = { default = 6.0 },
        LookSensitivity = { default = 1.8 },
        TouchLookScale = { default = 0.005 },
        MaxPitchDegrees = { default = 82.0 }
    }
}
local function connectAxis(self, eventName, field, sign)
    local callbacks = {
        OnPressed = function(_, value) self[field] = (value or 1.0) * sign end,
        OnHeld = function(_, value) self[field] = (value or 0.0) * sign end,
        OnReleased = function() self[field] = 0.0 end
    }
    table.insert(self.inputHandlers,
        InputEventNotificationBus.Connect(callbacks, InputEventNotificationId(eventName)))
end
function ECPlayerController:OnActivate()
    self.inputHandlers, self.gameplayHandlers = {}, {}
    self.moveX, self.moveY, self.lookX, self.lookY = 0.0, 0.0, 0.0, 0.0
    self.touchMoveX, self.touchMoveY = 0.0, 0.0
    self.touchLookX, self.touchLookY = 0.0, 0.0
    self.verticalSpeed, self.pitchRadians = 0.0, 0.0
    self.jumpRequested = false
    pcall(function() CharacterGameplayRequestBus.Event.SetGravityMultiplier(self.entityId, 0.0) end)
    connectAxis(self, "MoveRight", "moveX", 1.0)
    connectAxis(self, "MoveLeft", "moveX", -1.0)
    connectAxis(self, "MoveForward", "moveY", 1.0)
    connectAxis(self, "MoveBackward", "moveY", -1.0)
    connectAxis(self, "LookRight", "lookX", 1.0)
    connectAxis(self, "LookLeft", "lookX", -1.0)
    connectAxis(self, "LookUp", "lookY", 1.0)
    connectAxis(self, "LookDown", "lookY", -1.0)
    local function listen(name, callback)
        local listener = { OnEventBegin = function(value) callback(value) end }
        table.insert(self.gameplayHandlers,
            GameplayNotificationBus.Connect(listener, GameplayNotificationId(self.entityId, name)))
    end
    listen("EC_ACTION_TOUCH_MOVE", function(value)
        if value then self.touchMoveX, self.touchMoveY = value.x or 0.0, value.y or 0.0 end
    end)
    listen("EC_ACTION_TOUCH_LOOK", function(value)
        if value then
            self.touchLookX = self.touchLookX + (value.x or 0.0)
            self.touchLookY = self.touchLookY + (value.y or 0.0)
        end
    end)
    listen("Jump", function(value)
        if value == true or value == 1 then self.jumpRequested = true end
    end)
    local jumpCallbacks = { OnPressed = function() self.jumpRequested = true end }
    self.jumpHandler = InputEventNotificationBus.Connect(jumpCallbacks, InputEventNotificationId("Jump"))
    self.tickHandler = TickBus.Connect(self)
end
function ECPlayerController:OnTick(deltaTime, timePoint)
    if deltaTime <= 0.0 then return end
    local yaw = (-self.lookX * deltaTime * self.Properties.LookSensitivity)
        - (self.touchLookX * self.Properties.TouchLookScale * self.Properties.LookSensitivity)
    if math.abs(yaw) > 0.00001 then TransformBus.Event.RotateAroundLocalZ(self.entityId, yaw) end
    local maxPitch = Math.DegToRad(self.Properties.MaxPitchDegrees)
    local requestedPitch = self.pitchRadians
        + (self.lookY * deltaTime * self.Properties.LookSensitivity)
        + (self.touchLookY * self.Properties.TouchLookScale * self.Properties.LookSensitivity)
    local clampedPitch = math.max(-maxPitch, math.min(maxPitch, requestedPitch))
    local pitchDelta = clampedPitch - self.pitchRadians
    self.pitchRadians = clampedPitch
    if self.Properties.CameraEntity:IsValid() and math.abs(pitchDelta) > 0.00001 then
        TransformBus.Event.RotateAroundLocalX(self.Properties.CameraEntity, pitchDelta)
    end
    self.lookX, self.lookY, self.touchLookX, self.touchLookY = 0.0, 0.0, 0.0, 0.0
    local x, y = self.moveX + self.touchMoveX, self.moveY + self.touchMoveY
    local basis = TransformBus.Event.GetWorldTM(self.entityId)
    local direction = (basis:GetBasisY() * y) + (basis:GetBasisX() * x)
    if direction:GetLength() > 1.0 then direction = direction:GetNormalized() end
    local grounded = false
    local groundQueryOk, groundResult = pcall(function()
        return CharacterGameplayRequestBus.Event.IsOnGround(self.entityId)
    end)
    if groundQueryOk then grounded = groundResult end
    if self.jumpRequested and grounded then self.verticalSpeed = self.Properties.JumpSpeed end
    self.jumpRequested = false
    if grounded and self.verticalSpeed < 0.0 then self.verticalSpeed = 0.0 end
    self.verticalSpeed = self.verticalSpeed - self.Properties.Gravity * deltaTime
    CharacterRequestBus.Event.AddVelocityForTick(self.entityId, Vector3(
        direction.x * self.Properties.MoveSpeed,
        direction.y * self.Properties.MoveSpeed,
        self.verticalSpeed))
end
function ECPlayerController:OnDeactivate()
    if self.tickHandler then self.tickHandler:Disconnect() self.tickHandler = nil end
    if self.jumpHandler then self.jumpHandler:Disconnect() self.jumpHandler = nil end
    for _, handler in ipairs(self.inputHandlers or {}) do handler:Disconnect() end
    for _, handler in ipairs(self.gameplayHandlers or {}) do handler:Disconnect() end
    self.inputHandlers, self.gameplayHandlers = {}, {}
end
return ECPlayerController
