-- EC ACTION - preplaced-wave enemy brain: health, pursuit and attacks.
-- The level creates a pool of enemies; the wave director activates a subset each wave.
local ECEnemyBrain = {
    Properties = {
        TargetEntity = { default = EntityId() },
        WaveDirectorEntity = { default = EntityId() },
        MaxHealth = { default = 100.0 },
        MoveSpeed = { default = 1.8 },
        AttackRange = { default = 1.6 },
        AttackDamage = { default = 8.0 },
        AttackInterval = { default = 1.2 },
        StopDistance = { default = 1.25 }
    }
}
function ECEnemyBrain:OnActivate()
    self.active, self.isDead = false, false
    self.health = self.Properties.MaxHealth
    self.attackTimer = 0.0
    self.currentWave = 1
    self.spawnPosition = TransformBus.Event.GetWorldTranslation(self.entityId)
    pcall(function() TransformBus.Event.SetLocalUniformScale(self.entityId, 0.001) end)
    self.handlers = {}
    local function listen(name, callback)
        local listener = { OnEventBegin = function(value) callback(value) end }
        table.insert(self.handlers, GameplayNotificationBus.Connect(listener, GameplayNotificationId(self.entityId, name)))
    end
    listen("EC_ACTION_ENEMY_ACTIVATE", function(wave)
        self.active, self.isDead = true, false
        self.currentWave = wave or 1
        self.health = self.Properties.MaxHealth + math.max(0, self.currentWave - 1) * 12.0
        self.attackTimer = 0.0
        TransformBus.Event.SetWorldTranslation(self.entityId, self.spawnPosition)
        pcall(function() TransformBus.Event.SetLocalUniformScale(self.entityId, 1.0) end)
    end)
    listen("EC_ACTION_ENEMY_DEACTIVATE", function()
        self.active = false
    end)
    listen("EC_ACTION_APPLY_DAMAGE", function(amount)
        self:ApplyDamage(amount or 0.0)
    end)
    self.tickHandler = TickBus.Connect(self)
end
function ECEnemyBrain:ApplyDamage(amount)
    if not self.active or self.isDead or amount <= 0.0 then return end
    self.health = math.max(0.0, self.health - amount)
    GameplayNotificationBus.Event.OnEventBegin(self.entityId,
        GameplayNotificationId(self.entityId, "EC_ACTION_ENEMY_HEALTH_CHANGED"), self.health)
    if self.health <= 0.0 then
        self.isDead, self.active = true, false
        pcall(function() TransformBus.Event.SetLocalUniformScale(self.entityId, 0.001) end)
        if self.Properties.WaveDirectorEntity:IsValid() then
            GameplayNotificationBus.Event.OnEventBegin(self.Properties.WaveDirectorEntity,
                GameplayNotificationId(self.Properties.WaveDirectorEntity, "EC_ACTION_ENEMY_DEFEATED"), self.entityId)
        end
        GameplayNotificationBus.Event.OnEventBegin(self.entityId,
            GameplayNotificationId(self.entityId, "EC_ACTION_ENEMY_DIED"), true)
    end
end
function ECEnemyBrain:OnTick(deltaTime, timePoint)
    if not self.active or self.isDead or not self.Properties.TargetEntity:IsValid() or deltaTime <= 0.0 then return end
    local enemyPos = TransformBus.Event.GetWorldTranslation(self.entityId)
    local playerPos = TransformBus.Event.GetWorldTranslation(self.Properties.TargetEntity)
    local delta = playerPos - enemyPos
    local distance = delta:GetLength()
    if distance <= 0.0001 then return end
    self.attackTimer = math.max(0.0, self.attackTimer - deltaTime)
    if distance > self.Properties.StopDistance then
        local step = math.min(distance - self.Properties.StopDistance, self.Properties.MoveSpeed * deltaTime)
        TransformBus.Event.SetWorldTranslation(self.entityId, enemyPos + delta:GetNormalized() * step)
    end
    if distance <= self.Properties.AttackRange and self.attackTimer <= 0.0 then
        GameplayNotificationBus.Event.OnEventBegin(self.Properties.TargetEntity,
            GameplayNotificationId(self.Properties.TargetEntity, "EC_ACTION_PLAYER_DAMAGED"),
            self.Properties.AttackDamage + math.max(0, (self.currentWave or 1) - 1) * 0.5)
        self.attackTimer = self.Properties.AttackInterval
    end
end
function ECEnemyBrain:OnDeactivate()
    if self.tickHandler then self.tickHandler:Disconnect(); self.tickHandler = nil end
    for _, handler in ipairs(self.handlers or {}) do handler:Disconnect() end
    self.handlers = {}
end
return ECEnemyBrain
