local capabilities = require("mini.completion").get_lsp_capabilities()

MiniDeps.later(function()
  if vim.fn.executable("tinymist") == 1 then
    vim.lsp.config("tinymist", {
      cmd = { "tinymist" },
      capabilities = capabilities,
      filetypes = { "typst" },
      root_markers = { ".jj", ".git" },
    })
    vim.lsp.enable("tinymist")
  end
end)
