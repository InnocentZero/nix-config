MiniDeps.add({
  source = "nvim-treesitter/nvim-treesitter",
  hooks = { post_checkout = function() vim.cmd("TSUpdate") end },
})
MiniDeps.now(function()
  vim.api.nvim_create_autocmd("User", {
    pattern = "TSUpdate",
    callback = function()
      require("nvim-treesitter.parsers").comment = {
        install_info = {
          url = "https://github.com/OXY2DEV/tree-sitter-comment",
          branch = "main",
          queries = "queries/",
        },
      }
    end,
  })

  local treesitters = {
    "lua",
    "rust",
    "bash",
    "vim",
    "vimdoc",
    "markdown",
    "markdown_inline",
    "comment",
    "latex",
    "typst",
    "nu",
    "nix",
  }

  local ts = require("nvim-treesitter")
  ts.install(treesitters)

  -- Replace stsewd/tree-sitter-comment if it was previously installed
  if pcall(vim.treesitter.query.parse, "comment", "(source) @test") then
    ts.install({ "comment" }, { force = true })
  end

  vim.api.nvim_create_autocmd({ "BufEnter", "FileType" }, {
    pattern = treesitters,
    callback = function(args)
      local ft = vim.bo[args.buf].filetype
      if vim.tbl_contains(treesitters, ft) then
        vim.treesitter.start(args.buf)
      end
    end,
  })
end)

MiniDeps.add({
  source = "nvim-treesitter/nvim-treesitter-textobjects",
  checkout = "main",
})
MiniDeps.later(
  function()
    require("nvim-treesitter-textobjects").setup({
      move = {
        set_jumps = true,
      },
    })
  end
)
