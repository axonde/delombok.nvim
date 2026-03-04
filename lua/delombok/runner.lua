local config = require('delombok.config')
local finder = require('delombok.finder')
local util = require('delombok.util')

local M = {}

-- Track the delombok buffer for reuse
local delombok_buf = nil
local delombok_win = nil

--- Check if delombok buffer is still valid
---@return boolean
local function is_buf_valid()
    return delombok_buf
        and vim.api.nvim_buf_is_valid(delombok_buf)
        and vim.api.nvim_buf_is_loaded(delombok_buf)
end

--- Check if delombok window is still valid
---@return boolean
local function is_win_valid()
    return delombok_win and vim.api.nvim_win_is_valid(delombok_win)
end

--- Open delombok buffer in configured split mode
---@param buf integer Buffer handle
---@param filename string Original filename (for buffer name)
local function open_buf(buf, filename)
    local opts = config.options
    local display_name = 'delombok://' .. vim.fn.fnamemodify(filename, ':t')

    -- Set buffer name (safely, in case name is taken)
    pcall(vim.api.nvim_buf_set_name, buf, display_name)

    if opts.split == 'float' then
        local fo = opts.float_opts
        local width = math.floor(vim.o.columns * (fo.width or 0.8))
        local height = math.floor(vim.o.lines * (fo.height or 0.8))
        local row = math.floor((vim.o.lines - height) / 2)
        local col = math.floor((vim.o.columns - width) / 2)
        delombok_win = vim.api.nvim_open_win(buf, true, {
            relative = 'editor',
            width = width,
            height = height,
            row = row,
            col = col,
            style = 'minimal',
            border = fo.border or 'rounded',
            title = ' ' .. display_name .. ' ',
            title_pos = 'center',
        })
    elseif opts.split == 'tab' then
        vim.cmd('tabnew')
        vim.api.nvim_set_current_buf(buf)
        delombok_win = vim.api.nvim_get_current_win()
    elseif opts.split == 'split' then
        vim.cmd('split')
        vim.api.nvim_set_current_buf(buf)
        delombok_win = vim.api.nvim_get_current_win()
    else -- vsplit (default)
        vim.cmd('vsplit')
        vim.api.nvim_set_current_buf(buf)
        delombok_win = vim.api.nvim_get_current_win()
    end

    vim.bo[buf].filetype = 'java'
    vim.bo[buf].buftype = 'nofile'
    vim.bo[buf].bufhidden = 'hide'
    vim.bo[buf].swapfile = false
    vim.bo[buf].modifiable = false
    vim.bo[buf].buflisted = true
end

--- Get or create the delombok buffer
---@param filename string Original filename
---@return integer buf Buffer handle
local function get_or_create_buf(filename)
    if config.options.reuse_buf and is_buf_valid() then
        return delombok_buf
    end

    local buf = vim.api.nvim_create_buf(false, true)
    delombok_buf = buf
    return buf
end

--- Write output lines to the delombok buffer and open it
---@param lines string[]
---@param filename string
local function show_result(lines, filename)
    -- Filter out empty trailing lines from jobstart
    while #lines > 0 and lines[#lines] == '' do
        table.remove(lines)
    end

    if #lines == 0 then
        util.notify('Delombok produced no output', vim.log.levels.WARN)
        return
    end

    local buf = get_or_create_buf(filename)

    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false

    -- If the window is already open with this buffer, just focus it
    if config.options.reuse_buf and is_win_valid() then
        vim.api.nvim_set_current_win(delombok_win)
        -- Update buffer name in case file changed
        local display_name = 'delombok://' .. vim.fn.fnamemodify(filename, ':t')
        pcall(vim.api.nvim_buf_set_name, buf, display_name)
    else
        open_buf(buf, filename)
    end

    util.notify('Delombok finished', vim.log.levels.INFO)
end

--- Run delombok command
---@param args string Command arguments
---@param filename string Original file path
local function run(args, filename)
    local lombok_jar = finder.find(config.options.lombok_jar)
    if not lombok_jar then
        util.notify(
            'Lombok jar not found. Set `lombok_jar` in setup() or install Lombok via Gradle/Maven.',
            vim.log.levels.ERROR
        )
        return
    end

    local cmd = string.format('java -jar %s delombok %s',
        vim.fn.shellescape(lombok_jar),
        args
    )

    util.notify('Running delombok...', vim.log.levels.INFO)

    local stderr_lines = {}

    vim.fn.jobstart(cmd, {
        stdout_buffered = true,
        stderr_buffered = true,
        on_stdout = function(_, data)
            if data then
                vim.schedule(function()
                    show_result(data, filename)
                end)
            end
        end,
        on_stderr = function(_, data)
            if data then
                for _, line in ipairs(data) do
                    if line ~= '' then
                        table.insert(stderr_lines, line)
                    end
                end
            end
        end,
        on_exit = function(_, code)
            vim.schedule(function()
                if code ~= 0 then
                    local msg = 'Delombok exited with code ' .. code
                    if #stderr_lines > 0 then
                        msg = msg .. '\n' .. table.concat(stderr_lines, '\n')
                    end
                    util.notify(msg, vim.log.levels.ERROR)
                elseif #stderr_lines > 0 then
                    util.notify(
                        'Delombok warnings:\n' .. table.concat(stderr_lines, '\n'),
                        vim.log.levels.WARN
                    )
                end
            end)
        end,
    })
end

--- Delombok the entire current file
function M.delombok_file()
    local filename = vim.fn.expand('%:p')
    if filename == '' then
        util.notify('No file open', vim.log.levels.ERROR)
        return
    end

    if not util.is_java_file(filename) then
        util.notify('Current file is not a Java file', vim.log.levels.WARN)
    end

    if config.options.auto_save and vim.bo.modified then
        vim.cmd('write')
    end

    run('-p ' .. vim.fn.shellescape(filename), filename)
end

--- Delombok a range of lines from the current file
---@param line1 integer Start line (1-based)
---@param line2 integer End line (1-based)
function M.delombok_range(line1, line2)
    local filename = vim.fn.expand('%:p')
    if filename == '' then
        util.notify('No file open', vim.log.levels.ERROR)
        return
    end

    if config.options.auto_save and vim.bo.modified then
        vim.cmd('write')
    end

    -- Extract selected lines and write to a temp file
    local lines = vim.api.nvim_buf_get_lines(0, line1 - 1, line2, false)
    local tmpfile = vim.fn.tempname() .. '.java'
    vim.fn.writefile(lines, tmpfile)

    -- Use the temp file for delombok, then clean up
    local lombok_jar = finder.find(config.options.lombok_jar)
    if not lombok_jar then
        util.notify(
            'Lombok jar not found. Set `lombok_jar` in setup() or install Lombok via Gradle/Maven.',
            vim.log.levels.ERROR
        )
        vim.fn.delete(tmpfile)
        return
    end

    local cmd = string.format('java -jar %s delombok -p %s',
        vim.fn.shellescape(lombok_jar),
        vim.fn.shellescape(tmpfile)
    )

    util.notify('Running delombok on selection...', vim.log.levels.INFO)

    local stderr_lines = {}

    vim.fn.jobstart(cmd, {
        stdout_buffered = true,
        stderr_buffered = true,
        on_stdout = function(_, data)
            if data then
                vim.schedule(function()
                    show_result(data, filename)
                end)
            end
        end,
        on_stderr = function(_, data)
            if data then
                for _, line in ipairs(data) do
                    if line ~= '' then
                        table.insert(stderr_lines, line)
                    end
                end
            end
        end,
        on_exit = function(_, code)
            vim.schedule(function()
                vim.fn.delete(tmpfile)
                if code ~= 0 then
                    local msg = 'Delombok exited with code ' .. code
                    if #stderr_lines > 0 then
                        msg = msg .. '\n' .. table.concat(stderr_lines, '\n')
                    end
                    util.notify(msg, vim.log.levels.ERROR)
                elseif #stderr_lines > 0 then
                    util.notify(
                        'Delombok warnings:\n' .. table.concat(stderr_lines, '\n'),
                        vim.log.levels.WARN
                    )
                end
            end)
        end,
    })
end

--- Close the delombok output buffer and window
function M.close_delombok_buf()
    if is_win_valid() then
        vim.api.nvim_win_close(delombok_win, true)
        delombok_win = nil
    end
    if is_buf_valid() then
        vim.api.nvim_buf_delete(delombok_buf, { force = true })
        delombok_buf = nil
    end
end

return M
