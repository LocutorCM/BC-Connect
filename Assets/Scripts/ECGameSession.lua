-- EC ACTION - session state coordinator.
-- UI can listen for EC_ACTION_SESSION_STATE and EC_ACTION_PAUSE_CHANGED.
local ECGameSession = {
    Properties = {
        WaveDirectorEntity = { default = EntityId() },
        PlayerEntity = { default = EntityId() }
    }
}
function ECGameSession:OnActivate()
    self.paused = false
    self.ended = false
    self.handlers = {}
    local defeatedId = GameplayNotificationId(self.Properties.PlayerEntity, "EC_ACTION_PLAYER_DEFEATED")
    self.defeatedHandler = GameplayNotificationBus.Connect(self, defeatedId)
end
function ECGameSession:OnEventBegin(value)
    self.ended = true
    GameplayNotificationBus.Event.OnEventBegin(
        self.entityId,
        GameplayNotificationId(self.entityId, "EC_ACTION_SESSION_STATE"),
        "GAME_OVER")
end
function ECGameSession:SetPaused(paused)
    if self.ended then return end
    self.paused = paused and true or false
    GameplayNotificationBus.Event.OnEventBegin(
        self.entityId,
        GameplayNotificationId(self.entityId, "EC_ACTION_PAUSE_CHANGED"),
        self.paused)
end
function ECGameSession:OnDeactivate()
    if self.defeatedHandler then self.defeatedHandler:Disconnect() self.defeatedHandler = nil end
end
return ECGameSession
