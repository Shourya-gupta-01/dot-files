-- =============================================================================
-- Neovim Entry Point
-- =============================================================================

-- Core keymaps, editor options, and autocommands (load before plugins so leader is set)
require("config.keymap")
require("config.options")
require("config.autocmds")

-- Bootstrap lazy.nvim plugin manager if not already installed
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
    vim.fn.system({
        "git",
        "clone",
        "--filter=blob:none",
        "--branch=stable",
        "https://github.com/folke/lazy.nvim.git",
        lazypath,
    })
end
vim.opt.rtp:prepend(lazypath)

-- Load plugin specifications from lua/plugins/
require("config.lazy")
