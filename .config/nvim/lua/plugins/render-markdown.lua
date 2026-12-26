-- Rich in-buffer Markdown rendering with Camellia-matched highlight overrides
local colors = {
    bg        = "#1A1B1F",
    bg_mid    = "#202124",
    bg_light  = "#2A2B2F",
    grey_dark = "#3B3C3F",
    grey      = "#7F8083",
    fg        = "#DADBDD",
    beige     = "#CBB6A0",
    red       = "#D04A3B",
    pink      = "#C75465",
    orange    = "#D37838",
    gold      = "#D9A72C",
    lime      = "#65AD5F",
    teal      = "#5BCBB2",
    blue      = "#4993C6",
    violet    = "#8F63CC",
}

local function apply_highlights()
    local set_hl = vim.api.nvim_set_hl

    -- Headings H1..H6
    local heading_colors = { colors.red, colors.orange, colors.gold, colors.lime, colors.blue, colors.violet }
    for level, fg in ipairs(heading_colors) do
        set_hl(0, "RenderMarkdownH" .. level, { fg = fg })
        set_hl(0, "RenderMarkdownH" .. level .. "Bg", { bg = colors.bg_light })
    end

    -- Code blocks & inline code
    set_hl(0, "RenderMarkdownCode",         { bg = colors.bg_mid })
    set_hl(0, "RenderMarkdownCodeInfo",     { fg = colors.grey, bg = colors.bg_mid })
    set_hl(0, "RenderMarkdownCodeBorder",   { bg = colors.bg_mid })
    set_hl(0, "RenderMarkdownCodeFallback", { fg = colors.fg })
    set_hl(0, "RenderMarkdownCodeInline",   { bg = colors.grey_dark, fg = colors.beige })

    -- Blockquotes 1..6
    local quote_colors = { colors.blue, colors.violet, colors.teal, colors.pink, colors.gold, colors.lime }
    for level, fg in ipairs(quote_colors) do
        set_hl(0, "RenderMarkdownQuote" .. level, { fg = fg })
    end

    -- Lists, rules, math & links
    set_hl(0, "RenderMarkdownBullet",      { fg = colors.beige })
    set_hl(0, "RenderMarkdownDash",        { fg = colors.grey })
    set_hl(0, "RenderMarkdownSign",        { bg = colors.bg })
    set_hl(0, "RenderMarkdownMath",        { fg = colors.teal })
    set_hl(0, "RenderMarkdownIndent",      { fg = colors.grey_dark })
    set_hl(0, "RenderMarkdownHtmlComment", { fg = colors.grey })
    set_hl(0, "RenderMarkdownLink",        { fg = colors.blue })
    set_hl(0, "RenderMarkdownLinkTitle",   { fg = colors.blue, underline = true })
    set_hl(0, "RenderMarkdownWikiLink",    { fg = colors.teal })

    -- Checkboxes, tables & callout diagnostics
    set_hl(0, "RenderMarkdownUnchecked", { fg = colors.grey })
    set_hl(0, "RenderMarkdownChecked",   { fg = colors.lime })
    set_hl(0, "RenderMarkdownTodo",      { fg = colors.gold })
    set_hl(0, "RenderMarkdownTableHead", { fg = colors.fg, bold = true })
    set_hl(0, "RenderMarkdownTableRow",  { fg = colors.fg })
    set_hl(0, "RenderMarkdownSuccess",   { fg = colors.lime })
    set_hl(0, "RenderMarkdownInfo",      { fg = colors.blue })
    set_hl(0, "RenderMarkdownHint",      { fg = colors.teal })
    set_hl(0, "RenderMarkdownWarn",      { fg = colors.gold })
    set_hl(0, "RenderMarkdownError",     { fg = colors.red })
end

return {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    opts = {
        enabled = true,
        completions = { lsp = { enabled = true } },
    },
    config = function(_, opts)
        require("render-markdown").setup(opts)
        apply_highlights()
        vim.api.nvim_create_autocmd("ColorScheme", {
            group = vim.api.nvim_create_augroup("RenderMarkdownTheme", { clear = true }),
            callback = apply_highlights,
        })
    end,
}
