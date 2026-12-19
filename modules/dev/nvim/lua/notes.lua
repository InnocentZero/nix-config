MiniDeps.add("3rd/image.nvim")
MiniDeps.now(function() require("image").setup() end)

MiniDeps.add("InnocentZero/nix-comment-markdown")
MiniDeps.now(
  function() require("nix_comment_markdown").setup({ images = true }) end
)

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

vim.api.nvim_create_user_command("ZkNewPrivateNote", function()
  vim.ui.input({ prompt = "Enter note title: " }, function(title)
    if not title or title == "" then return end
    require("zk").new({ group = "private", dir = "private", title = title })
  end)
end, { desc = "Create a private zk note" })
