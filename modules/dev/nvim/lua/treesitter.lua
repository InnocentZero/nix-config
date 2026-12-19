MiniDeps.now(function()
  MiniDeps.add({
    source = "nvim-treesitter/nvim-treesitter",
    checkout = "main",
    hooks = { post_checkout = function() vim.cmd("TSUpdate") end },
  })

  local languages = {
    "rust",
    "toml",
    "lua",
    "bash",
    "vim",
    "vimdoc",
    "markdown",
    "markdown_inline",
    "latex",
    "typst",
    "nu",
    "nix",
    "json",
    "yaml",
  }

  local highlight = function(buf)
    local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
    if vim.tbl_contains(languages, lang) then
      pcall(vim.treesitter.start, buf)
    end
  end

  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("NeorustHighlight", { clear = true }),
    callback = function(args) highlight(args.buf) end,
  })

  require("nvim-treesitter").install(languages):await(function(err)
    vim.schedule(function()
      if err then
        vim.notify(
          "Parser installation failed: " .. tostring(err),
          vim.log.levels.WARN
        )
      end
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) then highlight(buf) end
      end
    end)
  end)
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
