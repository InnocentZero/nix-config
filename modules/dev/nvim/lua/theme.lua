MiniDeps.now(function() require("mini.icons").setup() end)

MiniDeps.add("folke/tokyonight.nvim")
MiniDeps.now(function()
  require("tokyonight").setup({
    style = "night",
    transparent = true,
  })
  vim.cmd([[colorscheme tokyonight-night]])
end)

MiniDeps.add("lukas-reineke/indent-blankline.nvim")
local highlight = {
  "RainbowRed",
  "RainbowYellow",
  "RainbowBlue",
  "RainbowOrange",
  "RainbowGreen",
  "RainbowViolet",
  "RainbowCyan",
}

vim.api.nvim_set_hl(0, "RainbowRed", { fg = "#e01b24" })
vim.api.nvim_set_hl(0, "RainbowYellow", { fg = "#f8e45c" })
vim.api.nvim_set_hl(0, "RainbowBlue", { fg = "#7d8ac7" })
vim.api.nvim_set_hl(0, "RainbowOrange", { fg = "#ffae48" })
vim.api.nvim_set_hl(0, "RainbowGreen", { fg = "#3e7815" })
vim.api.nvim_set_hl(0, "RainbowViolet", { fg = "#c061cb" })
vim.api.nvim_set_hl(0, "RainbowCyan", { fg = "#5bc8af" })

MiniDeps.now(
  function()
    require("ibl").setup({
      indent = {
        highlight = highlight,
      },
      exclude = {
        filetypes = { "markdown" },
      },
    })
  end
)
