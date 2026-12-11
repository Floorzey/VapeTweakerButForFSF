local vape = shared.vape
local fsf = shared.vapeuniversal

if type(vape) ~= "table" or type(fsf) ~= "table" or not fsf.Ready or fsf.Destroyed then
    return
end

local maidlib = fsf.Maid
local createModule = fsf.CreateModule

if type(createModule) ~= "function" or type(maidlib) ~= "table" or type(maidlib.new) ~= "function" then
    return
end

local previous = rawget(shared, "thefunny")
if type(previous) == "table" and type(previous.unload) == "function" then
    pcall(previous.unload)
end

local root = maidlib.new()
local thefunny = {
    alive = true,
    modules = {},
    maids = {},
    fallbacks = {},
    cleaners = {},
    watches = {},
    root = root,
    vape = vape,
    fsf = fsf,
    libraries = vape.Libraries,
    categories = vape.Categories,
    services = fsf.Services,
    bind = fsf.Bind,
    players = fsf.Players,
    options = fsf.Options,
    math = fsf.Math,
    text = fsf.Text,
    world = fsf.World,
    physics = fsf.Physics,
    visuals = fsf.Visuals,
    config = fsf.Config,
    maid = maidlib
}

shared.thefunny = thefunny

local function ismaid(value)
    return type(value) == "table" and type(value.Give) == "function"
end

local function copy(value)
    local result = {}
    for key, item in pairs(value or {}) do
        result[key] = item
    end
    return result
end

local function forget(scope, item)
    local tasks = scope and scope.Tasks
    if type(tasks) ~= "table" then
        return
    end

    for index = #tasks, 1, -1 do
        if tasks[index] == item then
            table.remove(tasks, index)
            return
        end
    end
end

local function destroyMaid(maid)
    if not maid then
        return
    end

    if type(maid.Destroy) == "function" then
        pcall(maid.Destroy, maid)
    elseif type(maid.Clean) == "function" then
        pcall(maid.Clean, maid)
    end
end

local function removeReferences(name, module)
    if thefunny.modules[name] == module then
        thefunny.modules[name] = nil
    end

    if fsf.Modules and fsf.Modules[name] == module then
        fsf.Modules[name] = nil
    end

    if fsf.CustomModuleNames and fsf.CustomModuleNames[name] == module then
        fsf.CustomModuleNames[name] = nil
    end

    if fsf.CustomModuleObjects then
        fsf.CustomModuleObjects[module] = nil
    end

    if vape.Modules and vape.Modules[name] == module then
        vape.Modules[name] = nil
    end

    for _, category in pairs(vape.Categories or {}) do
        if type(category) == "table" and category.Modules and category.Modules[name] == module then
            category.Modules[name] = nil
        end
    end

    if vape.Legit and vape.Legit.Modules and vape.Legit.Modules[name] == module then
        vape.Legit.Modules[name] = nil
    end

    local config = fsf.VapeFSFConfig
    if type(config) == "table" then
        if config.Modules and config.Modules[name] == module then
            config.Modules[name] = nil
        end
        if config.Wrapped then
            config.Wrapped[module] = nil
        end
        if config.AppliedModules then
            config.AppliedModules[name] = nil
        end
        if config.UserTouchedModules then
            config.UserTouchedModules[name] = nil
        end
    end

    local store = fsf.RuntimeStore
    if type(store) == "table" and type(store.Set) == "function" then
        pcall(store.Set, store, "modules." .. name, nil)
    end
end

local function release(name, module)
    if thefunny.modules[name] ~= module then
        return
    end

    local life = rawget(shared, "__FSFLifecycle")
    if type(life) == "table" and type(life.Records) == "table" then
        for index = #life.Records, 1, -1 do
            local record = life.Records[index]
            if record.Module == module then
                if type(life.Stop) == "function" then
                    pcall(life.Stop, record, true)
                end
                if life.Records[index] == record then
                    table.remove(life.Records, index)
                end
            end
        end
    end

    local watch = thefunny.watches[name]
    thefunny.watches[name] = nil
    if watch then
        pcall(watch.Disconnect, watch)
        forget(root, watch)
    end

    local maid = thefunny.maids[name]
    local fallback = thefunny.fallbacks[name]

    thefunny.maids[name] = nil
    thefunny.fallbacks[name] = nil
    thefunny.cleaners[name] = nil

    removeReferences(name, module)
    destroyMaid(maid)

    if fallback ~= maid then
        destroyMaid(fallback)
    end
end

function thefunny.scope()
    return maidlib.new()
end

function thefunny.give(scope, item)
    if item == nil then
        item = scope
        scope = root
    end

    scope = ismaid(scope) and scope or root
    return scope:Give(item)
end

function thefunny.connect(scope, signal, callback)
    if not ismaid(scope) then
        callback, signal, scope = signal, scope, root
    end

    assert(signal and type(signal.Connect) == "function", "give me a signal bro")
    assert(type(callback) == "function", "callback has to be a function")

    local ok, connection = pcall(signal.Connect, signal, function(...)
        if not thefunny.alive then
            return
        end

        local success, err = pcall(callback, ...)
        if not success then
            warn("[thefunny] event callback broke: " .. tostring(err))
        end
    end)

    if not ok then
        return nil, connection
    end

    local handle = {
        connection = connection,
        scope = scope,
        alive = true
    }

    function handle:Disconnect()
        if not self.alive then
            return
        end

        self.alive = false

        local current = self.connection
        self.connection = nil

        if current then
            pcall(current.Disconnect, current)
        end

        forget(self.scope, self)
    end

    handle.Destroy = handle.Disconnect

    local added, err = pcall(scope.Give, scope, handle)
    if not added then
        handle:Disconnect()
        return nil, err
    end

    return handle
end

function thefunny.once(scope, signal, callback)
    if not ismaid(scope) then
        callback, signal, scope = signal, scope, root
    end

    local connection
    connection = thefunny.connect(scope, signal, function(...)
        if connection then
            connection:Disconnect()
        end
        callback(...)
    end)

    return connection
end

local function schedule(scope, mode, seconds, callback, ...)
    assert(ismaid(scope), "give the task a maid bro")
    assert(type(callback) == "function", "task callback has to be a function")

    local args = table.pack(...)
    local handle = {
        thread = nil,
        cancelled = false,
        done = false,
        scope = scope
    }

    local function finish()
        if handle.done then
            return
        end

        handle.done = true
        handle.thread = nil
        forget(scope, handle)
    end

    function handle:Destroy()
        if self.cancelled or self.done then
            forget(self.scope, self)
            return
        end

        self.cancelled = true

        local thread = self.thread
        self.thread = nil

        if thread and thread ~= coroutine.running() then
            pcall(task.cancel, thread)
        end

        forget(self.scope, self)
    end

    local thread = coroutine.create(function()
        if handle.cancelled or not thefunny.alive then
            finish()
            return
        end

        local ok, err = xpcall(function()
            callback(table.unpack(args, 1, args.n))
        end, function(message)
            if debug and debug.traceback then
                return debug.traceback(tostring(message), 2)
            end
            return tostring(message)
        end)

        finish()

        if not ok then
            warn("[thefunny] scheduled task broke: " .. tostring(err))
        end
    end)

    handle.thread = thread

    local added, addError = pcall(scope.Give, scope, handle)
    if not added then
        handle:Destroy()
        return nil, addError
    end

    local started, startError = pcall(function()
        if mode == "delay" then
            task.delay(seconds, thread)
        elseif mode == "defer" then
            task.defer(thread)
        else
            task.spawn(thread)
        end
    end)

    if not started then
        handle:Destroy()
        return nil, startError
    end

    return handle
end

function thefunny.spawn(scope, callback, ...)
    return schedule(scope, "spawn", nil, callback, ...)
end

function thefunny.defer(scope, callback, ...)
    return schedule(scope, "defer", nil, callback, ...)
end

function thefunny.delay(scope, seconds, callback, ...)
    return schedule(scope, "delay", math.max(0, tonumber(seconds) or 0), callback, ...)
end

local function exists(name)
    if thefunny.modules[name] then
        return true
    end

    if fsf.Modules and fsf.Modules[name] then
        return true
    end

    if vape.Modules and vape.Modules[name] then
        return true
    end

    for _, category in pairs(vape.Categories or {}) do
        if type(category) == "table" and category.Modules and category.Modules[name] then
            return true
        end
    end

    local legit = vape.Legit and vape.Legit.Modules
    return type(legit) == "table" and legit[name] ~= nil
end

function thefunny.module(category, config)
    assert(type(config) == "table" and type(config.Name) == "string" and config.Name ~= "", "name your module bro")
    assert(thefunny.alive, "thefunny is unloaded")

    if exists(config.Name) then
        return nil, "module already exists"
    end

    local settings = copy(config)
    local callback = settings.Function
    local fallback = maidlib.new()

    settings.Function = function(enabled, moduleMaid, runtime)
        local activeMaid = ismaid(moduleMaid) and moduleMaid or fallback

        if activeMaid == fallback then
            pcall(fallback.Clean, fallback)
        end

        if not thefunny.alive and enabled then
            return false
        end

        if type(callback) == "function" then
            return callback(enabled, activeMaid, runtime or fsf, thefunny)
        end
    end

    local ok, module, moduleMaid = pcall(createModule, fsf, category, settings)
    if not ok then
        destroyMaid(fallback)
        return nil, module
    end

    if type(module) ~= "table" then
        destroyMaid(fallback)
        return nil, "FSF did not return a module"
    end

    local name = settings.Name
    local activeMaid = ismaid(moduleMaid) and moduleMaid or fallback
    local cleaned = false

    thefunny.modules[name] = module
    thefunny.maids[name] = activeMaid
    thefunny.fallbacks[name] = fallback

    local function cleanup()
        if cleaned then
            return
        end

        cleaned = true
        release(name, module)
    end

    thefunny.cleaners[name] = cleanup

    if type(module.Clean) == "function" then
        local hooked = pcall(module.Clean, module, cleanup)
        if not hooked then
            local object = module.Object or module.Container or module.Button
            if typeof(object) == "Instance" then
                local watch = object.Destroying:Connect(cleanup)
                thefunny.watches[name] = watch
                root:Give(watch)
            end
        end
    else
        local object = module.Object or module.Container or module.Button
        if typeof(object) == "Instance" then
            local watch = object.Destroying:Connect(cleanup)
            thefunny.watches[name] = watch
            root:Give(watch)
        end
    end

    return module, activeMaid
end

function thefunny.option(module, kind, config)
    assert(type(kind) == "string", "what option are we making bro")
    assert(type(config) == "table", "option needs a config table")

    local create = module and module["Create" .. kind]
    assert(type(create) == "function", "vape does not have Create" .. kind)

    local ok, option = pcall(create, module, copy(config))
    if not ok then
        return nil, option
    end

    return option
end

function thefunny.category(name)
    if type(name) == "table" and type(name.CreateModule) == "function" then
        return name
    end

    if type(fsf.GetCategory) == "function" then
        local ok, category = pcall(fsf.GetCategory, name)
        if ok and category then
            return category
        end
    end

    for categoryName, category in pairs(vape.Categories or {}) do
        if tostring(categoryName):lower() == tostring(name):lower() then
            return category
        end
    end

    return nil
end

function thefunny.library(name)
    return vape.Libraries and vape.Libraries[name]
end

function thefunny.service(name)
    return fsf.Services and fsf.Services[name]
end

function thefunny.get(name)
    return thefunny.modules[name]
        or (fsf.Modules and fsf.Modules[name])
        or (vape.Modules and vape.Modules[name])
        or (vape.Legit and vape.Legit.Modules and vape.Legit.Modules[name])
end

function thefunny.notify(message, duration, kind)
    local text = tostring(message)

    if type(fsf.Notify) == "function" then
        local ok, result = pcall(fsf.Notify, "VapeTikiMod", text, duration or 4, kind)
        if ok then
            return result
        end
    end

    if type(vape.CreateNotification) == "function" then
        local ok, result = pcall(vape.CreateNotification, vape, "VapeTikiMod", text, duration or 4, kind)
        if ok then
            return result
        end
    end

    return false
end

function thefunny.remove(name)
    local module = thefunny.modules[name]
    if not module then
        return false, "not a VapeTikiMod module"
    end

    if module.Enabled and type(module.Toggle) == "function" then
        pcall(module.Toggle, module)
    end

    local removed = false

    if type(vape.Remove) == "function" then
        local ok, result = pcall(vape.Remove, vape, name)
        removed = ok and result ~= false
    end

    if not removed and type(module.Destroy) == "function" then
        local ok, result = pcall(module.Destroy, module)
        removed = ok and result ~= false
    end

    local cleanup = thefunny.cleaners[name]
    if cleanup then
        cleanup()
    end

    if not removed then
        return false, "module resources were cleaned, but this Vape build has no working remove method"
    end

    return true
end

local function shutdown(removeModules)
    if not thefunny.alive then
        return
    end

    local names = {}
    for name in pairs(thefunny.modules) do
        table.insert(names, name)
    end

    for _, name in ipairs(names) do
        if removeModules then
            thefunny.remove(name)
        else
            local module = thefunny.modules[name]
            if module and module.Enabled and type(module.Toggle) == "function" then
                pcall(module.Toggle, module)
            end

            local cleanup = thefunny.cleaners[name]
            if cleanup then
                cleanup()
            end
        end
    end

    thefunny.alive = false

    for name, maid in pairs(thefunny.maids) do
        destroyMaid(maid)
        thefunny.maids[name] = nil
    end

    for name, maid in pairs(thefunny.fallbacks) do
        destroyMaid(maid)
        thefunny.fallbacks[name] = nil
    end

    table.clear(thefunny.modules)
    table.clear(thefunny.cleaners)
    table.clear(thefunny.watches)

    pcall(root.Destroy, root)

    if rawget(shared, "thefunny") == thefunny then
        shared.thefunny = nil
    end

    local life = rawget(shared, "__VapeTikiModLife")
    if type(life) == "table" and life.current == thefunny then
        life.current = nil
    end
end

function thefunny.unload()
    shutdown(true)
end

local life = rawget(shared, "__VapeTikiModLife")
if type(life) ~= "table" or life.vape ~= vape then
    life = {
        vape = vape,
        current = nil
    }

    rawset(shared, "__VapeTikiModLife", life)

    if type(vape.Clean) == "function" then
        pcall(vape.Clean, vape, function()
            local current = life.current
            if type(current) == "table" and type(current._shutdown) == "function" then
                pcall(current._shutdown)
            end

            if rawget(shared, "__VapeTikiModLife") == life then
                rawset(shared, "__VapeTikiModLife", nil)
            end
        end)
    end
end

thefunny._shutdown = function()
    shutdown(false)
end

life.current = thefunny

local ui = vape.gui or vape.GUI
if typeof(ui) == "Instance" then
    thefunny.connect(root, ui.Destroying, function()
        shutdown(false)
    end)
end

return thefunny
