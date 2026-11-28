-- Check if we've opened crate code/lib code
-- If yes, return existing path
local rust_is_library = function(fname)
  local user_home = vim.fs.normalize(vim.env.HOME)
  local cargo_home = os.getenv("CARGO_HOME") or user_home .. "/.cargo"
  local registry = cargo_home .. "/registry/src"
  local git_registry = cargo_home .. "/git/checkouts"

  local rustup_home = os.getenv("RUSTUP_HOME") or user_home .. "/.rustup"
  local toolchains = rustup_home .. "/toolchains"

  for _, item in ipairs({ toolchains, registry, git_registry }) do
    if vim.fs.relpath(item, fname) then
      local clients = vim.lsp.get_clients({ name = "rust_analyzer" })
      return #clients > 0 and clients[#clients].config.root_dir or nil
    end
  end
end

MiniDeps.later(function()
  vim.lsp.config("rust_analyzer", {
    cmd = { "rust-analyzer" },
    root_dir = function(bufnr, on_dir)
      local fname = vim.api.nvim_buf_get_name(bufnr)
      local reused_dir = rust_is_library(fname)
      if reused_dir then
        on_dir(reused_dir)
        return
      end

      local cargo_crate_dir = vim.fs.root(fname, { "Cargo.toml" })
      local cargo_workspace_root

      if cargo_crate_dir == nil then
        on_dir(
          vim.fs.root(fname, { "rust-project.json" })
            or vim.fs.dirname(
              vim.fs.find(".git", { path = fname, upward = true })[1]
            )
        )
        return
      end

      local cmd = {
        "cargo",
        "metadata",
        "--no-deps",
        "--format-version",
        "1",
        "--manifest-path",
        cargo_crate_dir .. "/Cargo.toml",
      }

      local callback = function(output)
        if output.code == 0 then
          if output.stdout then
            local result = vim.json.decode(output.stdout)
            if result["workspace_root"] then
              cargo_workspace_root = vim.fs.normalize(result["workspace_root"])
            end
          end

          on_dir(cargo_workspace_root or cargo_crate_dir)
        else
          vim.schedule(
            function()
              vim.notify(
                ("[rust_analyzer] cmd failed with code %d: %s\n%s"):format(
                  output.code,
                  cmd,
                  output.stderr
                )
              )
            end
          )
        end
      end

      vim.system(cmd, { text = true }, callback)
    end,

    filetypes = { "rust" },
    settings = {
      ["rust-analyzer"] = {
        assist = { preferSelf = true },
        check = { command = "clippy" },
        completion = { hideDeprecated = true },
        hover = { memoryLayout = { niches = true } },
      },
    },
  })
end)

MiniDeps.later(function()
  vim.lsp.config("nushell", {
    cmd = { "nu", "--lsp" },
    filetypes = { "nu" },
    root_dir = function(bufnr, on_dir)
      on_dir(
        vim.fs.root(bufnr, { ".git" })
          or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
      )
    end,
  })
end)

MiniDeps.later(
  function()
    vim.lsp.config("tinymist", {
      cmd = { "tinymist" },
      filetypes = { "typst" },
      root_markers = { ".git" },
    })
  end
)

MiniDeps.later(
  function()
    vim.lsp.enable({
      "rust_analyzer",
      "nushell",
      "tinymist",
    })
  end
)

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("native_lsp_completion", { clear = true }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method("textDocument/completion") then
      vim.bo[ev.buf].complete = "o,.,w^5,b^5"
      vim.lsp.completion.enable(true, client.id, ev.buf, {
        autotrigger = true,
      })
    end
  end,
})
