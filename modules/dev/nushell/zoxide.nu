export-env {
  $env.config = (
    $env.config?
    | default {}
    | upsert hooks { default {} }
    | upsert hooks.env_change { default {} }
    | upsert hooks.env_change.PWD { default [] }
  )
  let __zoxide_hooked = (
    $env.config.hooks.env_change.PWD | any { try { get __zoxide_hook } catch { false } }
  )
  if not $__zoxide_hooked {
    $env.config.hooks.env_change.PWD = ($env.config.hooks.env_change.PWD | append {
      __zoxide_hook: true,
      code: {|_, dir| zoxide add -- $dir}
    })
  }
}

def --env --wrapped __zoxide_z [...rest: string] {
  let path = match $rest {
    [] => {'~'},
    [ '-' ] => {'-'},
    [ $arg ] if ($arg | path expand | path type) == 'dir' => {$arg}
    _ => {
      zoxide query --exclude $env.PWD -- ...$rest | str trim -r -c "\n"
    }
  }
  cd $path
}

def "nu-complete zoxide path" [buffer: string, place: record] {
  let parts = ($place.command | skip 1 | where {|word| $word != ''} | each {|word|
    if ($word | str substring 0..<1) in ['"' "'" '`'] {
      try { $word | from nuon } catch { $word }
    } else {
      $word
    }
  })
  let query = ($buffer | str replace --regex '^\S+\s*' '')
  let start = ($place.cursor - ($query | encode utf-8 | bytes length))
  let paths = (try { ^zoxide query --list --exclude $env.PWD -- ...$parts | lines } catch { [] })

  {
    options: {filter: false, sort: false}
    fallback: true
    completions: ($paths | each {|path|
      {value: ($path | to nuon), display_override: $path, span: {start: $start}, kind: directory}
    })
  }
}

def --env --wrapped z [...rest: directory@"nu-complete zoxide path"] {
  __zoxide_z ...$rest
}
