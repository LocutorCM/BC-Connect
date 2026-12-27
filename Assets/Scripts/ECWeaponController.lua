-- EC ACTION - hitscan weapon using O3DE PhysX scene queries.
local ECWeaponController = {
    Properties = {
        CameraEntity = { default = EntityId() }, MagazineSize = { default = 30 },
        ReserveAmmo = { default = 120 }, FireRate = { default = 10.0 },
        ReloadSeconds = { default = 1.8 }, Range = { default = 120.0 },
        Damage = { default = 34.0 }, Automatic = { default = true }
    }
}
function ECWeaponController:OnActivate()
    self.magazine, self.reserve = self.Properties.MagazineSize, self.Properties.ReserveAmmo
    self.fireHeld, self.aiming, self.reloading = false, false, false
    self.reloadTimer, self.shotTimer, self.shotsFired = 0.0, 0.0, 0
    self.handlers, self.gameplayHandlers = {}, {}
    local fire = { OnPressed = function() self.fireHeld = true; self:TryFire() end,
        OnHeld = function() self.fireHeld = true end, OnReleased = function() self.fireHeld = false end }
    local aim = { OnPressed = function() self.aiming = true end, OnReleased = function() self.aiming = false end }
    local reload = { OnPressed = function() self:BeginReload() end }
    table.insert(self.handlers, InputEventNotificationBus.Connect(fire, InputEventNotificationId("Fire")))
    table.insert(self.handlers, InputEventNotificationBus.Connect(aim, InputEventNotificationId("Aim")))
    table.insert(self.handlers, InputEventNotificationBus.Connect(reload, InputEventNotificationId("Reload")))
    local function listen(name, callback)
        local listener = { OnEventBegin = function(value) callback(value) end }
        table.insert(self.gameplayHandlers, GameplayNotificationBus.Connect(listener, GameplayNotificationId(self.entityId, name)))
    end
    listen("Fire", function(value) self.fireHeld = value == true or value == 1; if self.fireHeld then self:TryFire() end end)
    listen("Aim", function(value) self.aiming = value == true or value == 1 end)
    listen("Reload", function(value) if value == true or value == 1 then self:BeginReload() end end)
    self.tickHandler = TickBus.Connect(self)
end
function ECWeaponController:RaycastShot()
    if not self.Properties.CameraEntity:IsValid() then return end
    local ok, err = pcall(function()
        local physicsSystem = GetPhysicsSystem()
        local sceneHandle = physicsSystem:GetSceneHandle(DefaultPhysicsSceneName)
        local scene = physicsSystem:GetScene(sceneHandle)
        local request = RayCastRequest()
        request.Start = TransformBus.Event.GetWorldTranslation(self.Properties.CameraEntity)
        request.Direction = TransformBus.Event.GetWorldTM(self.Properties.CameraEntity):GetBasisY():GetNormalized()
        request.Distance = self.Properties.Range
        request.ReportMultipleHits = false
        local hits = scene:QueryScene(request)
        if hits and hits.HitArray:Size() > 0 then
            local hit = hits.HitArray:Get(0)
            local target = hit.EntityId
            if target and target:IsValid() then
                GameplayNotificationBus.Event.OnEventBegin(target, GameplayNotificationId(target, "EC_ACTION_APPLY_DAMAGE"), self.Properties.Damage)
                GameplayNotificationBus.Event.OnEventBegin(self.entityId, GameplayNotificationId(self.entityId, "EC_ACTION_WEAPON_HIT"), hit.Position)
            end
        end
    end)
    if not ok then Debug.Log("[EC ACTION] PhysX raycast unavailable: " .. tostring(err)) end
end
function ECWeaponController:TryFire()
    if self.reloading or self.magazine <= 0 or self.shotTimer > 0.0 then return end
    self.magazine = self.magazine - 1
    self.shotsFired = self.shotsFired + 1
    self.shotTimer = 1.0 / math.max(0.1, self.Properties.FireRate)
    self:RaycastShot()
    GameplayNotificationBus.Event.OnEventBegin(self.entityId, GameplayNotificationId(self.entityId, "EC_ACTION_AMMO_CHANGED"), Vector2(self.magazine, self.reserve))
end
function ECWeaponController:BeginReload()
    if self.reloading or self.magazine >= self.Properties.MagazineSize or self.reserve <= 0 then return end
    self.reloading, self.reloadTimer, self.fireHeld = true, self.Properties.ReloadSeconds, false
end
function ECWeaponController:OnTick(deltaTime, timePoint)
    self.shotTimer = math.max(0.0, self.shotTimer - deltaTime)
    if self.reloading then
        self.reloadTimer = self.reloadTimer - deltaTime
        if self.reloadTimer <= 0.0 then
            local loaded = math.min(self.Properties.MagazineSize - self.magazine, self.reserve)
            self.magazine, self.reserve, self.reloading = self.magazine + loaded, self.reserve - loaded, false
            GameplayNotificationBus.Event.OnEventBegin(self.entityId, GameplayNotificationId(self.entityId, "EC_ACTION_AMMO_CHANGED"), Vector2(self.magazine, self.reserve))
        end
    elseif self.fireHeld and self.Properties.Automatic then self:TryFire() end
end
function ECWeaponController:OnDeactivate()
    if self.tickHandler then self.tickHandler:Disconnect(); self.tickHandler = nil end
    for _, handler in ipairs(self.handlers or {}) do handler:Disconnect() end
    for _, handler in ipairs(self.gameplayHandlers or {}) do handler:Disconnect() end
    self.handlers, self.gameplayHandlers = {}, {}
end
return ECWeaponController
