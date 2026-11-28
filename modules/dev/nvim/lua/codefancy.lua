local hide_map_filetypes = { markdown = true, image_nvim = true }

-- Use `schedule_wrap` to skip some "temporary" buffers
local highlight_toggle = vim.schedule_wrap(function(ev)
  -- Act only if the target buffer that triggered the autocommand is current
  -- This is also to skip some "temporary" buffers
  if ev.buf ~= vim.api.nvim_get_current_buf() then return end

  -- Close if needed, otherwise - make sure that it is open
  local ft = vim.bo[ev.buf].filetype
  local bt = vim.bo[ev.buf].buftype
  if hide_map_filetypes[ft] or ft == "" then
    vim.b.minihipatterns_disable = true
  end
end)

vim.api.nvim_create_autocmd(
  { "FileType", "BufEnter" },
  { callback = highlight_toggle }
)

MiniDeps.now(
  function()
    require("mini.diff").setup({
      view = {
        style = "sign",
        signs = { add = "▌", change = "▌", delete = "▌" },
      },
      options = {
        wrap_goto = true,
      },
    })
  end
)

MiniDeps.now(function()
  local hipatterns = require("mini.hipatterns")

  hipatterns.setup({
    highlighters = {
      hex_color = hipatterns.gen_highlighter.hex_color(),
    },
  })
end)
