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
  local clues = {
    { mode = "n", keys = "<Leader>j", desc = "+jj" },
    { mode = { "n", "v" }, keys = "<Leader>b", desc = "+buffer" },
    { mode = { "n", "v" }, keys = "<Leader>l", desc = "+lsp" },
    { mode = { "n", "v" }, keys = "<Leader>t", desc = "+toggles" },
    { mode = { "n", "v" }, keys = "<Leader>tl", desc = "+lsp-toggles" },
    { mode = { "n", "v" }, keys = "<Leader>w", desc = "+window" },
  }
  MiniClue.setup({
    clues = clues,
    triggers = {
      { mode = { "n", "v" }, keys = "<leader>", desc = "Leader" },
      { mode = { "n", "v" }, keys = "z", desc = "fold" },
      { mode = { "n", "v" }, keys = "[", desc = "GotoBack" },
      { mode = { "n", "v" }, keys = "]", desc = "GotoForward" },
      { mode = { "n", "v" }, keys = "m", desc = "Match" },
    },
  })
end)

local keydel = function(mode, lhs) pcall(vim.keymap.del, mode, lhs, {}) end
for _, key in ipairs({
  "[A",
  "[a",
  "[B",
  "[b",
  "[D",
  "[d",
  "[H",
  "[h",
  "[L",
  "[l",
  "[Q",
  "[q",
  "[T",
  "[t",
  "[<C-Q>",
  "[<C-T>",
  "[<C-L>",
  "[<Space>",
  "]A",
  "]a",
  "]B",
  "]b",
  "]D",
  "]d",
  "]H",
  "]h",
  "]L",
  "]l",
  "]Q",
  "]q",
  "]T",
  "]t",
  "]<C-Q>",
  "]<C-T>",
  "]<C-L>",
  "]<Space>",
}) do
  keydel("n", key)
end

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

setkey("n", "<Esc>", ":nohlsearch<CR><Esc>", { silent = true })

local function completion_key(key, popup_key, direction)
  setkey("i", key, function()
    if vim.fn.pumvisible() == 1 then return popup_key end
    if direction and vim.snippet.active({ direction = direction }) then
      return ("<Cmd>lua vim.snippet.jump(%d)<CR>"):format(direction)
    end
    return key
  end, { expr = true })
end

completion_key("<Tab>", "<C-n>", 1)
completion_key("<S-Tab>", "<C-p>", -1)
completion_key("<CR>", "<C-y>")

setkey({ "n", "v" }, "mm", "%", { desc = "goto matching parens", remap = true })

setkey("n", "H", ":bprevious<CR>", { desc = "Prev buffer" })
setkey("n", "L", ":bnext<CR>", { desc = "Next buffer" })
setkey("n", "U", "<C-r>", { desc = "Redo" })

setkey(
  { "n", "v" },
  "<leader><leader>",
  ":Pick files<CR>",
  { desc = "Find files" }
)
setkey({ "n", "v" }, "<leader>/", ":Pick grep_live<CR>", { desc = "Live grep" })
setkey(
  { "n", "v" },
  "<leader>bb",
  ":Pick buffers<CR>",
  { desc = "Pick buffers" }
)
setkey(
  { "n", "v" },
  "<leader>bd",
  function() require("mini.bufremove").wipeout() end,
  { desc = "Delete buffer, keep split" }
)
setkey({ "n", "v" }, "<leader>br", ":e<CR>", { desc = "Refresh buffer" })

setkey("n", "<leader>jj", "<Cmd>J<CR>", { desc = "jj status" })
setkey("n", "<leader>jd", "<Cmd>Jvdiffsplit @<CR>", { desc = "jj split diff" })
setkey("n", "<leader>jb", "<Cmd>Jblame<CR>", { desc = "jj annotate" })

setkey(
  { "n", "v" },
  "<leader>f",
  function() require("mini.files").open() end,
  { desc = "Open Filebrowser" }
)

setkey(
  "n",
  "<leader>tm",
  "<Cmd>Markview toggle<CR>",
  { desc = "Toggle Markview" }
)

setkey({ "n", "v" }, "<leader>tli", function()
  local filter = { bufnr = vim.api.nvim_get_current_buf() }
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
end, { desc = "Toggle inlay" })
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
  { desc = "change window height" }
)

setkey({ "n", "v" }, "<leader>x", "q:", { desc = "Execute command" })

local todo_pattern = [[\C\<\%(FIXME\|HACK\|TODO\|NOTE\|WARN\|XXX\)\>[^:]*:]]
setkey(
  { "n", "v" },
  "]t",
  function() vim.fn.search(todo_pattern, "W") end,
  { desc = "next todo" }
)
setkey(
  { "n", "v" },
  "[t",
  function() vim.fn.search(todo_pattern, "bW") end,
  { desc = "prev todo" }
)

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
