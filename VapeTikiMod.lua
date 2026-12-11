local vape = shared.vape
local fsf = shared.vapeuniversal

if type(vape) ~= 'table' or type(fsf) ~= 'table' or not fsf.Ready or fsf.Destroyed then
    return
end

if type(fsf.CreateModule) ~= 'function' or type(fsf.Maid) ~= 'table' or type(fsf.Maid.new) ~= 'function' then
    return
end

local previous = rawget(shared, 'thefunny')
if type(previous) == 'table' and type(previous.unload) == 'function' then
    pcall(previous.unload, previous)
end

local root = fsf.Maid.new()
local thefunny = {
    alive = true,
    modules = {},
    maids = {},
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
    maid = fsf.Maid
}

shared.thefunny = thefunny

local function ismaid(value)
    return type(value) == 'table' and type(value.Give) == 'function'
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
    if type(tasks) ~= 'table' then return end

    for index = #tasks, 1, -1 do
        if tasks[index] == item then
            table.remove(tasks, index)
            return
        end
    end
end

local function clearfsf(name, module)
    if fsf.Modules and fsf.Modules[name] == module then
        fsf.Modules[name] = nil
    end
    if fsf.CustomModuleNames and fsf.CustomModuleNames[name] == module then
        fsf.CustomModuleNames[name] = nil
    end
    if fsf.CustomModuleObjects then
        fsf.CustomModuleObjects[module] = nil
    end

    local config = fsf.VapeFSFConfig
    if type(config) == 'table' then
        if config.Modules and config.Modules[name] == module then config.Modules[name] = nil end
        if config.Options then config.Options[name] = nil end
        if config.Wrapped then config.Wrapped[module] = nil end
        if config.AppliedModules then config.AppliedModules[name] = nil end
        if config.UserTouchedModules then config.UserTouchedModules[name] = nil end
    end

    if fsf.RuntimeStore and type(fsf.RuntimeStore.Set) == 'function' then
        pcall(fsf.RuntimeStore.Set, fsf.RuntimeStore, 'modules.' .. name, nil)
    end

    if vape.Modules and vape.Modules[name] == module then
        vape.Modules[name] = nil
    end
    for _, category in pairs(vape.Categories or {}) do
        if type(category) == 'table' and category.Modules and category.Modules[name] == module then
            category.Modules[name] = nil
        end
    end
    if vape.Legit and vape.Legit.Modules and vape.Legit.Modules[name] == module then
        vape.Legit.Modules[name] = nil
    end
end

local function release(name, module)
    if thefunny.modules[name] ~= module then return end

    local life = rawget(shared, '__FSFLifecycle')
    if type(life) == 'table' and type(life.Records) == 'table' then
        for index = #life.Records, 1, -1 do
            local record = life.Records[index]
            if record.Module == module then
                if type(life.Stop) == 'function' then pcall(life.Stop, record, true) end
                table.remove(life.Records, index)
            end
        end
    end

    thefunny.modules[name] = nil
    clearfsf(name, module)

    local maid = thefunny.maids[name]
    thefunny.maids[name] = nil
    if maid and type(maid.Destroy) == 'function' then
        pcall(maid.Destroy, maid)
    end
end

function thefunny.scope()
    return fsf.Maid.new()
end

function thefunny.give(scope, item)
    if item == nil then
        item, scope = scope, root
    end
    scope = ismaid(scope) and scope or root
    return scope:Give(item)
end

function thefunny.connect(scope, signal, callback)
    if not ismaid(scope) then
        callback, signal, scope = signal, scope, root
    end

    assert(signal and type(signal.Connect) == 'function', 'give me a signal bro')
    assert(type(callback) == 'function', 'callback has to be a function')

    local handle = {
        scope = scope,
        connection = nil,
        alive = true
    }

    function handle:Disconnect()
        if not self.alive then return end
        self.alive = false

        if self.connection then
            pcall(self.connection.Disconnect, self.connection)
            self.connection = nil
        end

        forget(self.scope, self)
    end

    local ok, connection = pcall(signal.Connect, signal, function(...)
        if not handle.alive or not thefunny.alive then return end

        local success, err = pcall(callback, ...)
        if not success then
            warn('[thefunny] event callback broke: ' .. tostring(err))
        end
    end)

    if not ok then
        handle.alive = false
        return nil, connection
    end

    handle.connection = connection
    scope:Give(handle)
    return handle
end

function thefunny.once(scope, signal, callback)
    if not ismaid(scope) then
        callback, signal, scope = signal, scope, root
    end

    local connection
    connection = thefunny.connect(scope, signal, function(...)
        if connection then connection:Disconnect() end
        callback(...)
    end)
    return connection
end

local function schedule(scope, mode, delay, callback, ...)
    assert(ismaid(scope), 'give the task a maid bro')
    assert(type(callback) == 'function', 'task callback has to be a function')

    local args = table.pack(...)
    local handle = {
        thread = nil,
        cancelled = false,
        done = false,
        scope = scope
    }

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
        if handle.cancelled then return end

        local ok, err = xpcall(function()
            callback(table.unpack(args, 1, args.n))
        end, function(message)
            return debug and debug.traceback and debug.traceback(tostring(message), 2) or tostring(message)
        end)

        handle.done = true
        handle.thread = nil
        forget(scope, handle)

        if not ok then
            warn('[thefunny] scheduled task broke: ' .. tostring(err))
        end
    end)

    handle.thread = thread
    scope:Give(handle)
    if handle.cancelled then return handle end

    if mode == 'delay' then
        task.delay(delay, thread)
    elseif mode == 'defer' then
        task.defer(thread)
    else
        task.spawn(thread)
    end

    return handle
end

function thefunny.spawn(scope, callback, ...)
    return schedule(scope, 'spawn', nil, callback, ...)
end

function thefunny.defer(scope, callback, ...)
    return schedule(scope, 'defer', nil, callback, ...)
end

function thefunny.delay(scope, seconds, callback, ...)
    return schedule(scope, 'delay', math.max(0, tonumber(seconds) or 0), callback, ...)
end

local function exists(name)
    if thefunny.modules[name] or (fsf.Modules and fsf.Modules[name]) or (vape.Modules and vape.Modules[name]) then
        return true
    end

    for _, category in pairs(vape.Categories or {}) do
        if type(category) == 'table' and category.Modules and category.Modules[name] then
            return true
        end
    end

    local legit = vape.Legit and vape.Legit.Modules
    return type(legit) == 'table' and legit[name] ~= nil
end

function thefunny.module(category, config)
    assert(type(config) == 'table' and type(config.Name) == 'string' and config.Name ~= '', 'name your module bro')
    assert(thefunny.alive, 'thefunny is unloaded')

    if exists(config.Name) then
        return nil, 'module already exists'
    end

    local settings = copy(config)
    local callback = settings.Function

    settings.Function = function(enabled, maid, runtime)
        if not thefunny.alive and enabled then return false end
        if type(callback) == 'function' then
            return callback(enabled, maid, runtime, thefunny)
        end
    end

    local ok, module, maid = pcall(fsf.CreateModule, fsf, category, settings)
    if not ok then return nil, module end
    if type(module) ~= 'table' then return nil, 'FSF did not return a module' end

    local name = settings.Name
    thefunny.modules[name] = module
    thefunny.maids[name] = maid

    local object = module.Object
    if typeof(object) ~= 'Instance' then object = module.Container end
    if typeof(object) ~= 'Instance' then object = module.Children end
    if typeof(object) == 'Instance' then
        thefunny.connect(root, object.Destroying, function()
            release(name, module)
        end)
    end

    local destroy = module.Destroy
    if type(destroy) == 'function' then
        module.Destroy = function(self, ...)
            local result = table.pack(pcall(destroy, self, ...))
            release(name, module)
            if not result[1] then error(result[2], 0) end
            return table.unpack(result, 2, result.n)
        end
    end

    return module, maid
end

function thefunny.option(module, kind, config)
    assert(type(kind) == 'string', 'what option are we making bro')
    assert(type(config) == 'table', 'option needs a config table')

    local create = module and module['Create' .. kind]
    assert(type(create) == 'function', 'vape does not have Create' .. kind)

    local ok, option = pcall(create, module, copy(config))
    if not ok then return nil, option end
    return option
end

function thefunny.category(name)
    if type(name) == 'table' and type(name.CreateModule) == 'function' then
        return name
    end
    if fsf.Options and type(fsf.Options.GetCategory) == 'function' then
        return fsf.Options.GetCategory(name)
    end
    return vape.Categories and vape.Categories[name]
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
    if type(fsf.Notify) == 'function' then
        return pcall(fsf.Notify, 'thefunny', tostring(message), duration or 4, kind or 'info')
    end
    if type(vape.CreateNotification) == 'function' then
        return pcall(vape.CreateNotification, vape, 'thefunny', tostring(message), duration or 4, kind or 'info')
    end
    return false
end

function thefunny.remove(name)
    local module = thefunny.modules[name]
    if not module then return false, 'not an applier module' end

    local ok, err = pcall(vape.Remove, vape, name)
    if not ok then return false, err end

    release(name, module)
    return true
end

local function close()
    if not thefunny.alive then return end

    local owned = {}
    for name, module in pairs(thefunny.modules) do
        table.insert(owned, {name, module})
    end
    for _, entry in ipairs(owned) do
        release(entry[1], entry[2])
    end

    thefunny.alive = false
    for name, maid in pairs(thefunny.maids) do
        if maid and type(maid.Destroy) == 'function' then
            pcall(maid.Destroy, maid)
        end
        thefunny.maids[name] = nil
    end

    table.clear(thefunny.modules)
    pcall(root.Destroy, root)

    if rawget(shared, 'thefunny') == thefunny then
        shared.thefunny = nil
    end
end

function thefunny.unload()
    if not thefunny.alive then return end

    local names = {}
    for name in pairs(thefunny.modules) do
        table.insert(names, name)
    end

    for _, name in ipairs(names) do
        thefunny.remove(name)
    end

    close()
end

local ui = vape.gui or vape.GUI
if typeof(ui) == 'Instance' then
    thefunny.connect(root, ui.Destroying, close)
    thefunny.connect(root, ui.AncestryChanged, function(_, parent)
        if parent == nil then close() end
    end)
elseif type(vape.Clean) == 'function' then
    pcall(vape.Clean, vape, close)
end

return thefunny
