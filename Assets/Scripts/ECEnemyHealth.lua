-- EC ACTION - enemy health; optionally notify wave manager when killed.
local ECEnemyHealth = {
    Properties = {
        MaxHealth = { default = 100.0 },
        WaveDirectorEntity = { default = EntityId() }
    }
}
function ECEnemyHealth:OnActivate()
    self.health, self.isDead = self.Properties.MaxHealth, false
end
function ECEnemyHealth:ApplyDamage(amount)
    if self.isDead or amount <= 0.0 then return end
    self.health = math.max(0.0, self.health - amount)
    if self.health <= 0.0 then
        self.isDead = true
        if self.Properties.WaveDirectorEntity:IsValid() then
            GameplayNotificationBus.Event.OnEventBegin(
                self.Properties.WaveDirectorEntity,
                GameplayNotificationId(self.Properties.WaveDirectorEntity, "EC_ACTION_ENEMY_DEFEATED"),
                self.entityId)
        end
    end
end
return ECEnemyHealth
