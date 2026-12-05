def "nu-complete cargo targets" [type: string] {
  ^cargo metadata --format-version=1 --offline --no-deps | from json | get packages.targets | flatten | where ($type in $it.kind) | get name
}
def "nu-complete cargo bins" [] { nu-complete cargo targets bin }
def "nu-complete cargo examples" [] { nu-complete cargo targets example }

def "nu-complete cargo packages" [] {
  let metadata = (^cargo metadata --format-version=1 --offline --no-deps)
  if $metadata == '' {
    []
  } else {
    $metadata | from json | get workspace_members | split column ' ' | get column1
  }
}

def "nu-complete cargo color" [] {
  ['auto', 'always', 'never']
}

def "nu-complete cargo profiles" [] {
  open Cargo.toml | get profile | transpose | get column0
}

def "nu-complete cargo features" [] {
  open Cargo.toml | get features | transpose | get column0
}

def "nu-complete cargo subcommands" [] {
  ^cargo --list | lines | skip 1 | str join "\n" | from ssv --noheaders | get column1
}
def "nu-complete cargo vcs" [] {
  [
    'git',
    'hg',
    'pijul',
    'fossil',
    'none'
  ]
}

export extern "cargo build" [
  --package(-p): string@"nu-complete cargo packages"  
  --workspace         
  --exclude: string@"nu-complete cargo packages" 
  --lib               
  --bin: string@"nu-complete cargo bins" 
  --bins             
  --example: string@"nu-complete cargo examples" 
  --examples        
  --test: string    
  --tests           
  --bench: string   
  --benches         
  --all-targets     
  --features(-F): string@"nu-complete cargo features" 
  --all-features      
  --no-default-features
  --target: string    
  --release(-r)      
  --profile: string@"nu-complete cargo profiles" 
  --ignore-rust-version 
  --timings: string    
  --target-dir: path  
  --out-dir: path    
  --verbose(-v)     
  --quiet(-q)      
  --color: string@"nu-complete cargo color"  
  --message-format: string 
  --build-plan 
  --manifest-path: path  
  --frozen           
  --locked          
  --offline        
  -Z: any         
  -h, --help     
  --jobs(-j): number 
  --future-incompat-report 
]

export extern "cargo check" [
  --package(-p): string@"nu-complete cargo packages" 
  --workspace 
  --all 
  --exclude: string@"nu-complete cargo packages"
  --lib 
  --bin: string@"nu-complete cargo bins"
  --example: string@"nu-complete cargo examples"
  --examples 
  --test: string 
  --tests 
  --bench: string 
  --benches 
  --all-targets 
  --features(-F): string@"nu-complete cargo features" 
  --all-features 
  --no-default-features 
  --target: string 
  --release(-r) 
  --profile: string@"nu-complete cargo profiles" 
  --ignore-rust-version 
  --timings: string    
  --target-dir: path  
  --verbose(-v)      
  --quiet(-q)       
  --color: string@"nu-complete cargo color"  
  --message-format: string 
  --manifest-path: path  
  --frozen           
  --locked          
  --offline        
  -Z: any         
  -h, --help     
  --jobs(-j): number 
  --keep-going 
  --future-incompat-report 
]

export extern "cargo clean" [
  --package(-p): string@"nu-complete cargo packages"
  --doc                    
  --release               
  --profile              
  --target-dir: path    
  --target: string     
  --verbose(-v)       
  --quiet(-q)        
  --color: string@"nu-complete cargo color"
  --message-format: string 
  --manifest-path: path    
  --frozen                
  --locked               
  --offline             
  -Z: any              
  -h, --help          
]

export extern "cargo doc" [
  --open             
  --no-deps         
  --document-private-items  
  --package(-p): string@"nu-complete cargo packages"
  --workspace            
  --exclude: string@"nu-complete cargo packages" 
  --lib: string             
  --bin: string@"nu-complete cargo bins"
  --bins                    
  --example: string@"nu-complete cargo examples" 
  --examples                
  --features(-F): string@"nu-complete cargo features"
  --all-features           
  --no-default-features    
  --target: string         
  --release(-r)            
  --profile: string@"nu-complete cargo profiles" 
  --ignore-rust-version     
  --timings: string         
  --target-dir: path        
  --verbose(-v)             
  --quiet(-q)               
  --color: string@"nu-complete cargo color" 
  --message-format: string  
  --manifest-path: path    
  --frozen                
  --locked               
  --offline             
  -Z: any              
  -h, --help          
  --jobs(-j): number  
  --keep-going       
]

export extern "cargo new" [
  path: path         
  --bin              
  --lib              
  --edition: number  
  --name: string     
  --vcs: string@"nu-complete cargo vcs"
  --registry: string  
  --verbose(-v)       
  --quiet(-q)         
  --color: string@"nu-complete cargo color"  
  -Z: any             
  -h, --help          
]

export extern "cargo init" [
  path: path 
  --bin 
  --lib
  --edition: number 
  --name: string 
  --vcs: string@"nu-complete cargo vcs" 
  --registry: string 
  --verbose(-v)      
  --quiet(-q)        
  --color: string@"nu-complete cargo color"
  -Z: any            
  -h, --help         
]

export extern "cargo run" [
  ...args: any                              
  --bin: string@"nu-complete cargo bins"   
  --example: string@"nu-complete cargo examples" 
  --quiet(-q)                               
  --package(-p): string@"nu-complete cargo packages" 
  --jobs(-j): number                        
  --release                                
  --profile: string@"nu-complete cargo profiles"
  --features(-F): string@"nu-complete cargo features"
  --all-features                            
  --no-default-features                     
  --target: string                          
  --target-dir: path                        
  --manifest-path: path                     
  --message-format: string                  
  --unit-graph                              
  --ignore-rust-version                     
  --verbose(-v)                             
  --color: string@"nu-complete cargo color" 
  --frozen                                  
  --locked                                  
  --offline                                 
  --config: string                          
  -Z: string                                
  --help(-h)                                
]

export extern "cargo test" [
  test_arg_separator?: string
   ...args: any     
  --no-run       
  --no-fail-fast 
  --package(-p): string@"nu-complete cargo packages" 
  --workspace 
  --exclude: string@"nu-complete cargo packages" 
  --lib 
  --bin: string@"nu-complete cargo bins" 
  --bins 
  --example: string@"nu-complete cargo examples" 
  --examples 
  --test: string 
  --tests 
  --bench: string 
  --benches 
  --all-targets 
  --doc 
  --features(-F): string@"nu-complete cargo features" 
  --all-features 
  --no-default-features 
  --target: string 
  --release(-r) 
  --profile: string@"nu-complete cargo profiles" 
  --ignore-rust-version 
  --timings: string 
  --target-dir: path 
  --verbose(-v) 
  --quiet(-q) 
  --color: string@"nu-complete cargo color" 
  --message-format: string 
  --manifest-path: path 
  --frozen 
  --locked  
  --offline 
  --help(-h) 
  -Z: any 
  --jobs(-j): number 
  --keep-going 
  --future-incompat-report 
]

export extern "cargo bench" [
  bench_option_separator?: string
  ...options: any 
  --no-run 
  --no-fail-fast 
  --package(-p): string@"nu-complete cargo packages" 
  --workspace 
  --exclude: string@"nu-complete cargo packages" 
  --lib 
  --bin: string@"nu-complete cargo bins" 
  --bins 
  --example: string@"nu-complete cargo examples" 
  --examples 
  --test: string 
  --tests 
  --bench: string 
  --benches 
  --all-targets 
  --features(-F): string@"nu-complete cargo features" 
  --all-features 
  --no-default-features 
  --target: string 
  --profile: string@"nu-complete cargo profiles" 
  --ignore-rust-version 
  --timings: string 
  --target-dir: path 
  --verbose(-v) 
  --quiet(-q) 
  --color: string@"nu-complete cargo color"  
  --message-format: string 
  --build-plan 
  --manifest-path: path  
  --frozen 
  --locked 
  --offline 
  -Z: any 
  -h, --help 
  --jobs(-j): number 
  --keep-going 
]


export extern "cargo update" [
  --package(-p): string@"nu-complete cargo packages" 
  --aggressive 
  --precise: any 
  --workspace(-w) 
  --dry-run 
  --verbose(-v) 
  --quiet(-q) 
  --color: string@"nu-complete cargo color" 
  --manifest-path: path 
  --frozen 
  --locked  
  --offline 
  --help(-h) 
  -Z: any 
]

export extern "cargo search" [
  query: string 
  --limit: number 
  --index: string 
  --registry: string 
  --verbose(-v) 
  --quiet(-q) 
  --color: string@"nu-complete cargo color" 
  --help(-h) 
  -Z: any      
]

export extern "cargo publish" [
  --dry-run 
  --token: any 
  --no-verify 
  --allow-dirty 
  --index: string 
  --registry: string 
  --package(-p): string@"nu-complete cargo packages" 
  --target: string 
  --target-dir: path 
  --features(-F): string@"nu-complete cargo features" 
  --all-features 
  --no-default-features 
  --verbose(-v) 
  --quiet(-q) 
  --color: string@"nu-complete cargo color" 
  --manifest-path: path 
  --frozen 
  --locked  
  --offline 
  --help(-h) 
  -Z: any 
  --jobs(-j): number 
  --keep-going 
]


export extern "cargo install" [
  crate?: string 
  --version: string 
  --vers: string    
  --git: string 
  --branch: string 
  --tag: string 
  --rev: string 
  --path: path 
  --list 
  --force(-f) 
  --no-track 
  --bin: string@"nu-complete cargo bins" 
  --bins 
  --example: string@"nu-complete cargo examples" 
  --examples 
  --root: path 
  --registry: string 
  --index: string 
  --features(-F): string@"nu-complete cargo features" 
  --all-features 
  --no-default-features 
  --target: string 
  --target-dir: path 
  --debug 
  --profile: string@"nu-complete cargo profiles" 
  --timings: string 
  --frozen 
  --locked  
  --offline 
  --jobs(-j): number 
  --verbose(-v) 
  --quiet(-q) 
  --color: string@"nu-complete cargo color" 
  --message-format: string 
  -Z: any            
  -h, --help         
]


export extern "cargo uninstall" [
  package?: string@"nu-complete cargo packages" 
  --package(-p): string@"nu-complete cargo packages" 
  --bin: string@"nu-complete cargo bins" 
  --root: path 
  --verbose(-v) 
  --quiet(-q) 
  --color: string@"nu-complete cargo color" 
  -Z: any            
  -h, --help         
]




export extern "cargo metadata"  [
  --no-deps 
  --format-version: number 
  --filter-platform: string  
  --features(-F): string@"nu-complete cargo features" 
  --all-features 
  --no-default-features 
  --verbose(-v) 
  --quiet(-q) 
  --color: string@"nu-complete cargo color" 
  --manifest-path: path 
  --frozen 
  --locked  
  --offline 
  --help(-h) 
  -Z: any 
]


export extern "cargo help" [
  subcommand: string@"nu-complete cargo subcommands"
  --color: string@"nu-complete cargo color" 
  --config: string 
  --frozen         
  --locked         
  --offline        
  --verbose(-v)    
  -Z: any          
]


export extern "cargo clippy" [
  --no-deps      
  --fix          
  --version(-V)  
  --help(-h)     
  --warn(-W)     
  --allow(-A)    
  --deny(-D)     
  --forbid(-F)   
  --package(-p): string@"nu-complete cargo packages" 
  --workspace 
  --all 
  --exclude: string@"nu-complete cargo packages" 
  --lib 
  --bin: string@"nu-complete cargo bins" 
  --example: string@"nu-complete cargo examples" 
  --examples 
  --test: string 
  --tests 
  --bench: string 
  --benches 
  --all-targets 
  --features(-F): string@"nu-complete cargo features" 
  --all-features 
  --no-default-features 
  --target: string 
  --release(-r) 
  --profile: string@"nu-complete cargo profiles" 
  --ignore-rust-version 
  --timings: string    
  --target-dir: path  
  --verbose(-v)      
  --quiet(-q)        
  --color: string@"nu-complete cargo color"  
  --message-format: string 
  --manifest-path: path  
  --frozen           
  --locked           
  --offline          
  -Z: any            
  -h, --help         
  --jobs(-j): number 
  --keep-going 
  --future-incompat-report 
  -Z: any
]


export extern "cargo install-update" [
  --all(-a)             
  --allow-no-update(-i) 
  --downdate(-d)        
  --force(-f)           
  --git(-g)             
  --help(-h)            
  --list(-l)            
  --quiet(-q)           
  --version(-V)         
  --cargo-dir(-c)       
  --filter(-s)          
  --install-cargo(-r)   
  --temp-dir(-t)        
]


export extern "cargo add" [
  --no-default-features   
  --default-features      
  --features(-F)          
  --optional              
  --verbose(-v)           
  --no-optional          
  --color: string@"nu-complete cargo color" 
  --rename                
  --locked                
  --package(-p)           
  --offline               
  --quiet(-q)             
  --config                
  --dry-run               
  --help(-h)              
  --path                  
  --git                   
  --branch                
  --tag                 
  --rev                
  --registry          
  --dev              
  --build           
  --target         
  ...args
]
