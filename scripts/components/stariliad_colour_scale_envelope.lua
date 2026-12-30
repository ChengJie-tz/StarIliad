local easing = require("easing")

local StarIliadColourScaleEnvelope = Class(function(self, inst)
    self.inst = inst

    self.envelopes = {}

    self.caches = {
        -- name = {
        -- time = 0,
        -- index = 1,
        -- }
    }

    self.updating_names = {}
end)

-- envelope:
-- {
--     {t(0-1), data({num1, num2, num3, ...}), easing_fn(default easing.linear)},
-- }
function StarIliadColourScaleEnvelope:DefineEnvelope(name, envelope, max_time, loop, apply_fn)
    if #envelope < 2 then
        print(self.inst, name, "envelope must have at least 2 elements")
        return
    end

    if math.abs(envelope[1][1]) > 1e-6 then
        print(self.inst, name, "envelope must start at t=0")
        return
    end

    if math.abs(envelope[#envelope][1] - 1) > 1e-6 then
        print(self.inst, name, "envelope must end at t=1")
        return
    end

    for i = 1, #envelope - 1 do
        local t1 = envelope[i][1]
        local t2 = envelope[i + 1][1]

        if t1 >= t2 then
            print(self.inst, name, "envelope must be sorted by t")
            return
        end
    end

    if max_time <= 0 then
        print(self.inst, name, "max_time must be greater than 0")
        return
    end

    self.envelopes[name] = {
        envelope = envelope,
        max_time = max_time,
        loop = loop,
        apply_fn = apply_fn,
    }
end

function StarIliadColourScaleEnvelope:DefineScaleEnvelope(name, envelope, max_time, loop)
    self:DefineEnvelope(name, envelope, max_time, loop, function(data)
        self.inst.Transform:SetScale(data[1], data[2], data[3])
    end)
end

function StarIliadColourScaleEnvelope:DefineAddColourEnvelope(name, envelope, max_time, loop)
    self:DefineEnvelope(name, envelope, max_time, loop, function(data)
        self.inst.AnimState:SetAddColour(data[1], data[2], data[3], data[4])
    end)
end

function StarIliadColourScaleEnvelope:DefineMultColourEnvelope(name, envelope, max_time, loop)
    self:DefineEnvelope(name, envelope, max_time, loop, function(data)
        self.inst.AnimState:SetMultColour(data[1], data[2], data[3], data[4])
    end)
end

local function StartUpdatingImpl(self, name, force_restart)
    local define = self.envelopes[name]
    if not define then
        print(self.inst, name, "envelope not defined")
        return false
    end

    if not self.updating_names[name] or force_restart then
        self.updating_names[name] = true
        self.caches[name] = {
            time = 0,
            index = 1,
        }

        local t1, data1, _ = unpack(define.envelope[1])
        define.apply_fn(data1)

        self.inst:PushEvent("stariliad_colour_scale_envelope_update_start", name)

        return true
    else
        -- print(self.inst, name, "is already updating")
    end

    return false
end

function StarIliadColourScaleEnvelope:StartUpdating(name, force_restart)
    local started = false
    if name == nil then
        for define_name, _ in pairs(self.envelopes) do
            if StartUpdatingImpl(self, define_name, force_restart) then
                started = true
            end
        end
    else
        if StartUpdatingImpl(self, name, force_restart) then
            started = true
        end
    end

    if started then
        self.inst:StartUpdatingComponent(self)
    end
end

function StarIliadColourScaleEnvelope:StopUpdating(name)
    if name == nil then
        local old_names = {}
        for old_name, _ in pairs(self.updating_names) do
            table.insert(old_names, old_name)
        end

        self.updating_names = {}
        for _, old_name in ipairs(old_names) do
            self.inst:PushEvent("stariliad_colour_scale_envelope_update_stop", old_name)
        end
    else
        local define = self.envelopes[name]
        if not define then
            print(self.inst, name, "envelope not defined")
            return
        end

        if not self.updating_names[name] then
            print(self.inst, name, "is not updating")
            return
        end

        self.updating_names[name] = nil
        self.inst:PushEvent("stariliad_colour_scale_envelope_update_stop", name)
    end

    if not next(self.updating_names) then
        self.inst:StopUpdatingComponent(self)
        self.inst:PushEvent("stariliad_colour_scale_envelope_update_all_stop")
    end
end

function StarIliadColourScaleEnvelope:OnUpdate(dt)
    local names_to_stop = {}
    for name, _ in pairs(self.updating_names) do
        local define = self.envelopes[name]
        local cache = self.caches[name]

        cache.time = cache.time + dt

        if cache.time > define.max_time and not define.loop then
            names_to_stop[name] = true
        else
            -- cache.time = cache.time % define.max_time, but float using operator % OK ?
            -- while cache.time > define.max_time do
            --     cache.time = cache.time - define.max_time
            -- end
            cache.time = cache.time % define.max_time

            local percent = cache.time / define.max_time
            while true do
                if cache.index < #define.envelope then
                    local t1, data1, easing_fn = unpack(define.envelope[cache.index])
                    local t2, data2, _ = unpack(define.envelope[cache.index + 1])

                    if t1 <= percent and percent <= t2 then
                        local factor = (percent - t1) / (t2 - t1)
                        local cur_data = {}
                        for i = 1, #data1 do
                            table.insert(cur_data, (easing_fn or easing.linear)(factor, data1[i], data2[i] - data1[i], 1))
                        end
                        define.apply_fn(cur_data)
                        break
                    end

                    cache.index = cache.index + 1
                else
                    cache.index = 1
                end
            end
        end
    end

    for name, _ in pairs(names_to_stop) do
        self:StopUpdating(name)
    end
end

return StarIliadColourScaleEnvelope
