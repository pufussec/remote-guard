--!strict


type Check = (any) -> boolean

type Options = {
    rate: { number }?,
    args: { Check }?,
    refused: ((any, string | number) -> ())?,
}


local guard = {}



function guard.text(max: number, min: number?): Check
    local low = min or 0

    return function(v)
        return type(v) == "string" and #v >= low and #v <= max
    end
end


function guard.num(min: number, max: number): Check
    return function(v)
        return type(v) == "number" and v >= min and v <= max
    end
end


function guard.int(min: number, max: number): Check
    return function(v)
        return type(v) == "number" and v >= min and v <= max and v % 1 == 0
    end
end


function guard.bool(): Check
    return function(v)
        return type(v) == "boolean"
    end
end


function guard.one(list: { any }): Check
    local set = {}
    for _, item in list do
        set[item] = true
    end

    return function(v)
        return v ~= nil and set[v] == true
    end
end


function guard.inst(class: string, parent: Instance?): Check
    return function(v)
        return typeof(v) == "Instance" and v:IsA(class) and (parent == nil or v:IsDescendantOf(parent))
    end
end


function guard.vec(max: number): Check
    return function(v)
        return typeof(v) == "Vector3" and v.Magnitude <= max
    end
end


function guard.list(check: Check, max: number): Check
    return function(v)
        if type(v) ~= "table" then return false end

        local size = #v
        if size > max then return false end

        local seen = 0
        for key, item in next, v do
            seen += 1
            if seen > size or type(key) ~= "number" or not check(item) then return false end
        end

        return seen == size
    end
end


function guard.shape(fields: { [string]: Check }): Check
    return function(v)
        if type(v) ~= "table" then return false end

        for key in next, v do
            if fields[key] == nil then return false end
        end

        for key, check in fields do
            if not check(v[key]) then return false end
        end

        return true
    end
end


function guard.maybe(check: Check): Check
    return function(v)
        return v == nil or check(v)
    end
end



local function build(options: Options)
    local args: { Check } = options.args or {}
    local rate = options.rate
    local calls: any = setmetatable({}, { __mode = "k" })


    local function slow(player: any): boolean
        if not rate then return true end

        local now = os.clock()
        local slot = calls[player]

        if not slot or now - slot.start >= rate[2] then
            calls[player] = { start = now, count = 1 }
            return true
        end

        slot.count += 1
        return slot.count <= rate[1]
    end


    return function(player: any, ...: any): boolean
        local reason: (string | number)? = nil

        if not slow(player) then
            reason = "rate"
        elseif select("#", ...) > #args then
            reason = "extra"
        else
            for i, check in args do
                if not check((select(i, ...))) then
                    reason = i
                    break
                end
            end
        end

        if reason and options.refused then
            options.refused(player, reason)
        end

        return reason == nil
    end
end



function guard.on(remote: any, options: Options, run: (...any) -> ())
    local ok = build(options)

    return remote.OnServerEvent:Connect(function(player, ...)
        if ok(player, ...) then run(player, ...) end
    end)
end


function guard.invoke(remote: any, options: Options, run: (...any) -> ...any)
    local ok = build(options)

    remote.OnServerInvoke = function(player, ...)
        if not ok(player, ...) then return nil end
        return run(player, ...)
    end
end


return guard
