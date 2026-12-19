local hide_map_filetypes = { markdown = true, image_nvim = true }

local highlight_toggle = vim.schedule_wrap(function(ev)
  if ev.buf ~= vim.api.nvim_get_current_buf() then return end

  local ft = vim.bo[ev.buf].filetype
  if hide_map_filetypes[ft] or ft == "" then
    vim.b.minihipatterns_disable = true
  end
end)

vim.api.nvim_create_autocmd(
  { "FileType", "BufEnter" },
  { callback = highlight_toggle }
)

MiniDeps.now(function()
  local hipatterns = require("mini.hipatterns")

  hipatterns.setup({
    highlighters = {
      hex_color = hipatterns.gen_highlighter.hex_color(),
      fixme = { pattern = "()FIXME[^:]*:()", group = "MiniHipatternsFixme" },
      hack = { pattern = "()HACK[^:]*:()", group = "MiniHipatternsHack" },
      todo = { pattern = "()TODO[^:]*:()", group = "MiniHipatternsTodo" },
      note = { pattern = "()NOTE[^:]*:()", group = "MiniHipatternsNote" },
    },
  })
end)
