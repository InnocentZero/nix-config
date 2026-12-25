# Fill the gap in Fish's Cargo completions: custom profiles from Cargo.toml.
def complete-cargo-profile [command: list<string>]: nothing -> list<record<value: string>> {
  if $command.0? != 'cargo' or '--' in $command { return [] }

  let last = ($command | last)
  let inline = ($last | str starts-with '--profile=')
  if not $inline and ($command | last 2 | first) != '--profile' { return [] }

  let prefix = if $inline { $last | str replace '--profile=' '' } else { $last }
  let profiles = (try { open Cargo.toml | get -o profile | default {} | columns } catch { [] })
  $profiles
  | where {|name| $name | str starts-with $prefix }
  | each {|name| { value: (if $inline { $"--profile=($name)" } else { $name }) } }
}
