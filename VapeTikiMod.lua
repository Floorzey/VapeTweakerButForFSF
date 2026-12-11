local vape = shared.vape
local fsf = shared.vapeuniversal

if not vape or not fsf or not fsf.Ready then return end

local thefunny = {modules = {}}
shared.thefunny = thefunny

function thefunny.module(category, config)
    assert(type(config) == "table" and config.Name, "name your module bro")

    if (fsf.Modules and fsf.Modules[config.Name]) or (vape.Modules and vape.Modules[config.Name]) then
        return nil, "module already exists"
    end

    local ok, module, maid = pcall(fsf.CreateModule, fsf, category, config)
    if not ok then return nil, module end

    thefunny.modules[config.Name] = module
    return module, maid
end

function thefunny.option(module, kind, config)
    local create = module and module["Create" .. kind]
    assert(type(create) == "function", "invalid option")
    return create(module, config)
end

function thefunny.connect(maid, signal, callback)
    return maid:Give(signal:Connect(callback))
end

function thefunny.get(name)
    return thefunny.modules[name] or (fsf.Modules and fsf.Modules[name])
end

function thefunny.notify(message, duration, kind)
    return vape:CreateNotification(
        "thefunny",
        tostring(message),
        duration or 4,
        kind or "info"
    )
end

vape:Clean(function()
    if shared.thefunny == thefunny then
        table.clear(thefunny.modules)
        shared.thefunny = nil
    end
end)

return thefunny
