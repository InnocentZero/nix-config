local path_package = vim.fn.stdpath("data") .. "/site"
local mini_path = path_package .. "/pack/deps/start/mini.nvim"
if not vim.uv.fs_stat(mini_path) then
  if vim.fn.executable("git") ~= 1 then
    error("Neovim needs git to install plugins")
  end
  vim.cmd('echo "Installing `mini.nvim`" | redraw')
  local clone_cmd = {
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/nvim-mini/mini.nvim",
    mini_path,
  }
  local output = vim.fn.system(clone_cmd)
  if vim.v.shell_error ~= 0 then
    error("Could not install mini.nvim:\n" .. output)
  end
  vim.cmd.packadd("mini.nvim")
  vim.cmd.helptags(vim.fn.fnameescape(mini_path .. "/doc"))
  vim.cmd('echo "Installed `mini.nvim`" | redraw')
end

require("mini.deps").setup({ path = { package = path_package } })

MiniDeps.add("nvim-mini/mini.nvim")
