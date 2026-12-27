# remote-guard

Checks what clients send to your RemoteEvents and RemoteFunctions, before your code sees it. One file, no dependencies, for Roblox.

```lua
local guard = require(script.Parent.RemoteGuard)

guard.on(storage.Buy, {
    rate = { 5, 1 },
    args = { guard.text(20), guard.int(1, 50) },
}, function(player, item, amount)
    print(player.Name, "wants", amount, item)
end)
```

Here `Buy` accepts a string of up to 20 bytes and a whole number from 1 to 50, at most 5 times per second for each player. Anything else is dropped, and your function doesn't run.

## Why

An exploiter doesn't need your source to fire a remote. They can call it with a table where you expected a string, with `NaN`, with a negative price, or ten thousand times in a second. Writing those checks by hand in every handler is how one gets forgotten.

## Install

Copy [`src/RemoteGuard.luau`](src/RemoteGuard.luau) into a ModuleScript in `ServerScriptService`. With Rojo, point a path at `src`.

Keep it on the server. A check that runs on the client protects nothing.

## Checks

| | Accepts |
|---|---|
| `guard.text(max, min?)` | A string, by length in bytes |
| `guard.int(min, max)` | A whole number in the range |
| `guard.num(min, max)` | Any number in the range, never `NaN` |
| `guard.bool()` | `true` or `false` |
| `guard.one(list)` | One of the values in the list |
| `guard.inst(class, parent?)` | An Instance of that class, inside `parent` if you give one |
| `guard.vec(max)` | A Vector3 no longer than `max`, without `NaN` |
| `guard.list(check, max)` | An array where every item passes, up to `max` items |
| `guard.shape(fields)` | A table with exactly these fields |
| `guard.maybe(check)` | The same check, or `nil` |

A check is only a function that takes a value and returns `true` or `false`, so you can write your own:

```lua
local function even(v)
    return type(v) == "number" and v % 2 == 0
end
```

## Options

`rate = { calls, seconds }` counts every call, including the refused ones. Without it there is no limit.

`args` lists one check for each argument. Extra arguments are refused.

`refused = function(player, reason)` runs when a call is dropped. The reason is `"rate"`, `"extra"` or the position of the bad argument. Use it to log. Think twice before kicking, because lag and your own bugs can cause this too.

For a RemoteFunction, use `guard.invoke` with the same options. A refused call returns `nil` to the client.

## What it doesn't do

It checks that the message makes sense. It can't know whether the player has the money, owns the item or is close enough. That is still your job, inside the function:

```lua
guard.on(storage.Buy, options, function(player, item, amount)
    local price = prices[item]
    if not price then return end

    local coins = player.leaderstats.Coins
    if coins.Value < price * amount then return end

    coins.Value -= price * amount
end)
```

## Tests

```
luau test/run.luau
```

They run with the [Luau](https://github.com/luau-lang/luau) command line, outside Roblox. `inst` and `vec` need the real engine and aren't covered there.

## More

The [Luau security guide](https://github.com/pufussec/luau-security-guide) explains the rest: secrets, license checks and obfuscation.

Made by [Pufus](https://pufus.win), where we protect and license Lua scripts. MIT license.
