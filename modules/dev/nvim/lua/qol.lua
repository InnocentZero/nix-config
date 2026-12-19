MiniDeps.later(function() require("mini.jump").setup() end)

MiniDeps.later(function() require("mini.cmdline").setup() end)

MiniDeps.later(function() require("mini.files").setup() end)

MiniDeps.later(function() require("mini.pick").setup() end)

MiniDeps.later(function() require("mini.extra").setup() end)

MiniDeps.add({ source = "gisketch/triforce.nvim", depends = { "nvzone/volt" } })
MiniDeps.later(
  function()
    require("triforce").setup({
      xp_rewards = {
        char = 2,
        line = 5,
        save = 25,
      },
    })
  end
)
