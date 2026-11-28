MiniDeps.now(function()
  local hl = MiniHipatterns.config.highlighters
  hl.fixme = { pattern = "()FIXME[^:]*:()", group = "MiniHipatternsFixme" }
  hl.hack = { pattern = "()HACK[^:]*:()", group = "MiniHipatternsHack" }
  hl.todo = { pattern = "()TODO[^:]*:()", group = "MiniHipatternsTodo" }
  hl.note = { pattern = "()NOTE[^:]*:()", group = "MiniHipatternsNote" }
end)
