# VapeTikiMod

A small module applier for FSF Vape. Run it after Vape has finished loading.

## Load

```lua
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/Floorzey/VapeTweakerButForFSF/VapeTikiMod.lua"))()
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

Use `funny.option(module, "Toggle", config)` to add settings. Use `funny.connect(maid, signal, callback)` for events and `funny.spawn`, `funny.defer`, or `funny.delay` for tasks. Pass the module's maid so its connections and tasks are cleaned up when the module is disabled.

Call `funny.unload()` to remove the applier and its modules.
