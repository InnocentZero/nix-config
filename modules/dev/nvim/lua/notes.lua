MiniDeps.add("OXY2DEV/markview.nvim")

MiniDeps.now(function()
  require("markview").setup({
    experimental = {
      fancy_comments = true,
    },
    preview = {
      hybrid_modes = { "n" },
      linewise_hybrid_mode = true,
      edit_range = { 2, 2 },
      max_buf_lines = 2500,
      condition = function(buffer)
        if vim.bo[buffer].buftype ~= "" or vim.bo[buffer].filetype == "nix" then
          return false
        end
        local ok, parser = pcall(vim.treesitter.get_parser, buffer)
        return ok and parser ~= nil
      end,
    },
    markdown = {
      list_items = {
        marker_plus = {
          text = "◇",
        },
      },
      headings = {
        heading_1 = {
          sign = "",
        },
        heading_2 = {
          sign = "",
        },
        heading_3 = {
          sign = "",
        },
        heading_4 = {
          sign = "",
        },
        heading_5 = {
          sign = "",
        },
        heading_6 = {
          sign = "",
        },
      },
    },
  })
end)

MiniDeps.add("zk-org/zk-nvim")
MiniDeps.later(
  function()
    require("zk").setup({
      picker = "minipick",
      lsp = {
        config = {
          name = "zk",
          cmd = { "zk", "lsp" },
          filetypes = { "markdown" },
        },
        auto_attach = {
          enabled = true,
        },
      },
    })
  end
)

MiniDeps.add("3rd/image.nvim")
MiniDeps.now(function() require("image").setup() end)

MiniDeps.add("InnocentZero/nix-comment-markdown")
MiniDeps.now(
  function() require("nix_comment_markdown").setup({ images = true }) end
)
