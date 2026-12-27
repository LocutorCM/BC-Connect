-- EC ACTION - enemy health state component.
-- The enemy prefab's damage receiver should call ApplyDamage(amount).
-- On death, the level-side enemy controller should notify the wave director.
local ECEnemyHealth = {
    Properties = {
        MaxHealth = { default = 100.0, description = "Enemy health points" }
    }
}

function ECEnemyHealth:OnActivate()
    self.health = self.Properties.MaxHealth
    self.isDead = false
end

function ECEnemyHealth:ApplyDamage(amount)
    if self.isDead or amount <= 0.0 then return end
    self.health = math.max(0.0, self.health - amount)
    if self.health <= 0.0 then
        self.isDead = true
        -- TODO(level integration): notify wave director and play death effects.
    end
end

return ECEnemyHealth
