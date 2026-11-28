local full = require("host").full

require("opts")
if full then require("opts_full") end

require("plugins")

require("theme")
if full then
  require("treesitter")
  require("notes")
end

require("codefancy")
if not full then require("codefancy_minimal") end

require("uifancy")
if full then require("uifancy_full") end

require("qol")

require("lsps")
if full then require("formatters") end

require("codeutils")

require("keybinds")
if full then require("keybinds_full") end
