-- EC ACTION - player health and game-over state.
local ECPlayerHealth = { Properties = { MaxHealth = { default = 100.0 } } }
function ECPlayerHealth:OnActivate()
    self.health, self.isDead = self.Properties.MaxHealth, false
    local listener = { OnEventBegin = function(_, amount) self:ApplyDamage(amount or 0.0) end }
    self.damageHandler = GameplayNotificationBus.Connect(listener,
        GameplayNotificationId(self.entityId, "EC_ACTION_PLAYER_DAMAGED"))
    self.damageListener = listener
end
function ECPlayerHealth:ApplyDamage(amount)
    if self.isDead or amount <= 0.0 then return end
    self.health = math.max(0.0, self.health - amount)
    if self.health <= 0.0 then
        self.isDead = true
        GameplayNotificationBus.Event.OnEventBegin(self.entityId,
            GameplayNotificationId(self.entityId, "EC_ACTION_PLAYER_DEFEATED"), true)
    end
end
function ECPlayerHealth:OnDeactivate()
    if self.damageHandler then self.damageHandler:Disconnect() self.damageHandler = nil end
end
return ECPlayerHealth
