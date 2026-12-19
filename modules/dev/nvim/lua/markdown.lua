MiniDeps.add("OXY2DEV/markview.nvim")
MiniDeps.now(function()
  require("markview").setup({
    preview = {
      hybrid_modes = { "n" },
      linewise_hybrid_mode = true,
      edit_range = { 2, 2 },
      max_buf_lines = 2500,
      condition = function(buffer)
        local ft = vim.bo[buffer].filetype
        if vim.bo[buffer].buftype ~= "" or ft == "nix" then return false end
        local ok, parser = pcall(vim.treesitter.get_parser, buffer)
        return ok and parser ~= nil
      end,
    },
    markdown = {
      list_items = {
        marker_plus = {
          text = "◇",
        },
      },
      headings = {
        heading_1 = {
          sign = "",
        },
        heading_2 = {
          sign = "",
        },
        heading_3 = {
          sign = "",
        },
        heading_4 = {
          sign = "",
        },
        heading_5 = {
          sign = "",
        },
        heading_6 = {
          sign = "",
        },
      },
    },
  })
end)
