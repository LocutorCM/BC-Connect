-- EC ACTION - survival wave state machine.
-- A prefab spawner must listen for EC_ACTION_SPAWN_WAVE and create enemy prefabs.
local ECWaveDirector = {
    Properties = {
        FirstWaveCount = { default = 5 },
        AdditionalEnemiesPerWave = { default = 3 },
        IntermissionSeconds = { default = 8.0 },
        StartDelaySeconds = { default = 3.0 }
    }
}
function ECWaveDirector:OnActivate()
    self.wave, self.remaining = 0, 0
    self.intermission, self.active = self.Properties.StartDelaySeconds, false
    local listener = { OnEventBegin = function() self:OnEnemyDefeated() end }
    self.defeatedHandler = GameplayNotificationBus.Connect(listener,
        GameplayNotificationId(self.entityId, "EC_ACTION_ENEMY_DEFEATED"))
    self.defeatedListener = listener
    self.tickHandler = TickBus.Connect(self)
end
function ECWaveDirector:BeginNextWave()
    self.wave = self.wave + 1
    self.remaining = self.Properties.FirstWaveCount + ((self.wave - 1) * self.Properties.AdditionalEnemiesPerWave)
    self.active = true
    GameplayNotificationBus.Event.OnEventBegin(self.entityId,
        GameplayNotificationId(self.entityId, "EC_ACTION_SPAWN_WAVE"), self.wave)
end
function ECWaveDirector:OnEnemyDefeated()
    if not self.active then return end
    self.remaining = math.max(0, self.remaining - 1)
    if self.remaining == 0 then
        self.active = false
        self.intermission = self.Properties.IntermissionSeconds
    end
end
function ECWaveDirector:OnTick(deltaTime, timePoint)
    if self.active then return end
    self.intermission = self.intermission - deltaTime
    if self.intermission <= 0.0 then self:BeginNextWave() end
end
function ECWaveDirector:OnDeactivate()
    if self.tickHandler then self.tickHandler:Disconnect() self.tickHandler = nil end
    if self.defeatedHandler then self.defeatedHandler:Disconnect() self.defeatedHandler = nil end
end
return ECWaveDirector
