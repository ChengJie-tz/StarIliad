local StariliadTrigger = Class(function(self, inst)
    self.inst = inst

    self.on_initiate_fn = nil
    self.on_load_fn = nil

    self.initiated = false

    if not inst.components.entitytracker then
        inst:AddComponent("entitytracker")
    end

    self.inst:DoTaskInTime(0, function()
        if self.initiated then
            if self.on_load_fn ~= nil then
                self.on_load_fn(self.inst)
            end
        else
            self:TryInitiate()
        end
    end)
end)

function StariliadTrigger:SetOnInitiateFn(fn)
    self.on_initiate_fn = fn
end

function StariliadTrigger:SetOnLoadFn(fn)
    self.on_load_fn = fn
end

function StariliadTrigger:TryInitiate()
    if self.initiated then
        return
    end

    if self.on_initiate_fn ~= nil then
        self.on_initiate_fn(self.inst)
    end

    self.initiated = true
end

function StariliadTrigger:OnSave()
    return {
        initiated = self.initiated,
    }
end

function StariliadTrigger:OnLoad(data)
    if data ~= nil then
        if data.initiated ~= nil then
            self.initiated = data.initiated
        end
    end
end

return StariliadTrigger
