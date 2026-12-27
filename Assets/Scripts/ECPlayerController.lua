-- EC ACTION - first-person controller (O3DE Lua Script component)
-- Attach to the player root. Add Input component + PhysX Character Controller.
-- Add a Camera child and assign it to CameraEntity.
local ECPlayerController = {
    Properties = {
        CameraEntity = { default = EntityId(), description = "Child camera entity" },
        MoveSpeed = { default = 4.5, description = "Horizontal movement speed (m/s)" },
        Gravity = { default = 18.0, description = "Gravity acceleration (m/s^2)" },
        JumpSpeed = { default = 6.0, description = "Jump impulse (m/s)" },
        LookSensitivity = { default = 1.8, description = "Look sensitivity" },
        MaxPitch = { default = 82.0, description = "Maximum camera pitch in degrees" }
    }
}

local function bindAxis(self, eventName, field, scale)
    local callbacks = {}
    callbacks.OnPressed = function(_, value) self[field] = (value or 1.0) * scale end
    callbacks.OnHeld = function(_, value) self[field] = (value or 0.0) * scale end
    callbacks.OnReleased = function() self[field] = 0.0 end
    local handler = InputEventNotificationBus.Connect(callbacks, InputEventNotificationId(eventName))
    table.insert(self.inputHandlers, handler)
end

function ECPlayerController:OnActivate()
    self.inputHandlers = {}
    self.moveX, self.moveY = 0.0, 0.0
    self.lookX, self.lookY = 0.0, 0.0
    self.verticalSpeed = 0.0
    self.pitch = 0.0
    bindAxis(self, "MoveRight", "moveX", 1.0)
    bindAxis(self, "MoveLeft", "moveX", -1.0)
    bindAxis(self, "MoveForward", "moveY", 1.0)
    bindAxis(self, "MoveBackward", "moveY", -1.0)
    bindAxis(self, "LookRight", "lookX", 1.0)
    bindAxis(self, "LookLeft", "lookX", -1.0)
    bindAxis(self, "LookUp", "lookY", 1.0)
    bindAxis(self, "LookDown", "lookY", -1.0)

    self.jumpCallbacks = {
        OnPressed = function()
            self.verticalSpeed = self.Properties.JumpSpeed
        end
    }
    self.jumpHandler = InputEventNotificationBus.Connect(
        self.jumpCallbacks, InputEventNotificationId("Jump"))
    self.tickHandler = TickBus.Connect(self)
end

function ECPlayerController:OnTick(deltaTime, timePoint)
    if deltaTime <= 0.0 then return end

    -- Rotate the player body horizontally and the child camera vertically.
    local yaw = -self.lookX * self.Properties.LookSensitivity * deltaTime
    if math.abs(yaw) > 0.00001 then
        TransformBus.Event.RotateAroundLocalZ(self.entityId, yaw)
    end

    self.pitch = math.max(-self.Properties.MaxPitch,
        math.min(self.Properties.MaxPitch,
            self.pitch + self.lookY * self.Properties.LookSensitivity * 55.0 * deltaTime))
    if self.Properties.CameraEntity:IsValid() then
        local currentPitch = TransformBus.Event.GetLocalRotation(self.Properties.CameraEntity)
        -- Camera pitch is applied incrementally to avoid replacing its yaw.
        local pitchDelta = self.lookY * self.Properties.LookSensitivity * deltaTime
        if math.abs(pitchDelta) > 0.00001 then
            TransformBus.Event.RotateAroundLocalX(self.Properties.CameraEntity, pitchDelta)
        end
    end

    local transform = TransformBus.Event.GetWorldTM(self.entityId)
    local forward = transform:GetBasisY()
    local right = transform:GetBasisX()
    local direction = (forward * self.moveY) + (right * self.moveX)
    if direction:GetLength() > 1.0 then direction = direction:GetNormalized() end

    -- PhysX Character Controller handles collision; this bus adds velocity for this tick.
    self.verticalSpeed = self.verticalSpeed - self.Properties.Gravity * deltaTime
    local velocity = Vector3(
        direction.x * self.Properties.MoveSpeed,
        direction.y * self.Properties.MoveSpeed,
        self.verticalSpeed)
    CharacterRequestBus.Event.AddVelocityForTick(self.entityId, velocity)
end

function ECPlayerController:OnDeactivate()
    if self.tickHandler then self.tickHandler:Disconnect() self.tickHandler = nil end
    if self.jumpHandler then self.jumpHandler:Disconnect() self.jumpHandler = nil end
    if self.inputHandlers then
        for _, handler in ipairs(self.inputHandlers) do handler:Disconnect() end
        self.inputHandlers = {}
    end
end

return ECPlayerController
