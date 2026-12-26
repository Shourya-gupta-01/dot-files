-- Integrated terminal tabs (toggled with Ctrl-`)
return {
    "akinsho/toggleterm.nvim",
    version = "*",
    config = function()
        require("toggleterm").setup({
            open_mapping = [[<c-`>]],
            direction = "tab",
            float_opts = {
                border = "curved",
            },
        })
    end,
}
