# VapeTikiMod

A small applier for FSF Vape. Load it after Vape has finished loading.

## Load

Run the contents of the `loadstring` file:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Floorzey/VapeTweakerButForFSF/main/VapeTikiMod/VapeTikiMod.lua", true))()
```

## Add a module

```lua
local funny = shared.thefunny

local demo = funny.module("Utility", {
    Name = "Demo",
    Function = function(enabled)
        if enabled then
            funny.notify("Demo is on")
        end
    end
})

funny.option(demo, "Toggle", {
    Name = "Example",
    Default = true,
    Function = function(value)
    end
})
```

Use `funny.connect(maid, signal, callback)` for events and `funny.spawn`, `funny.defer`, or `funny.delay` for tasks. Pass the module's `maid` so they are cleaned up when the module is turned off.

Call `funny.unload()` to remove the applier and its modules.
