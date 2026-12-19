MiniDeps.add("stevearc/conform.nvim")
MiniDeps.later(function()
  local conform = require("conform")

  conform.setup({
    log_level = vim.log.levels.ERROR,
    notify_on_error = true,
    formatters_by_ft = {
      lua = { "stylua" },
      rust = { "rustfmt", lsp_format = "fallback" },
      nu = { "topiary_nu" },
      html = { "topiary_html" },
      css = { "topiary_css" },
      javascript = { "topiary_javascript" },
      json = { "topiary_json" },
      markdown = { "topiary_markdown" },
      typst = { "typstyle" },
      nix = { "nixfmt" },
    },
  })

  conform.formatters.stylua = {
    append_args = {
      "--column-width",
      "80",
      "--indent-type",
      "Spaces",
      "--indent-width",
      "2",
      "--collapse-simple-statement",
      "Always",
    },
  }

  for _, lang in ipairs({ "nu", "html", "css", "javascript", "json" }) do
    conform.formatters["topiary_" .. lang] = {
      command = "topiary",
      args = { "format", "--language", lang },
    }
  end

  conform.formatters.topiary_markdown = {
    command = "topiary-markdown",
    stdin = true,
  }

  conform.formatters.nixfmt = {
    prepend_args = { "--width", "80", "-" },
  }
end)
