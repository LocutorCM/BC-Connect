-- EC ACTION - lightweight enemy pursuit/attack controller.
-- Attach to an enemy entity with Transform and ECEnemyHealth components.
-- Set TargetEntity to the player. Collision/navigation are level responsibilities.
local ECEnemyAI = {
    Properties = {
        TargetEntity = { default = EntityId() },
        MoveSpeed = { default = 1.8 },
        AttackRange = { default = 1.6 },
        AttackDamage = { default = 8.0 },
        AttackInterval = { default = 1.2 },
        StopDistance = { default = 1.25 }
    }
}
function ECEnemyAI:OnActivate()
    self.attackTimer = 0.0
    self.tickHandler = TickBus.Connect(self)
end
function ECEnemyAI:OnTick(deltaTime, timePoint)
    if not self.Properties.TargetEntity:IsValid() or deltaTime <= 0.0 then return end
    local enemyPos = TransformBus.Event.GetWorldTranslation(self.entityId)
    local playerPos = TransformBus.Event.GetWorldTranslation(self.Properties.TargetEntity)
    local delta = playerPos - enemyPos
    local distance = delta:GetLength()
    if distance <= 0.0001 then return end
    self.attackTimer = math.max(0.0, self.attackTimer - deltaTime)
    if distance > self.Properties.StopDistance then
        local step = math.min(distance - self.Properties.StopDistance, self.Properties.MoveSpeed * deltaTime)
        local nextPos = enemyPos + delta:GetNormalized() * step
        TransformBus.Event.SetWorldTranslation(self.entityId, nextPos)
    end
    if distance <= self.Properties.AttackRange and self.attackTimer <= 0.0 then
        GameplayNotificationBus.Event.OnEventBegin(
            self.Properties.TargetEntity,
            GameplayNotificationId(self.Properties.TargetEntity, "EC_ACTION_PLAYER_DAMAGED"),
            self.Properties.AttackDamage)
        self.attackTimer = self.Properties.AttackInterval
    end
end
function ECEnemyAI:OnDeactivate()
    if self.tickHandler then self.tickHandler:Disconnect() self.tickHandler = nil end
end
return ECEnemyAI
