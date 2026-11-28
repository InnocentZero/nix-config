MiniDeps.later(
  function()
    table.insert(
      MiniClue.config.clues,
      { mode = { "n", "v" }, keys = "<Leader>o", desc = "+org" }
    )
  end
)

local setkey = vim.keymap.set

setkey(
  { "n" },
  "<leader>of",
  function() require("zk").edit() end,
  { desc = "Find note" }
)
setkey({ "n" }, "<leader>on", function()
  vim.ui.input(
    { prompt = "Enter note title: " },
    function(input)
      require("zk").new({
        group = "private",
        dir = "private",
        title = input,
      })
    end
  )
end, { desc = "New note" })
setkey(
  { "v" },
  "<leader>ol",
  ":ZkInsertLinkAtSelection<CR>",
  { desc = "Link note" }
)
setkey(
  { "n" },
  "<leader>oj",
  function() require("zk").new({ group = "journal", dir = "journal" }) end,
  { desc = "New journal" }
)

local prev_func = function()
  require("nvim-treesitter-textobjects.move").goto_previous_start(
    "@function.outer",
    "textobjects"
  )
end
setkey({ "n", "x", "o" }, "[f", prev_func, { desc = "prev function" })

local next_func = function()
  require("nvim-treesitter-textobjects.move").goto_next_start(
    "@function.outer",
    "textobjects"
  )
end
setkey({ "n", "x", "o" }, "]f", next_func, { desc = "next function" })

setkey(
  { "n", "v" },
  "<leader>lf",
  function() require("conform").format() end,
  { desc = "format" }
)
