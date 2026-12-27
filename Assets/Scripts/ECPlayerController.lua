-- EC ACTION - O3DE Lua first-person controller.
-- Required on the same entity: Input component and PhysX Character Controller.
-- Required child: Camera entity assigned to CameraEntity.
local ECPlayerController = {
    Properties = {
        CameraEntity = { default = EntityId(), description = "Child camera entity" },
        MoveSpeed = { default = 4.5, description = "Horizontal speed in metres per second" },
        Gravity = { default = 18.0, description = "Downward acceleration" },
        JumpSpeed = { default = 6.0, description = "Jump velocity" },
        LookSensitivity = { default = 1.8, description = "Look sensitivity" },
        MaxPitchDegrees = { default = 82.0, description = "Vertical camera clamp" }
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
    self.inputHandlers = {}
    self.moveX, self.moveY = 0.0, 0.0
    self.lookX, self.lookY = 0.0, 0.0
    self.verticalSpeed = 0.0
    self.pitchRadians = 0.0

    connectAxis(self, "MoveRight", "moveX", 1.0)
    connectAxis(self, "MoveLeft", "moveX", -1.0)
    connectAxis(self, "MoveForward", "moveY", 1.0)
    connectAxis(self, "MoveBackward", "moveY", -1.0)
    connectAxis(self, "LookRight", "lookX", 1.0)
    connectAxis(self, "LookLeft", "lookX", -1.0)
    connectAxis(self, "LookUp", "lookY", 1.0)
    connectAxis(self, "LookDown", "lookY", -1.0)

    self.jumpCallbacks = {
        OnPressed = function()
            -- The character controller resolves floor and obstacle collision.
            -- Grounded-state gating must be wired to the selected O3DE version's
            -- exposed CharacterController request API in the assembled scene.
            self.verticalSpeed = self.Properties.JumpSpeed
        end
    }
    self.jumpHandler = InputEventNotificationBus.Connect(
        self.jumpCallbacks, InputEventNotificationId("Jump"))
    self.tickHandler = TickBus.Connect(self)
end

function ECPlayerController:OnTick(deltaTime, timePoint)
    if deltaTime <= 0.0 then return end

    local yaw = -self.lookX * self.Properties.LookSensitivity * deltaTime
    if math.abs(yaw) > 0.00001 then
        TransformBus.Event.RotateAroundLocalZ(self.entityId, yaw)
    end

    local maxPitch = Math.DegToRad(self.Properties.MaxPitchDegrees)
    local requestedPitch = self.pitchRadians
        + self.lookY * self.Properties.LookSensitivity * deltaTime
    local clampedPitch = math.max(-maxPitch, math.min(maxPitch, requestedPitch))
    local pitchDelta = clampedPitch - self.pitchRadians
    self.pitchRadians = clampedPitch
    if self.Properties.CameraEntity:IsValid() and math.abs(pitchDelta) > 0.00001 then
        TransformBus.Event.RotateAroundLocalX(self.Properties.CameraEntity, pitchDelta)
    end

    local worldTM = TransformBus.Event.GetWorldTM(self.entityId)
    local forward = worldTM:GetBasisY()
    local right = worldTM:GetBasisX()
    local direction = (forward * self.moveY) + (right * self.moveX)
    if direction:GetLength() > 1.0 then
        direction = direction:GetNormalized()
    end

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
