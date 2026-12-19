local md_fold_cache = {}

-- Avoid Markdown folds flickering or shifting on insert, delete, and edit.
-- Recompute synchronously from the current buffer text.
local function compute_markdown_folds(buf)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local n = #lines
  local levels = {}
  local cur_level = 0
  local idx = 1

  if n >= 2 and lines[1]:match("^---%s*$") then
    local fm_end = nil
    for j = 2, n do
      if lines[j]:match("^---%s*$") or lines[j]:match("^%.%.%.%s*$") then
        fm_end = j
        break
      end
    end
    if fm_end then
      for j = 1, fm_end do
        levels[j] = "0"
      end
      idx = fm_end + 1
    end
  end

  local function trim_preceding_blanks(before_idx, next_hlevel)
    local b = before_idx
    local trimmed = tostring(math.min(cur_level, next_hlevel - 1))
    while
      b >= 1
      and lines[b]:match("^%s*$")
      and levels[b]
      and not levels[b]:match("^>")
    do
      levels[b] = trimmed
      b = b - 1
    end
  end

  local fence_char, fence_len = nil, 0
  while idx <= n do
    local line = lines[idx]
    if fence_char then
      levels[idx] = tostring(cur_level)
      local close = line:match("^%s?%s?%s?(" .. fence_char .. "+)%s*$")
      if close and #close >= fence_len then
        fence_char, fence_len = nil, 0
      end
    else
      local ticks = line:match("^%s?%s?%s?(`+)[^`]*$")
      local tildes = not ticks and line:match("^%s?%s?%s?(~+)") or nil
      local fence = ticks or tildes
      if fence and #fence >= 3 then
        fence_char = fence:sub(1, 1)
        fence_len = #fence
        levels[idx] = tostring(cur_level)
      else
        local hashes = line:match("^%s?%s?%s?(#+)%s")
          or line:match("^%s?%s?%s?(#+)$")
        local next_line = lines[idx + 1]
        local setext = nil
        if
          not hashes
          and next_line
          and line:match("%S")
          and not line:match("^%s*[%-%*+>]%s")
          and not line:match("^%s*%d+[.)]%s")
          and not line:match("^%s*[%-%*_]%s*[%-%*_]%s*[%-%*_]")
        then
          if next_line:match("^%s?%s?%s?=+%s*$") then
            setext = 1
          elseif next_line:match("^%s?%s?%s?%-%-+%s*$") then
            setext = 2
          end
        end

        local hlevel = (hashes and #hashes <= 6 and #hashes) or setext
        if hlevel then
          trim_preceding_blanks(idx - 1, hlevel)
          cur_level = hlevel
          levels[idx] = ">" .. tostring(hlevel)
          if setext then
            idx = idx + 1
            levels[idx] = tostring(hlevel)
          end
        else
          levels[idx] = tostring(cur_level)
        end
      end
    end
    idx = idx + 1
  end

  trim_preceding_blanks(n, 1)
  return levels
end

_G.custom_foldexpr = function()
  local lnum = vim.v.lnum
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].filetype ~= "markdown" then
    return vim.treesitter.foldexpr(lnum)
  end

  local tick = vim.api.nvim_buf_get_changedtick(buf)
  local entry = md_fold_cache[buf]
  if not entry or entry.tick ~= tick then
    entry = { tick = tick, levels = compute_markdown_folds(buf) }
    md_fold_cache[buf] = entry
  end
  return entry.levels[lnum] or "0"
end

vim.api.nvim_create_autocmd("BufWipeout", {
  callback = function(ev) md_fold_cache[ev.buf] = nil end,
})

local function sync_markdown_win_opts(win, buf, recalc_folds)
  if vim.bo[buf].filetype == "markdown" then
    vim.api.nvim_win_call(win, function()
      if not vim.w._md_foldtext then
        vim.opt_local.foldtext = ""
        vim.opt_local.fillchars:append({ fold = " " })
        vim.w._md_foldtext = true
      end
      if recalc_folds then vim.opt_local.foldmethod = "expr" end
    end)
  elseif vim.w[win]._md_foldtext then
    vim.api.nvim_win_call(win, function()
      vim.cmd("setlocal foldtext< fillchars<")
      vim.w._md_foldtext = nil
      if recalc_folds then vim.opt_local.foldmethod = "expr" end
    end)
  end
end

vim.api.nvim_create_autocmd("BufEnter", {
  callback = function(ev)
    if ev.buf == vim.api.nvim_get_current_buf() then
      sync_markdown_win_opts(vim.api.nvim_get_current_win(), ev.buf, false)
    end
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev)
    md_fold_cache[ev.buf] = nil
    for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
      sync_markdown_win_opts(win, ev.buf, true)
    end
  end,
})

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.custom_foldexpr()"
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99
vim.opt.foldenable = true
