# VapeTikiMod

A small module applier for FSF Vape. Run it after Vape has finished loading.

## Load

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Floorzey/VapeTweakerButForFSF/main/VapeTikiMod.lua"))()
```

## Make a module

```lua
local funny = shared.thefunny

local demo = funny.module("Utility", {
    Name = "Demo",
    Function = function(enabled)
        if enabled then
            funny.notify("Working")
        end
    end
})
```

## Options

```lua
funny.option(demo, "Toggle", {
    Name = "Example",
    Default = true
})
```

Use `funny.connect(maid, signal, callback)` for connections that should be cleaned up with the module.

The available helpers are `module`, `option`, `connect`, `get`, and `notify`.

<img width="300" height="300" alt="image" src="https://github.com/user-attachments/assets/b48cdac6-08a2-4521-8f19-d3bb58451a26" />
