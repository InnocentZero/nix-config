require("host")
local full = vim.g.nvim_full

require("opts")
if full then require("opts_full") end

require("plugins")
require("theme")
require("codefancy")
require("qol")
require("lsps")
require("codeutils")
require("markdown")

if full then
  require("treesitter")
  require("lsps_full")
  require("rust")
  require("formatters")
  require("notes")
end

require("keybinds")
if full then require("keybinds_full") end
require("uifancy")
if full then require("uifancy_full") end
