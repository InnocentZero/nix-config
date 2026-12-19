local setkey = vim.keymap.set

setkey("n", "<leader>of", "<Cmd>ZkNotes<CR>", { desc = "Find note" })
setkey("n", "<leader>on", "<Cmd>ZkNewPrivateNote<CR>", { desc = "New note" })
setkey(
  "x",
  "<leader>ol",
  ":ZkInsertLinkAtSelection<CR>",
  { desc = "Link note" }
)
setkey(
  "n",
  "<leader>oj",
  function() require("zk").new({ group = "journal", dir = "journal" }) end,
  { desc = "New journal" }
)

MiniDeps.later(
  function()
    vim.list_extend(MiniClue.config.clues, {
      { mode = { "n", "v" }, keys = "<Leader>c", desc = "+crates" },
      { mode = { "n", "v" }, keys = "<Leader>T", desc = "+tests" },
      { mode = { "n", "x" }, keys = "<Leader>o", desc = "+notes" },
    })
  end
)

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("rust_nopair_lifetime", {}),
  pattern = "rust",
  callback = function(args)
    vim.keymap.set("i", "'", "'", { buffer = args.buf })
  end,
})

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
  function() require("conform").format({ async = true }) end,
  { desc = "format" }
)

setkey(
  "n",
  "<leader>Tn",
  function() require("neotest").run.run() end,
  { desc = "Test: run nearest" }
)
setkey(
  "n",
  "<leader>Tf",
  function() require("neotest").run.run(vim.api.nvim_buf_get_name(0)) end,
  { desc = "Test: run current file" }
)
setkey("n", "<leader>Ta", function()
  local client = vim.lsp.get_clients({ name = "rust-analyzer", bufnr = 0 })[1]
  if not client or not client.root_dir then
    vim.notify(
      "Open a Rust file and wait for rust-analyzer",
      vim.log.levels.WARN
    )
    return
  end
  -- Neotest only knows about tests rust-analyzer has discovered in each file.
  vim.cmd("botright new")
  vim.fn.jobstart({ "cargo", "test", "--workspace", "--no-fail-fast" }, {
    cwd = client.root_dir,
    term = true,
  })
end, { desc = "Test: run workspace" })
setkey(
  "n",
  "<leader>Tl",
  function() require("neotest").run.run_last() end,
  { desc = "Test: run last" }
)
setkey(
  "n",
  "<leader>To",
  function() require("neotest").output.open({ enter = true }) end,
  { desc = "Test: show output" }
)
setkey(
  "n",
  "<leader>Te",
  function() require("neotest").summary.toggle() end,
  { desc = "Test: toggle summary" }
)
setkey(
  "n",
  "<leader>TS",
  function() require("neotest").run.stop() end,
  { desc = "Test: stop" }
)

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("rustaceanvim_keybinds", {}),
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or client.name ~= "rust-analyzer" then return end

    local rust_key = function(mode, lhs, rhs, desc)
      setkey(mode, lhs, rhs, { buffer = args.buf, desc = desc })
    end

    rust_key(
      "n",
      "K",
      function() vim.cmd.RustLsp({ "hover", "actions" }) end,
      "hover actions"
    )
    rust_key(
      "n",
      "<leader>la",
      function() vim.cmd.RustLsp("codeAction") end,
      "Rust code actions"
    )
    rust_key(
      "n",
      "<leader>lE",
      function() vim.cmd.RustLsp({ "renderDiagnostic", "current" }) end,
      "render rustc diagnostic"
    )
    rust_key(
      "n",
      "<leader>lx",
      function() vim.cmd.RustLsp("explainError") end,
      "explain error"
    )
    rust_key(
      "n",
      "<leader>lm",
      function() vim.cmd.RustLsp("expandMacro") end,
      "expand macro"
    )
    rust_key(
      "n",
      "<leader>lp",
      function() vim.cmd.RustLsp("parentModule") end,
      "parent module"
    )
    rust_key(
      "n",
      "<leader>lC",
      function() vim.cmd.RustLsp("openCargo") end,
      "open Cargo.toml"
    )
    rust_key(
      "n",
      "<leader>lD",
      function() vim.cmd.RustLsp("openDocs") end,
      "open docs.rs"
    )
    rust_key(
      { "n", "v" },
      "<leader>lj",
      function() vim.cmd.RustLsp("joinLines") end,
      "join lines (Rust)"
    )
    rust_key(
      "n",
      "<leader>lK",
      function() vim.cmd.RustLsp({ "moveItem", "up" }) end,
      "move item up"
    )
    rust_key(
      "n",
      "<leader>lJ",
      function() vim.cmd.RustLsp({ "moveItem", "down" }) end,
      "move item down"
    )
    rust_key(
      "n",
      "<leader>lM",
      function() vim.cmd.RustLsp("rebuildProcMacros") end,
      "rebuild proc macros"
    )

    rust_key(
      "n",
      "<leader>Tt",
      function() vim.cmd.RustLsp("testables") end,
      "Test: pick Rust testables"
    )
    rust_key(
      "n",
      "<leader>Tc",
      function() vim.cmd.RustLsp("flyCheck") end,
      "Test: run Clippy"
    )
  end,
})

vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  group = vim.api.nvim_create_augroup("crates_keybinds", {}),
  pattern = "Cargo.toml",
  callback = function(args)
    local crates = require("crates")
    local crate_key = function(mode, lhs, rhs, desc)
      setkey(mode, lhs, rhs, { buffer = args.buf, desc = "Crates: " .. desc })
    end

    crate_key("n", "<leader>ct", crates.toggle, "toggle dependency hints")
    crate_key("n", "<leader>cr", crates.reload, "reload")
    crate_key("n", "<leader>cv", crates.show_versions_popup, "versions")
    crate_key("n", "<leader>cf", crates.show_features_popup, "features")
    crate_key("n", "<leader>cd", crates.show_dependencies_popup, "dependencies")
    crate_key("n", "<leader>cu", crates.update_crate, "update crate")
    crate_key("v", "<leader>cu", crates.update_crates, "update crates")
    crate_key("n", "<leader>ca", crates.update_all_crates, "update all")
    crate_key("n", "<leader>cU", crates.upgrade_crate, "upgrade crate")
    crate_key("v", "<leader>cU", crates.upgrade_crates, "upgrade crates")
    crate_key("n", "<leader>cA", crates.upgrade_all_crates, "upgrade all")
    crate_key("n", "<leader>cH", crates.open_homepage, "open homepage")
    crate_key("n", "<leader>cR", crates.open_repository, "open repository")
    crate_key("n", "<leader>cD", crates.open_documentation, "open docs.rs")
    crate_key("n", "<leader>cC", crates.open_crates_io, "open crates.io")
  end,
})
