local config = require('delombok.config')
local runner = require('delombok.runner')

local M = {}

--- Setup delombok.nvim with user options
---@param opts? delombok.Config
function M.setup(opts)
    config.setup(opts)

    -- Register commands
    vim.api.nvim_create_user_command('Delombok', function(cmd_opts)
        if cmd_opts.range > 0 then
            runner.delombok_range(cmd_opts.line1, cmd_opts.line2)
        else
            runner.delombok_file()
        end
    end, {
        range = true,
        desc = 'Run delombok on the current file or selected range',
    })

    vim.api.nvim_create_user_command('DelombokClose', function()
        runner.close_delombok_buf()
    end, {
        desc = 'Close the delombok output buffer',
    })

    -- Register keymaps
    local keymaps = config.options.keymaps
    if keymaps.delombok_file then
        vim.keymap.set('n', keymaps.delombok_file, '<cmd>Delombok<cr>', {
            desc = 'Delombok current file',
        })
    end
    if keymaps.delombok_range then
        vim.keymap.set('v', keymaps.delombok_range, ':Delombok<cr>', {
            desc = 'Delombok selected range',
        })
    end
    if keymaps.close then
        vim.keymap.set('n', keymaps.close, '<cmd>DelombokClose<cr>', {
            desc = 'Close delombok buffer',
        })
    end
end

--- Delombok current file (API for programmatic use)
function M.delombok_file()
    runner.delombok_file()
end

--- Delombok range of lines (API for programmatic use)
---@param line1 integer
---@param line2 integer
function M.delombok_range(line1, line2)
    runner.delombok_range(line1, line2)
end

--- Close delombok buffer (API for programmatic use)
function M.close_delombok_buf()
    runner.close_delombok_buf()
end

return M
