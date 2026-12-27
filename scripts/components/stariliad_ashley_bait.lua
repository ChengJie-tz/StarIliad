local StarIliadAshleyBait = Class(function(self, inst)
    self.inst = inst

    self.product = nil
    self.num_to_harvest = 1
    self.pick_sound = "dontstarve/wilson/pickup_plants"
    self.remove_when_picked = true
    self.on_picked_fn = nil

    self.picker_tag = "blythe"
    self.fail_reason = "BLYTHE_ONLY"
end)

function StarIliadAshleyBait:SetProduct(product, num)
    self.product = product
    if num ~= nil then
        self.num_to_harvest = num
    end
end

function StarIliadAshleyBait:SetPickSound(sound)
    self.pick_sound = sound
end

function StarIliadAshleyBait:SetRemoveWhenPicked(remove)
    self.remove_when_picked = remove
end

function StarIliadAshleyBait:SetOnPickedFn(fn)
    self.on_picked_fn = fn
end

function StarIliadAshleyBait:SetPickerTag(tag, fail_reason)
    self.picker_tag = tag
    if fail_reason ~= nil then
        self.fail_reason = fail_reason
    end
end

function StarIliadAshleyBait:CanBePickedBy(picker)
    return picker ~= nil
        and picker:IsValid()
        and (self.picker_tag == nil or picker:HasTag(self.picker_tag))
end

function StarIliadAshleyBait:SpawnProduct(picker)
    if self.product == nil then
        return nil
    end

    local loot = SpawnPrefab(self.product)
    if loot == nil then
        return nil
    end

    if loot.components.inventoryitem ~= nil then
        loot.components.inventoryitem:InheritWorldWetnessAtTarget(self.inst)
    end

    if self.num_to_harvest > 1 and loot.components.stackable ~= nil then
        loot.components.stackable:SetStackSize(self.num_to_harvest)
    end

    local pos = self.inst:GetPosition()
    local inventory = picker ~= nil and picker.components.inventory or nil
    if inventory ~= nil and loot.components.inventoryitem ~= nil then
        inventory:GiveItem(loot, nil, pos)
    else
        loot.Transform:SetPosition(pos:Get())
    end

    return loot
end

function StarIliadAshleyBait:Pick(picker)
    if picker == nil or not picker:IsValid() then
        return false
    end

    if not self:CanBePickedBy(picker) then
        return false, self.fail_reason
    end

    local loot = self:SpawnProduct(picker)
    if loot == nil then
        return false
    end

    if self.pick_sound ~= nil and picker.SoundEmitter ~= nil then
        picker.SoundEmitter:PlaySound(self.pick_sound)
    end

    if self.on_picked_fn ~= nil then
        self.on_picked_fn(self.inst, picker, loot)
    end

    self.inst:PushEvent("stariliad_ashley_bait_picked", { picker = picker })

    if self.remove_when_picked and self.inst:IsValid() then
        self.inst:Remove()
    end

    return true
end

return StarIliadAshleyBait
