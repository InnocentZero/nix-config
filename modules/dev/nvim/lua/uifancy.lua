MiniDeps.now(function()
  local pad = function(str, n) return string.rep(" ", n) .. str end

  local greeting = function() end

  local longest_line = function(s)
    local lines = vim.fn.split(s, "\n")
    local lengths = vim.tbl_map(vim.fn.strdisplaywidth, lines)
    return math.max(unpack(lengths))
  end

  local starter = require("mini.starter")
  starter.setup({
    evaluate_single = true,
    items = {
      {
        {
          name = "Send to background",
          action = "stop",
          section = "Actions",
        },
        { name = "Quit", action = "quit", section = "Actions" },
      },
    },

    header = function()
      local ginkgo = [[

⠀⠀⠀⠀⠀⠀⣀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠹⣧⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠘⢷⡄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠈⢿⣄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠻⣆⠀⠀⠀⠀⠀⠀⠀⠀⢀⣀⣠⣤⣴⣶⣦⡀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣽⣿⣶⣶⣶⣶⣶⣿⣿⣿⣿⣿⣿⣿⣿⣿⣇⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣾⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⣠⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠀⠀
⠀⠀⠀⠀⠀⠀⣠⣾⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠀⠀
⠀⠀⠀⢀⣠⣾⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡏⠀⠀
⠀⠀⣴⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡟⠀⠀⠀
⠀⠀⢻⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡏⢿⣿⣿⣿⣿⣿⠟⠀⠀⠀⠀
⠀⠀⠀⠻⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠀⠙⠻⠿⠋⠁⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠈⠛⠿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⠟⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠈⠉⠉⠙⠉⠉⠉⠉⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
]]

      local hour = tonumber(vim.fn.strftime("%H"))
      local part_id = math.floor((hour + 4) / 8) + 1
      local day_part = ({ "evening", "morning", "afternoon", "evening" })[part_id]
      local username = vim.loop.os_get_passwd()["username"] or "USERNAME"
      return ginkgo .. ("Good %s, %s"):format(day_part, username)
    end,

    footer = [[
1. No system is safe
2. Aim for the impossible
3. Have fun in cyberspace and meatspace
    ]],
  })
end)

local isnt_normal_buffer = function() return vim.bo.buftype ~= "" end

local has_no_lsp_attached = function() return #vim.lsp.get_clients() == 0 end

local get_filetype_icon = function()
  local file_name = vim.fn.expand("%:t")
  local MiniIcons = require("mini.icons")
  return MiniIcons.get("file", file_name)
end

local section_location = function(args)
  -- Use virtual column number to allow update when past last column
  if MiniStatusline.is_truncated(args.trunc_width) then return "%-2l│%-2v" end

  return "󰉸 %-2l│󱥖 %-2v"
end

local section_filetype = function(args)
  if MiniStatusline.is_truncated(args.trunc_width) then return "" end

  local filetype = vim.bo.filetype
  if (filetype == "") or isnt_normal_buffer() then return "" end

  local icon = get_filetype_icon()
  if icon ~= "" then filetype = string.format("%s %s", icon, filetype) end

  return filetype
end

local section_filename = function()
  if vim.bo.buftype == "terminal" then
    return "%t"
  else
    return "%f%m%r"
  end
end

local section_recording = function(args)
  local is_recording = vim.fn.reg_recording()
  if is_recording == "" then return "" end
  local msg = MiniStatusline.is_truncated(args.trunc_width) and ""
    or "recording "
  return ("%s%s"):format(msg, is_recording)
end

local section_searchcount = function(args)
  if vim.v.hlsearch == 0 then return "" end
  -- `searchcount()` can return errors because it is evaluated very often in
  -- statusline. For example, when typing `/` followed by `\(`, it gives E54.
  local ok, s_count =
    pcall(vim.fn.searchcount, (args or {}).options or { recompute = true })
  if not ok or s_count.current == nil or s_count.total == 0 then return "" end

  local icon = MiniStatusline.is_truncated(args.trunc_width) and "" or " "
  if s_count.incomplete == 1 then return icon .. "?⧸?│" end

  local too_many = (">%d"):format(s_count.maxcount)
  local current = s_count.current > s_count.maxcount and too_many
    or s_count.current
  local total = s_count.total > s_count.maxcount and too_many or s_count.total
  return ("%s%s⧸%s│"):format(icon, current, total)
end

MiniDeps.now(function()
  require("mini.statusline").setup({
    use_icons = true,
    content = {
      active = function()
        local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = 120 })
        local git = MiniStatusline.section_git({ trunc_width = 80 })
        local diff = MiniStatusline.section_diff({ trunc_width = 80 })
        local diagnostics =
          MiniStatusline.section_diagnostics({ trunc_width = 60 })
        local lsp = MiniStatusline.section_lsp({ trunc_width = 40 })
        local filetype = section_filetype({ trunc_width = 70 })
        local location = section_location({ trunc_width = 120 })
        local recording = section_recording({ trunc_width = 120 })
        local search = section_searchcount({ trunc_width = 80 })
        local pathname = section_filename()

        -- Usage of `MiniStatusline.combine_groups()` ensures highlighting and
        -- correct padding with spaces between groups (accounts for 'missing'
        -- sections, etc.)
        return MiniStatusline.combine_groups({
          { hl = mode_hl, strings = { mode:upper() } },
          { hl = "MiniStatuslineDevinfo", strings = { git, diff } },
          "%<", -- Mark general truncate point
          { hl = "MiniStatuslineDirectory", strings = { pathname } },
          "%=", -- End left alignment
          { hl = "DiagnosticWarn", strings = { recording } },
          {
            hl = "MiniStatuslineFileinfo",
            strings = { diagnostics, filetype, lsp },
          },
          { hl = mode_hl, strings = { search .. location } },
          { hl = "MiniStatuslineDirectory", strings = {} },
        })
      end,
    },
  })
end)

MiniDeps.now(function()
  require("mini.tabline").setup({
    format = function(buf_id, label)
      local suffix = vim.bo[buf_id].modified and "+ " or ""
      return MiniTabline.default_format(buf_id, label) .. suffix
    end,
  })
end)

MiniDeps.now(function()
  require("mini.notify").setup()
  MiniNotify.make_notify()
end)
