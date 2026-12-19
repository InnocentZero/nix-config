local capabilities = require("mini.completion").get_lsp_capabilities()

-- Rustaceanvim reads this configuration when it loads.
vim.g.rustaceanvim = {
  tools = {
    float_win_config = {
      border = "rounded",
    },
  },
  server = {
    capabilities = capabilities,
    on_attach = function(client, bufnr)
      if client:supports_method("textDocument/inlayHint") then
        vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
      end
    end,
    default_settings = {
      ["rust-analyzer"] = {
        assist = { preferSelf = true },
        cargo = {
          buildScripts = { enable = true },
        },
        check = {
          command = "clippy",
        },
        completion = {
          hideDeprecated = true,
        },
        diagnostics = {
          enable = true,
          experimental = { enable = true },
        },
        hover = {
          memoryLayout = { niches = true },
        },
        inlayHints = {
          bindingModeHints = { enable = false },
          chainingHints = { enable = true },
          closingBraceHints = { minLines = 25 },
          closureReturnTypeHints = { enable = "with_block" },
          lifetimeElisionHints = { enable = "skip_trivial" },
          parameterHints = { enable = true },
          typeHints = { enable = true },
        },
        procMacro = {
          enable = true,
        },
      },
    },
  },
  dap = { adapter = false, autoload_configurations = false },
}

MiniDeps.add("mrcjkb/rustaceanvim")

MiniDeps.add("saecki/crates.nvim")
MiniDeps.now(
  function()
    require("crates").setup({
      lsp = {
        enabled = true,
        actions = true,
        completion = true,
        hover = true,
      },
      completion = {
        crates = {
          enabled = true,
        },
      },
    })
  end
)

-- Testing (neotest + rustaceanvim's built-in Rust adapter)
MiniDeps.add({
  source = "nvim-neotest/neotest",
  depends = { "nvim-neotest/nvim-nio" },
})

MiniDeps.later(
  function()
    require("neotest").setup({
      adapters = {
        require("rustaceanvim.neotest"),
      },
    })
  end
)
