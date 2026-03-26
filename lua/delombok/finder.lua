local util = require('delombok.util')

local M = {}

--- Search for lombok.jar in Gradle cache
---@return string|nil
local function find_in_gradle()
    local gradle_cache = (os.getenv('GRADLE_USER_HOME') or (os.getenv('HOME') .. '/.gradle')) .. '/caches'
    local pattern = gradle_cache .. '/modules-2/files-2.1/org.projectlombok/lombok/*/*/lombok-*.jar'
    local jars = vim.fn.glob(pattern, false, true)
    for _, jar in ipairs(jars) do
        if not jar:match('%-sources%.jar$') then
            return jar
        end
    end
    return nil
end

--- Search for lombok.jar in Maven local repository
---@return string|nil
local function find_in_maven()
    local m2_home = os.getenv('M2_HOME')
    local m2_repo = os.getenv('MAVEN_REPO')
    local home = os.getenv('HOME')

    local candidates = {}
    if m2_repo then
        table.insert(candidates, m2_repo)
    end
    if m2_home then
        table.insert(candidates, m2_home .. '/repository')
    end
    if home then
        table.insert(candidates, home .. '/.m2/repository')
    end

    for _, repo in ipairs(candidates) do
        local pattern = repo .. '/org/projectlombok/lombok/*/lombok-*.jar'
        local jars = vim.fn.glob(pattern, false, true)
        for _, jar in ipairs(jars) do
            if not jar:match('%-sources%.jar$') then
                return jar
            end
        end
    end
    return nil
end

--- Search for lombok.jar in SDKMAN installations
---@return string|nil
local function find_in_sdkman()
    local sdkman_dir = os.getenv('SDKMAN_DIR')
        or (os.getenv('HOME') .. '/.sdkman')
    -- Some users install lombok as a standalone via sdkman or keep it in candidates
    local pattern = sdkman_dir .. '/candidates/lombok/*/lombok.jar'
    local jars = vim.fn.glob(pattern, false, true)
    if #jars > 0 then
        table.sort(jars)
        return jars[#jars]
    end
    return nil
end

--- Search for lombok.jar in common system-wide locations
---@return string|nil
local function find_in_system()
    local paths = {
        '/usr/local/share/lombok/lombok.jar',
        '/usr/share/lombok/lombok.jar',
        '/opt/lombok/lombok.jar',
    }
    -- Also check XDG_DATA_HOME
    local xdg_data = os.getenv('XDG_DATA_HOME')
        or (os.getenv('HOME') .. '/.local/share')
    table.insert(paths, xdg_data .. '/lombok/lombok.jar')

    for _, path in ipairs(paths) do
        if util.file_exists(path) then
            return path
        end
    end
    return nil
end

--- Search for lombok.jar in the current project directory
---@return string|nil
local function find_in_project()
    -- Look upward from the current file for common project-local locations
    local root_markers = { 'build.gradle', 'build.gradle.kts', 'pom.xml', 'settings.gradle', '.git' }
    local root = nil

    for _, marker in ipairs(root_markers) do
        local found = vim.fs.find(marker, { upward = true, type = 'file' })[1]
        if found then
            root = vim.fn.fnamemodify(found, ':h')
            break
        end
    end

    if not root then
        return nil
    end

    local patterns = {
        root .. '/lombok.jar',
        root .. '/lib/lombok.jar',
        root .. '/lib/lombok-*.jar',
        root .. '/libs/lombok.jar',
        root .. '/libs/lombok-*.jar',
        root .. '/.lombok/lombok.jar',
    }

    for _, pattern in ipairs(patterns) do
        local jars = vim.fn.glob(pattern, false, true)
        for _, jar in ipairs(jars) do
            if not jar:match('%-sources%.jar$') then
                return jar
            end
        end
    end
    return nil
end

--- Find lombok.jar using all available strategies
---@param explicit_path? string User-configured explicit path
---@return string|nil path Path to lombok.jar or nil
function M.find(explicit_path)
    -- 1. Explicit path from config
    if explicit_path and explicit_path ~= '' then
        if util.file_exists(explicit_path) then
            return explicit_path
        end
        util.notify('Configured lombok_jar not found: ' .. explicit_path, vim.log.levels.WARN)
        -- Fall through to auto-detection
    end

    -- 2. Environment variable
    local env_jar = os.getenv('LOMBOK_JAR')
    if env_jar and util.file_exists(env_jar) then
        return env_jar
    end

    -- 3. Project-local
    local project_jar = find_in_project()
    if project_jar then
        return project_jar
    end

    -- 4. Gradle cache
    local gradle_jar = find_in_gradle()
    if gradle_jar then
        return gradle_jar
    end

    -- 5. Maven local repository
    local maven_jar = find_in_maven()
    if maven_jar then
        return maven_jar
    end

    -- 6. SDKMAN
    local sdkman_jar = find_in_sdkman()
    if sdkman_jar then
        return sdkman_jar
    end

    -- 7. System-wide
    local system_jar = find_in_system()
    if system_jar then
        return system_jar
    end

    return nil
end

return M
