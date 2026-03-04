local M = {}

--- Check if a file exists
---@param path string
---@return boolean
function M.file_exists(path)
    local stat = vim.uv.fs_stat(path)
    return stat ~= nil and stat.type == 'file'
end

--- Check if a filename looks like a Java file
---@param filename string
---@return boolean
function M.is_java_file(filename)
    return filename:match('%.java$') ~= nil
end

--- Show a notification (respects config.notify)
---@param msg string
---@param level integer vim.log.levels.*
function M.notify(msg, level)
    -- Lazy-require config to avoid circular dependency on first load
    local ok, config = pcall(require, 'delombok.config')
    if ok and config.options and config.options.notify == false then
        return
    end

    local icons = {
        [vim.log.levels.ERROR] = '❌',
        [vim.log.levels.WARN]  = '⚠️',
        [vim.log.levels.INFO]  = '✅',
    }

    local icon = icons[level] or 'ℹ️'
    if level == vim.log.levels.INFO and msg:match('Running') then
        icon = '🔄'
    end

    vim.notify(icon .. ' ' .. msg, level, { title = 'delombok.nvim' })
end

return M
