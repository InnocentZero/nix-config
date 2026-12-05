def verbosity [] {
  [
    {value:0, description:"none"}
    {value:1, description:"warning & error"}
    {value:2, description:"info"} 
    {value:3, description:"debug"}
    {value:4, description:"trace"}
  ]
}

def commands [] {
  [
    "compile"
    "watch"
    "fonts"
    "help"
  ]
}

export extern "typst" [
  command?: string@commands
  --font-path: path                   
  --root: path                        
  --verbosity(-v): number@"verbosity" 
  --help(-h)                          
  --version(-V)                       
]

export extern "typst compile" [
  input: path                         # Path to the input file
  output?: path                       # Path to the output file
  --open                              # Opens the output file after compilation using the default PDF viewer
  --flamegraph                        # Produces a flamegraph of the compilation process and saves it to the given file or to `flamegraph.svg` in the current working directory
  --help(-h)                          # Print help
]

export extern "typst watch" [
  input: path
  output?: path
  --open
  --flamegraph
  --help(-h)
]

export extern "typst fonts" [
  --variants
  --help(-h)
]

export extern "typst help" [
  command?: string@commands
]

alias "typst c" = typst compile
alias "typst w" = typst watch
