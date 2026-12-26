-- =============================================================================
-- Autocommands
-- =============================================================================

local autocmd = vim.api.nvim_create_autocmd

-- Briefly highlight yanked text
autocmd("TextYankPost", {
    group = vim.api.nvim_create_augroup("kickstart-highlight-yank", { clear = true }),
    callback = function()
        vim.hl.on_yank()
    end,
})

-- Strip trailing whitespace in Markdown files before writing
autocmd("BufWritePre", {
    pattern = "*.md",
    callback = function()
        local save_cursor = vim.fn.getpos(".")
        vim.cmd([[%s/\s\+$//e]])
        vim.fn.setpos(".", save_cursor)
    end,
})

-- Enable spellcheck and soft wrapping in Markdown buffers
autocmd("FileType", {
    pattern = "markdown",
    command = "setlocal spell wrap",
})

-- Keep window-local working directory synced to the active file's folder
autocmd({ "BufEnter", "BufWinEnter" }, {
    callback = function()
        local file = vim.api.nvim_buf_get_name(0)
        if file ~= "" and vim.fn.filereadable(file) == 1 then
            local dir = vim.fn.fnamemodify(file, ":h")
            vim.cmd("lcd " .. vim.fn.fnameescape(dir))
        end
    end,
})

-- Open help splits on the far right
autocmd("FileType", {
    pattern = "help",
    command = "wincmd L",
})
