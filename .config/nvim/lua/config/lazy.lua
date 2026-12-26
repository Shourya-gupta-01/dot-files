-- =============================================================================
-- Plugin Manager Configuration (lazy.nvim)
-- =============================================================================

require("lazy").setup({
    -- Core utilities, completion & LSP
    { import = "plugins.core" },
    { import = "plugins.cmp" },
    { import = "plugins.lsp" },
    { import = "plugins.treesitter" },
    { import = "plugins.treesj" },

    -- Navigation, UI & terminal
    { import = "plugins.dashboard" },
    { import = "plugins.barbar" },
    { import = "plugins.lualine" },
    { import = "plugins.oil" },
    { import = "plugins.telescope" },
    { import = "plugins.flash" },
    { import = "plugins.outline" },
    { import = "plugins.toggleterm" },
    { import = "plugins.lazygit" },

    -- Notes, markdown & domain plugins
    { import = "plugins.obsidian" },
    { import = "plugins.render-markdown" },
    { import = "plugins.arduino" },
    { import = "plugins.pokemon" },

    install = { colorscheme = { "camellia" } },
    lockfile = false,
})
