local guard = require("../src/RemoteGuard")


local nan = 0 / 0
local done = 0


local function is(got, want, name)
    if got ~= want then
        error(`{name}: got {got}, expected {want}`, 2)
    end
    done += 1
end


local function event()
    local run
    return {
        OnServerEvent = {
            Connect = function(_, f)
                run = f
            end,
        },
        fire = function(...)
            run(...)
        end,
    }
end



local text = guard.text(5, 1)
is(text("hello"), true, "text")
is(text("hello!"), false, "long text")
is(text(""), false, "short text")
is(text({}), false, "table as text")
is(text(nil), false, "nil as text")


local int = guard.int(1, 50)
is(int(1), true, "int")
is(int(1.5), false, "fraction")
is(int(0), false, "below")
is(int(51), false, "above")
is(int(nan), false, "nan")
is(int("5"), false, "string as int")
is(guard.int(0, math.huge)(math.huge), false, "infinite int")


is(guard.num(0, 1)(0.5), true, "num")
is(guard.num(0, 1)(nan), false, "nan num")
is(guard.bool()(false), true, "bool")
is(guard.bool()(nil), false, "nil bool")


local one = guard.one({ "red", "blue" })
is(one("red"), true, "one")
is(one("green"), false, "not one")
is(one(nil), false, "nil one")
is(one(nan), false, "nan one")


local list = guard.list(int, 3)
is(list({ 1, 2, 3 }), true, "list")
is(list({}), true, "empty list")
is(list({ 1, 2, 3, 4 }), false, "long list")
is(list({ 1, "a" }), false, "bad item")
is(list({ 1, x = 2 }), false, "list with a name")
is(list({ [1] = 1, [3] = 3 }), false, "list with a hole")


local shape = guard.shape({ id = int, note = guard.maybe(text) })
is(shape({ id = 1 }), true, "shape")
is(shape({ id = 1, note = "a" }), true, "full shape")
is(shape({ id = 1, note = 5 }), false, "bad field")
is(shape({ note = "a" }), false, "missing field")
is(shape({ id = 1, more = 1 }), false, "extra field")
is(shape("id"), false, "string as shape")



local ran, why = 0, nil
local remote = event()

guard.on(remote, {
    args = { text, guard.maybe(int) },
    refused = function(_, reason)
        why = reason
    end,
}, function()
    ran += 1
end)

local ana, bia = {}, {}

remote.fire(ana, "hi")
remote.fire(ana, "hi", 5)
is(ran, 2, "good calls run")

remote.fire(ana, "hi", 500)
is(why, 2, "reason is the position")

remote.fire(ana, "hi", 5, nil)
is(why, "extra", "extra argument")

remote.fire(ana)
is(why, 1, "missing argument")
is(ran, 2, "bad calls don't run")



local count = 0
local fast = event()

guard.on(fast, { rate = { 3, 0.05 } }, function()
    count += 1
end)

for _ = 1, 10 do fast.fire(ana) end
is(count, 3, "limit")

fast.fire(bia)
is(count, 4, "limit is per player")

local start = os.clock()
while os.clock() - start < 0.06 do end

fast.fire(ana)
is(count, 5, "limit ends")



local func = {} :: any
guard.invoke(func, { args = { int } }, function(_, n)
    return n * 2, "ok"
end)

is(func.OnServerInvoke(ana, 4), 8, "invoke")
is(select("#", func.OnServerInvoke(ana, 4)), 2, "every result")
is(func.OnServerInvoke(ana, "4"), nil, "refused invoke")


print(`{done} checks passed`)
