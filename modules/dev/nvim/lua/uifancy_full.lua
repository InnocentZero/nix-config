MiniDeps.now(
  function()
    table.insert(MiniStarter.config.items, 1, {
      { name = "New Note", action = "ZkNewPrivateNote", section = "Wiki" },
      { name = "Find Note", action = "ZkNotes", section = "Wiki" },
    })
  end
)
