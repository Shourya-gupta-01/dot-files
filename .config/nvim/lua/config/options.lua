-- =============================================================================
-- Core Editor Options
-- =============================================================================

local opt = vim.opt
local cmd = vim.cmd

vim.g.have_nerd_font = true

-- Active colorscheme (custom muted Camellia palette)
cmd.colorscheme("camellia")

-- -----------------------------------------------------------------------------
-- UI & Appearance
-- -----------------------------------------------------------------------------
opt.number = true
opt.numberwidth = 2
opt.relativenumber = true
opt.cursorline = true
opt.signcolumn = "yes"
opt.termguicolors = true
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.showmode = false
opt.cmdheight = 1
opt.winborder = "rounded"
opt.conceallevel = 0
opt.concealcursor = "nc"

-- -----------------------------------------------------------------------------
-- Tabs, Indentation & Wrapping
-- -----------------------------------------------------------------------------
opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.smartindent = true
opt.autoindent = true
opt.wrap = false
opt.breakindent = true

-- -----------------------------------------------------------------------------
-- Search
-- -----------------------------------------------------------------------------
opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = true
opt.incsearch = true
opt.inccommand = "split"

-- -----------------------------------------------------------------------------
-- Files, Undo & Clipboard
-- -----------------------------------------------------------------------------
opt.swapfile = false
opt.backup = false
opt.undofile = true
opt.autoread = true
opt.mouse = "a"
opt.clipboard = "unnamedplus"

-- -----------------------------------------------------------------------------
-- Timing, Splits & Whitespace Display
-- -----------------------------------------------------------------------------
opt.updatetime = 300
opt.timeoutlen = 1000
opt.splitright = true
opt.splitbelow = true
opt.equalalways = true
opt.confirm = true

opt.showbreak = "↪ "
opt.list = true
opt.listchars = {
    tab = "» ",
    trail = "·",
    nbsp = "␣",
}

vim.api.nvim_set_hl(0, "HighlightUndo", { bg = "#2d3a2d" })
