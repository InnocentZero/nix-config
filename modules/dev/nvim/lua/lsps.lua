local completion = require("mini.completion")
completion.setup()
local capabilities = completion.get_lsp_capabilities()

MiniDeps.later(function()
  if vim.fn.executable("nu") == 1 then
    vim.lsp.config("nushell", {
      cmd = { "nu", "--lsp" },
      capabilities = capabilities,
      filetypes = { "nu" },
      root_dir = function(bufnr, on_dir)
        on_dir(
          vim.fs.root(bufnr, { ".jj", ".git" })
            or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
        )
      end,
    })
    vim.lsp.enable("nushell")
  end
end)
