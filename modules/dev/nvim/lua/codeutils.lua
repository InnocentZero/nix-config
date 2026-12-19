MiniDeps.add("jceb/jiejie.nvim")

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
