MiniDeps.later(
  function()
    require("mini.pairs").setup({
      modes = { insert = true, command = true, terminal = false },
    })
  end
)

MiniDeps.later(function() require("mini.bufremove").setup() end)

MiniDeps.later(function()
  local MiniClue = require("mini.clue")
  MiniClue.setup({
    clues = {
      { mode = { "n", "v" }, keys = "<Leader>g", desc = "+git" },
      { mode = { "n", "v" }, keys = "<Leader>b", desc = "+buffer" },
      { mode = { "n", "v" }, keys = "<Leader>l", desc = "+lsp" },
      { mode = { "n", "v" }, keys = "<Leader>t", desc = "+toggles" },
      { mode = { "n", "v" }, keys = "<Leader>tl", desc = "+lsp-toggles" },
      { mode = { "n", "v" }, keys = "<Leader>w", desc = "+window" },
    },
    triggers = {
      { mode = { "n", "v" }, keys = "<leader>", desc = "Leader" },
      { mode = { "n", "v" }, keys = "z", desc = "fold" },
      { mode = { "n", "v" }, keys = "[", desc = "GotoBack" },
      { mode = { "n", "v" }, keys = "]", desc = "GotoForward" },
      { mode = { "n", "v" }, keys = "m", desc = "Match" },
    },
  })
end)

local keydel = vim.keymap.del
keydel("n", "[A", {})
keydel("n", "[a", {})
keydel("n", "[B", {})
keydel("n", "[b", {})
keydel("n", "[D", {})
keydel("n", "[d", {})
keydel("n", "[H", {})
keydel("n", "[h", {})
keydel("n", "[L", {})
keydel("n", "[l", {})
keydel("n", "[Q", {})
keydel("n", "[q", {})
keydel("n", "[T", {})
keydel("n", "[t", {})
keydel("n", "[<C-Q>", {})
keydel("n", "[<C-T>", {})
keydel("n", "[<C-L>", {})
keydel("n", "[<Space>", {})

keydel("n", "]A", {})
keydel("n", "]a", {})
keydel("n", "]B", {})
keydel("n", "]b", {})
keydel("n", "]D", {})
keydel("n", "]d", {})
keydel("n", "]H", {})
keydel("n", "]h", {})
keydel("n", "]L", {})
keydel("n", "]l", {})
keydel("n", "]Q", {})
keydel("n", "]q", {})
keydel("n", "]T", {})
keydel("n", "]t", {})
keydel("n", "]<C-Q>", {})
keydel("n", "]<C-T>", {})
keydel("n", "]<C-L>", {})
keydel("n", "]<Space>", {})

-- Actual keybinds
-- Not able to configure them outside of here, so let this be
MiniDeps.later(
  function()
    require("mini.surround").setup({
      mappings = {
        add = "ms",
        delete = "",
        find = "",
        find_left = "",
        highlight = "",
        replace = "",

        suffix_last = "",
        suffix_next = "",
      },
    })
  end
)

local setkey = vim.keymap.set

vim.keymap.set("n", "<Esc>", ":nohlsearch<CR><Esc>", { silent = true })
-- Next completion / snippet jump with Tab
vim.keymap.set("i", "<Tab>", function()
  if vim.fn.pumvisible() == 1 then return "<C-n>" end
  if vim.snippet.active({ direction = 1 }) then
    return "<Cmd>lua vim.snippet.jump(1)<CR>"
  end
  return "<Tab>"
end, { expr = true })

-- Previous completion / snippet jump with Shift+Tab
vim.keymap.set("i", "<S-Tab>", function()
  if vim.fn.pumvisible() == 1 then return "<C-p>" end
  if vim.snippet.active({ direction = -1 }) then
    return "<Cmd>lua vim.snippet.jump(-1)<CR>"
  end
  return "<S-Tab>"
end, { expr = true })

-- Accept selected completion item with Enter, otherwise insert a newline
vim.keymap.set("i", "<CR>", function()
  if
    vim.fn.pumvisible() == 1
    and vim.fn.complete_info({ "selected" }).selected ~= -1
  then
    return "<C-y>"
  end
  return "<CR>"
end, { expr = true })

setkey({ "n", "v" }, "mm", "%", { desc = "goto matching parens", remap = true })

setkey("n", "H", ":bprevious<CR>", { desc = "Prev buffer" })
setkey("n", "L", ":bnext<CR>", { desc = "Next buffer" })
setkey("n", "U", "<C-r>", { desc = "Next buffer" })

setkey(
  { "n", "v" },
  "<leader><leader>",
  ":Pick files<CR>",
  { desc = "Find files" }
)
setkey(
  { "n", "v" },
  "<leader>bb",
  ":Pick buffers<CR>",
  { desc = "Pick buffers" }
)
setkey({ "n", "v" }, "<leader>bd", ":bwipeout<CR>", { desc = "Delete buffer" })
setkey({ "n", "v" }, "<leader>br", ":e<CR>", { desc = "Refresh buffer" })

setkey(
  { "n", "v" },
  "<leader>gb",
  ":vertical Git blame -- %<CR>",
  { desc = "git blame" }
)
setkey(
  { "n", "v" },
  "<leader>gg",
  function() require("neogit").open({ kind = "split" }) end,
  { desc = "open neogit" }
)

setkey(
  { "n", "v" },
  "<leader>f",
  require("mini.files").open,
  { desc = "Open Filebrowser" }
)

setkey(
  { "n", "v" },
  "<leader>tli",
  function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled()) end,
  { desc = "Toggle inlay" }
)
setkey(
  { "n", "v" },
  "<leader>tld",
  function() vim.diagnostic.enable(not vim.diagnostic.is_enabled()) end,
  { desc = "Toggle diagnostics" }
)

setkey(
  { "n", "v" },
  "<leader>wv",
  ":vsplit<CR>",
  { desc = "new vertical window" }
)
setkey(
  { "n", "v" },
  "<leader>wb",
  ":split<CR>",
  { desc = "new horizontal window" }
)
setkey({ "n", "v" }, "<leader>wh", "<C-w>h", { desc = "left window" })
setkey({ "n", "v" }, "<leader>wj", "<C-w>j", { desc = "lower window" })
setkey({ "n", "v" }, "<leader>wk", "<C-w>k", { desc = "upper window" })
setkey({ "n", "v" }, "<leader>wl", "<C-w>l", { desc = "right window" })
setkey({ "n", "v" }, "<leader>wq", function()
  local success, _ = pcall(vim.api.nvim_win_close, 0, false)
  if not success then vim.cmd([[stop]]) end
end, { desc = "close window" })
local WindowResizer = { new = true, new_height = true }
function WindowResizer.start_width()
  if WindowResizer.new then
    vim.notify("Use += to increase width, - to decrease; any other key to stop")
    WindowResizer.new = false
  end

  local function inc()
    vim.cmd("vertical resize +1")
    WindowResizer.start_width()
  end

  local function dec()
    vim.cmd("vertical resize -1")
    WindowResizer.start_width()
  end

  local opts = { noremap = true, nowait = true }
  vim.keymap.set("n", "+", inc, opts)
  vim.keymap.set("n", "=", inc, opts)
  vim.keymap.set("n", "-", dec, opts)

  vim.defer_fn(function()
    pcall(vim.keymap.del, "n", "+")
    pcall(vim.keymap.del, "n", "=")
    pcall(vim.keymap.del, "n", "-")
    WindowResizer.new = true
  end, 10000)
end
function WindowResizer.start_height()
  if WindowResizer.new_height then
    vim.notify(
      "Use += to increase height, - to decrease; any other key to stop"
    )
    WindowResizer.new_height = false
  end

  local function inc()
    vim.cmd("horizontal resize +1")
    WindowResizer.start_height()
  end

  local function dec()
    vim.cmd("horizontal resize -1")
    WindowResizer.start_height()
  end

  local opts = { noremap = true, nowait = true }
  vim.keymap.set("n", "+", inc, opts)
  vim.keymap.set("n", "=", inc, opts)
  vim.keymap.set("n", "-", dec, opts)

  vim.defer_fn(function()
    pcall(vim.keymap.del, "n", "+")
    pcall(vim.keymap.del, "n", "=")
    pcall(vim.keymap.del, "n", "-")
    WindowResizer.new_height = true
  end, 10000)
end
setkey(
  { "n", "v" },
  "<leader>w=",
  WindowResizer.start_width,
  { desc = "change window width" }
)
setkey(
  { "n", "v" },
  "<leader>w+",
  WindowResizer.start_height,
  { desc = "change window width" }
)

setkey({ "n", "v" }, "<leader>x", "q:", { desc = "Execute command" })

local next_hunk = function() MiniDiff.goto_hunk("next") end
setkey({ "n", "v" }, "]g", next_hunk, { desc = "next hunk" })
local prev_hunk = function() MiniDiff.goto_hunk("prev") end
setkey({ "n", "v" }, "[g", prev_hunk, { desc = "prev hunk" })
local todo_pattern = [[\C\<\%(FIXME\|HACK\|TODO\|NOTE\|WARN\|XXX\)\>[^:]*:]]
local next_todo = function() vim.fn.search(todo_pattern, "W") end
setkey({ "n", "v" }, "]t", next_todo, { desc = "next todo" })
local prev_todo = function() vim.fn.search(todo_pattern, "bW") end
setkey({ "n", "v" }, "[t", prev_todo, { desc = "prev todo" })
setkey(
  { "n", "v" },
  "[d",
  function() vim.diagnostic.jump({ count = -1 }) end,
  { desc = "prev diagnostic" }
)
setkey(
  { "n", "v" },
  "]d",
  function() vim.diagnostic.jump({ count = 1 }) end,
  { desc = "next diagnostic" }
)

setkey(
  { "n", "v" },
  "<leader>la",
  vim.lsp.buf.code_action,
  { desc = "code actions" }
)
setkey(
  { "n", "v" },
  "<leader>lr",
  vim.lsp.buf.rename,
  { desc = "rename symbol" }
)
setkey(
  { "n", "v" },
  "<leader>lR",
  vim.lsp.buf.references,
  { desc = "find references" }
)
setkey(
  { "n", "v" },
  "<leader>li",
  vim.lsp.buf.implementation,
  { desc = "find implementations" }
)
setkey(
  { "n", "v" },
  "<leader>lt",
  vim.lsp.buf.type_definition,
  { desc = "find type" }
)
setkey(
  { "n", "v" },
  "<leader>ld",
  vim.lsp.buf.definition,
  { desc = "find definition" }
)
setkey(
  { "n", "v" },
  "<leader>le",
  vim.diagnostic.open_float,
  { desc = "see diagnostics" }
)
setkey({ "n", "v" }, "<leader>lc", "gc", { desc = "comment", remap = true })
