vim.g.mapleader = " "
vim.opt.clipboard = "unnamedplus"
vim.opt.expandtab = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.list = true
vim.opt.listchars = { tab = "→ ", trail = "·" }
vim.opt.wrap = false
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.mouse = ""
vim.opt.undofile = true
vim.opt.pumheight = 6
vim.opt.completeopt = "menuone,popup,preinsert"

local state_dir = vim.fn.stdpath("state")
local backup_dir = state_dir .. "/backup"
local swap_dir = state_dir .. "/swap"
vim.fn.mkdir(backup_dir, "p")
vim.fn.mkdir(swap_dir, "p")

vim.opt.backup = true
vim.opt.backupdir = backup_dir .. "//"
vim.opt.directory = swap_dir .. "//"
