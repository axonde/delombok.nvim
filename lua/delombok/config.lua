local M = {}

---@class delombok.KeymapConfig
---@field delombok_file? string Keymap to delombok current file (normal mode)
---@field delombok_range? string Keymap to delombok selected range (visual mode)
---@field close? string Keymap to close delombok buffer

---@class delombok.Config
---@field lombok_jar? string Explicit path to lombok.jar (skips auto-detection)
---@field auto_save? boolean Save file before running delombok (default: true)
---@field split? "vsplit"|"split"|"tab"|"float" How to open the delombok output buffer
---@field float_opts? delombok.FloatOpts Options for floating window (when split = "float")
---@field reuse_buf? boolean Reuse existing delombok buffer instead of creating new ones
---@field notify? boolean Show notification messages
---@field keymaps? delombok.KeymapConfig

---@class delombok.FloatOpts
---@field width? number Width ratio (0.0 - 1.0) of the editor
---@field height? number Height ratio (0.0 - 1.0) of the editor
---@field border? string Border style for the floating window

---@type delombok.Config
M.defaults = {
    lombok_jar = nil,
    auto_save = true,
    split = 'vsplit',
    float_opts = {
        width = 0.8,
        height = 0.8,
        border = 'rounded',
    },
    reuse_buf = true,
    notify = true,
    keymaps = {
        delombok_file = nil,  -- e.g. '<leader>dl'
        delombok_range = nil, -- e.g. '<leader>dl'
        close = nil,          -- e.g. '<leader>dc'
    },
}

---@type delombok.Config
M.options = {}

---@param opts? delombok.Config
function M.setup(opts)
    M.options = vim.tbl_deep_extend('force', {}, M.defaults, opts or {})
end

return M
