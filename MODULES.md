# Module Development Guide

This guide explains how to create modules and add settings with VapeTikiMod.

## Create a module

Load VapeTikiMod after FSF Vape has finished loading. The helper is available through `shared.thefunny`.

```lua
local funny = shared.thefunny
local enabled = false

local module, maid = funny.module("Utility", {
    Name = "Example",
    Function = function(state)
        enabled = state
    end
})

if not module then return end
```

Use an existing FSF category name. Module names must be unique. If a name is already used by Vape or FSF, `funny.module` returns `nil` and an error message.

The module's `Function` receives `true` when enabled and `false` when disabled.

## Add options

Pass the option type without the `Create` prefix. The option's `Function` runs when its value changes.

```lua
local extraSetting = false
local currentSpeed = 25
local currentMode = "Normal"

funny.option(module, "Toggle", {
    Name = "Extra setting",
    Default = false,
    Function = function(value)
        extraSetting = value
    end
})

local speed = funny.option(module, "Slider", {
    Name = "Speed",
    Min = 1,
    Max = 100,
    Default = 25,
    Function = function(value)
        currentSpeed = value
    end
})

local range = funny.option(module, "TwoSlider", {
    Name = "Range",
    Min = 1,
    Max = 20,
    Default = 4,
    Default2 = 12
})

local mode = funny.option(module, "Dropdown", {
    Name = "Mode",
    List = {"Normal", "Fast"},
    Function = function(value)
        currentMode = value
    end
})
```

A two-slider option has two values. Read the current values from `range.Value` and `range.Value2`.

## Other option types

```lua
local selectedColor = Color3.new(1, 1, 1)
local label = ""
local entries = {}

funny.option(module, "ColorSlider", {
    Name = "Color",
    Function = function(hue, saturation, value)
        selectedColor = Color3.fromHSV(hue, saturation, value)
    end
})

local textBox
textBox = funny.option(module, "TextBox", {
    Name = "Label",
    FocusLost = function(enterPressed)
        label = textBox.Value
    end
})

funny.option(module, "TextList", {
    Name = "Entries",
    TempText = "Enter a value",
    AddFunction = function(value)
        table.insert(entries, value)
    end,
    RemoveFunction = function(index, value)
        table.remove(entries, index)
    end
})
```

Common option types include `Toggle`, `Slider`, `TwoSlider`, `Dropdown`, `ColorSlider`, `TextBox`, and `TextList`. The applier forwards each type to the module's matching `Create...` method, so other types work when the current FSF build exposes them.

## Helpers and cleanup

- `funny.get(name)` retrieves a module by name.
- `funny.connect(maid, signal, callback)` registers an event connection with the module's maid.
- `funny.notify(message, duration, kind)` displays a notification.

`funny.module` returns the module and its maid. Use the maid with `funny.connect` for module-related event connections. Stop any loops or tasks you create when the module is disabled, and avoid leaving connections running outside the module's lifecycle.

## EXTRAS

If you need any extra information. Here is the original vape repository, go in there and look at how vape works. 99% of your questions will be answered in there. 
https://codeberg.org/7GrandDad/VapeV4ForRoblox
