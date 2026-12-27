-- EC ACTION - survival wave state machine.
-- This component tracks wave progression and emits gameplay notifications.
-- A level-side spawner must listen for EC_ACTION_SPAWN_WAVE and instantiate
-- configured enemy prefabs; no fake enemies are created by this script.
local ECWaveDirector = {
    Properties = {
        FirstWaveCount = { default = 5, description = "Enemies in wave one" },
        AdditionalEnemiesPerWave = { default = 3, description = "Extra enemies each wave" },
        IntermissionSeconds = { default = 8.0, description = "Break between waves" },
        StartDelaySeconds = { default = 3.0, description = "Countdown before wave one" }
    }
}

function ECWaveDirector:OnActivate()
    self.wave = 0
    self.remaining = 0
    self.intermission = self.Properties.StartDelaySeconds
    self.active = false
    local defeatedListener = { OnEventBegin = function(value) self:OnEnemyDefeated(value) end }
    self.defeatedHandler = GameplayNotificationBus.Connect(defeatedListener,
        GameplayNotificationId(self.entityId, "EC_ACTION_ENEMY_DEFEATED"))
    self.defeatedListener = defeatedListener
    self.tickHandler = TickBus.Connect(self)
end

function ECWaveDirector:BeginNextWave()
    self.wave = self.wave + 1
    self.remaining = self.Properties.FirstWaveCount
        + ((self.wave - 1) * self.Properties.AdditionalEnemiesPerWave)
    self.active = true
    -- Notification contract for the level's prefab spawner.
    GameplayNotificationBus.Event.OnEventBegin(
        self.entityId,
        GameplayNotificationId(self.entityId, "EC_ACTION_SPAWN_WAVE"),
        self.wave)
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
    if self.remaining == 0 then
        self.intermission = self.intermission - deltaTime
        if self.intermission <= 0.0 then
            self:BeginNextWave()
        end
    end
end

function ECWaveDirector:OnDeactivate()
    if self.tickHandler then self.tickHandler:Disconnect() self.tickHandler = nil end
    if self.defeatedHandler then self.defeatedHandler:Disconnect() self.defeatedHandler = nil end
end

return ECWaveDirector
