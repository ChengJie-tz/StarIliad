local function CancelExitTask(self)
    if self._exit_task ~= nil then
        self._exit_task:Cancel()
        self._exit_task = nil
    end
end

local StarIliadCombatState = Class(function(self, inst)
    self.inst = inst

    self.on_enter_combat = nil
    self.on_exit_combat = nil
    self.exit_delay = 8

    self.in_combat = false
    self._last_target = nil
    self._exit_task = nil

    self._on_new_target = function(_, data)
        self:OnNewCombatTarget(data)
    end
    self._on_dropped_target = function(_, data)
        self:OnDroppedTarget(data)
    end
    -- self._on_death = function()
    --     self:OnDeath()
    -- end

    inst:ListenForEvent("newcombattarget", self._on_new_target)
    inst:ListenForEvent("droppedtarget", self._on_dropped_target)
    -- inst:ListenForEvent("death", self._on_death)
end)

function StarIliadCombatState:SetOnEnterCombat(fn)
    self.on_enter_combat = fn
end

function StarIliadCombatState:SetOnExitCombat(fn)
    self.on_exit_combat = fn
end

function StarIliadCombatState:SetExitDelay(delay)
    self.exit_delay = delay
end

function StarIliadCombatState:EnterCombat(target)
    CancelExitTask(self)

    self._last_target = target or self._last_target
    if self.in_combat then
        return
    end

    self.in_combat = true
    if self.on_enter_combat ~= nil then
        self.on_enter_combat(self.inst, target)
    end
end

function StarIliadCombatState:ExitCombat()
    CancelExitTask(self)
    if not self.in_combat then
        return
    end

    self.in_combat = false
    -- local last_target = target or self._last_target
    -- self._last_target = nil

    if self.on_exit_combat ~= nil then
        self.on_exit_combat(self.inst, self._last_target)
    end
end

function StarIliadCombatState:OnNewCombatTarget(data)
    local target = data ~= nil and data.target or nil
    self:EnterCombat(target)
end

function StarIliadCombatState:OnDroppedTarget(data)
    if not self.in_combat then
        return
    end

    -- local last_target = data ~= nil and data.target or self._last_target
    -- self._last_target = last_target

    CancelExitTask(self)
    self._exit_task = self.inst:DoTaskInTime(self.exit_delay, function()
        self._exit_task = nil
        -- self:ExitCombat(last_target)
        self:ExitCombat()
    end)
end

-- function StarIliadCombatState:OnDeath()
--     local combat = self.inst.components.combat
--     local target = combat ~= nil and combat.target or self._last_target
--     self:ExitCombat(target)
-- end

-- 回调赋值发生在 AddComponent 之后。
-- 挂组件时如果 combat 已经有目标，事件不会补发，设好回调后调用一次。
-- function StarIliadCombatState:Sync()
--     local combat = self.inst.components.combat
--     local target = combat ~= nil and combat.target or nil
--     if target ~= nil then
--         self:EnterCombat(target)
--     end
-- end

function StarIliadCombatState:OnRemoveFromEntity()
    self.inst:RemoveEventCallback("newcombattarget", self._on_new_target)
    self.inst:RemoveEventCallback("droppedtarget", self._on_dropped_target)
    -- self.inst:RemoveEventCallback("death", self._on_death)
    CancelExitTask(self)
end

return StarIliadCombatState
