# VapeTikiMod

A small module applier for FSF Vape. Run it after Vape has finished loading.

## Load

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/Floorzey/VapeTweakerButForFSF/main/VapeTikiMod.lua"))()
```

## Example

```lua
local funny = shared.thefunny
local enabled = false

local module = funny.module("Utility", {
    Name = "Example",
    Function = function(state)
        enabled = state
    end
})
```

## Documentation

See [MODULES.md](MODULES.md) for creating modules, adding options, using two sliders, and managing connections.

<img width="300" height="300" alt="image" src="https://github.com/user-attachments/assets/b48cdac6-08a2-4521-8f19-d3bb58451a26" />
