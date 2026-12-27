-- EC ACTION - wave director using a preplaced enemy pool.
-- Assign EnemyEntities in the Editor to the enemy entities in the level.
local ECWaveDirector = {
    Properties = {
        FirstWaveCount = { default = 5 },
        AdditionalEnemiesPerWave = { default = 3 },
        IntermissionSeconds = { default = 8.0 },
        StartDelaySeconds = { default = 3.0 },
        EnemyEntities = { default = {} }
    }
}
function ECWaveDirector:OnActivate()
    self.wave, self.remaining = 0, 0
    self.intermission, self.active = self.Properties.StartDelaySeconds, false
    local defeatedListener = { OnEventBegin = function(enemyEntity) self:OnEnemyDefeated(enemyEntity) end }
    self.defeatedHandler = GameplayNotificationBus.Connect(defeatedListener,
        GameplayNotificationId(self.entityId, "EC_ACTION_ENEMY_DEFEATED"))
    self.defeatedListener = defeatedListener
    self.tickHandler = TickBus.Connect(self)
end
function ECWaveDirector:BeginNextWave()
    self.wave = self.wave + 1
    local requested = self.Properties.FirstWaveCount + ((self.wave - 1) * self.Properties.AdditionalEnemiesPerWave)
    local available = #self.Properties.EnemyEntities
    local count = math.min(requested, available)
    self.remaining, self.active = count, count > 0
    GameplayNotificationBus.Event.OnEventBegin(self.entityId,
        GameplayNotificationId(self.entityId, "EC_ACTION_WAVE_STARTED"), self.wave)
    for i = 1, count do
        local enemy = self.Properties.EnemyEntities[i]
        if enemy and enemy:IsValid() then
            GameplayNotificationBus.Event.OnEventBegin(enemy,
                GameplayNotificationId(enemy, "EC_ACTION_ENEMY_ACTIVATE"), self.wave)
        end
    end
    if count == 0 then self.intermission = self.Properties.IntermissionSeconds end
end
function ECWaveDirector:OnEnemyDefeated(enemyEntity)
    if not self.active then return end
    self.remaining = math.max(0, self.remaining - 1)
    if self.remaining == 0 then
        self.active = false
        self.intermission = self.Properties.IntermissionSeconds
        GameplayNotificationBus.Event.OnEventBegin(self.entityId,
            GameplayNotificationId(self.entityId, "EC_ACTION_WAVE_CLEARED"), self.wave)
    end
end
function ECWaveDirector:OnTick(deltaTime, timePoint)
    if self.active then return end
    self.intermission = self.intermission - deltaTime
    if self.intermission <= 0.0 then self:BeginNextWave() end
end
function ECWaveDirector:OnDeactivate()
    if self.tickHandler then self.tickHandler:Disconnect(); self.tickHandler = nil end
    if self.defeatedHandler then self.defeatedHandler:Disconnect(); self.defeatedHandler = nil end
end
return ECWaveDirector
