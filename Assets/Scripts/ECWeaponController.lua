-- EC ACTION - weapon state machine.
-- Attach to the player/weapon entity with an Input component.
-- This implements fire cadence, magazine, reserve ammo and aim state.
-- Actual projectile spawning, hit detection, damage and animations require
-- weapon/projectile entities in the O3DE level and are not faked here.
local ECWeaponController = {
    Properties = {
        MagazineSize = { default = 30, description = "Rounds per magazine" },
        ReserveAmmo = { default = 120, description = "Spare rounds" },
        FireRate = { default = 10.0, description = "Rounds per second" },
        ReloadSeconds = { default = 1.8, description = "Reload duration" },
        Automatic = { default = true, description = "Hold fire for automatic shots" }
    }
}

function ECWeaponController:OnActivate()
    self.magazine = self.Properties.MagazineSize
    self.reserve = self.Properties.ReserveAmmo
    self.fireHeld = false
    self.aiming = false
    self.reloading = false
    self.reloadTimer = 0.0
    self.shotTimer = 0.0
    self.shotsFired = 0
    self.handlers = {}

    local fire = {
        OnPressed = function()
            self.fireHeld = true
            self:TryFire()
        end,
        OnHeld = function() self.fireHeld = true end,
        OnReleased = function() self.fireHeld = false end
    }
    local aim = {
        OnPressed = function() self.aiming = true end,
        OnReleased = function() self.aiming = false end
    }
    local reload = {
        OnPressed = function() self:BeginReload() end
    }

    table.insert(self.handlers, InputEventNotificationBus.Connect(fire, InputEventNotificationId("Fire")))
    table.insert(self.handlers, InputEventNotificationBus.Connect(aim, InputEventNotificationId("Aim")))
    table.insert(self.handlers, InputEventNotificationBus.Connect(reload, InputEventNotificationId("Reload")))
    self.tickHandler = TickBus.Connect(self)
end

function ECWeaponController:TryFire()
    if self.reloading or self.magazine <= 0 or self.shotTimer > 0.0 then return end
    self.magazine = self.magazine - 1
    self.shotsFired = self.shotsFired + 1
    self.shotTimer = 1.0 / math.max(0.1, self.Properties.FireRate)
    -- TODO(level integration): spawn muzzle flash/projectile and apply raycast damage.
end

function ECWeaponController:BeginReload()
    if self.reloading or self.magazine >= self.Properties.MagazineSize or self.reserve <= 0 then return end
    self.reloading = true
    self.reloadTimer = self.Properties.ReloadSeconds
    self.fireHeld = false
end

function ECWeaponController:OnTick(deltaTime, timePoint)
    if self.shotTimer > 0.0 then
        self.shotTimer = math.max(0.0, self.shotTimer - deltaTime)
    end

    if self.reloading then
        self.reloadTimer = self.reloadTimer - deltaTime
        if self.reloadTimer <= 0.0 then
            local needed = self.Properties.MagazineSize - self.magazine
            local loaded = math.min(needed, self.reserve)
            self.magazine = self.magazine + loaded
            self.reserve = self.reserve - loaded
            self.reloading = false
        end
    elseif self.fireHeld and self.Properties.Automatic then
        self:TryFire()
    end
end

function ECWeaponController:OnDeactivate()
    if self.tickHandler then self.tickHandler:Disconnect() self.tickHandler = nil end
    if self.handlers then
        for _, handler in ipairs(self.handlers) do handler:Disconnect() end
        self.handlers = {}
    end
end

return ECWeaponController
