MiniDeps.now(function()
  table.insert(MiniStarter.config.items, 1, {
    {
      name = "New Note",
      action = function()
        vim.ui.input(
          { prompt = "Enter note title: " },
          function(input)
            require("zk").new({
              group = "private",
              dir = "private",
              title = input,
            })
          end
        )
      end,
      section = "Wiki",
    },
    {
      name = "Find Note",
      action = function() require("zk").edit() end,
      section = "Wiki",
    },
  })
end)
