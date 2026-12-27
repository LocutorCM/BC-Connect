-- EC ACTION - enemy health and damage receiver.
local ECEnemyHealth = { Properties = { MaxHealth = { default = 100.0 }, WaveDirectorEntity = { default = EntityId() } } }
function ECEnemyHealth:OnActivate()
    self.health, self.isDead = self.Properties.MaxHealth, false
    local listener = { OnEventBegin = function(amount) self:ApplyDamage(amount or 0.0) end }
    self.damageHandler = GameplayNotificationBus.Connect(listener, GameplayNotificationId(self.entityId, "EC_ACTION_APPLY_DAMAGE"))
    self.damageListener = listener
end
function ECEnemyHealth:ApplyDamage(amount)
    if self.isDead or amount <= 0.0 then return end
    self.health = math.max(0.0, self.health - amount)
    GameplayNotificationBus.Event.OnEventBegin(self.entityId, GameplayNotificationId(self.entityId, "EC_ACTION_ENEMY_HEALTH_CHANGED"), self.health)
    if self.health <= 0.0 then
        self.isDead = true
        if self.Properties.WaveDirectorEntity:IsValid() then
            GameplayNotificationBus.Event.OnEventBegin(self.Properties.WaveDirectorEntity,
                GameplayNotificationId(self.Properties.WaveDirectorEntity, "EC_ACTION_ENEMY_DEFEATED"), self.entityId)
        end
        GameplayNotificationBus.Event.OnEventBegin(self.entityId, GameplayNotificationId(self.entityId, "EC_ACTION_ENEMY_DIED"), true)
    end
end
function ECEnemyHealth:OnDeactivate()
    if self.damageHandler then self.damageHandler:Disconnect(); self.damageHandler = nil end
end
return ECEnemyHealth
