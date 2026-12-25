const MANIFEST_ACCEPT = "application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json"

def parse-reference [raw: string]: nothing -> record<reference: string, registry: string, display_registry: string, repo: string, tag: string, key: string> {
  let clean = ($raw | split row "@" | get 0)
  let slash_parts = ($clean | split row "/")
  let last_seg = ($slash_parts | last)

  let parsed_tag = if ($last_seg | str contains ":") {
    let idx = ($last_seg | str index-of ":")
    let seg_name = ($last_seg | str substring 0..<$idx)
    let tag = ($last_seg | str substring ($idx + 1)..)
    let prefix_segs = ($slash_parts | drop 1)
    {
      name_segs: ($prefix_segs | append $seg_name)
      tag: $tag
    }
  } else {
    {
      name_segs: $slash_parts
      tag: "latest"
    }
  }

  let segs = $parsed_tag.name_segs
  let tag = $parsed_tag.tag
  let first = ($segs | get 0)
  let has_registry = (
    (($segs | length) > 1)
    and (($first | str contains ".") or ($first | str contains ":") or ($first == "localhost"))
  )

  if not $has_registry {
    let repo = if ($segs | length) == 1 { $"library/($first)" } else { $segs | str join "/" }
    let short_name = ($segs | str join "/")
    {
      reference: $"($short_name):($tag)"
      registry: "registry-1.docker.io"
      display_registry: "docker.io"
      repo: $repo
      tag: $tag
      key: $"registry-1.docker.io/($repo):($tag)"
    }
  } else if $first in ["docker.io", "index.docker.io", "registry-1.docker.io"] {
    let rest = ($segs | skip 1)
    let repo = if ($rest | length) == 1 { $"library/($rest | get 0)" } else { $rest | str join "/" }
    let short_name = if ($rest | length) == 2 and ($rest | get 0) == "library" {
      $rest | get 1
    } else {
      $rest | str join "/"
    }
    {
      reference: $"($short_name):($tag)"
      registry: "registry-1.docker.io"
      display_registry: "docker.io"
      repo: $repo
      tag: $tag
      key: $"registry-1.docker.io/($repo):($tag)"
    }
  } else {
    let repo = ($segs | skip 1 | str join "/")
    {
      reference: $"($first)/($repo):($tag)"
      registry: $first
      display_registry: $first
      repo: $repo
      tag: $tag
      key: $"($first)/($repo):($tag)"
    }
  }
}

def fallback-url [display_registry: string, repo: string]: nothing -> string {
  if $display_registry == "docker.io" {
    if ($repo | str starts-with "library/") {
      $"https://hub.docker.com/_/($repo | str replace 'library/' '')"
    } else {
      $"https://hub.docker.com/r/($repo)"
    }
  } else if $display_registry == "ghcr.io" {
    let parts = ($repo | split row "/")
    if ($parts | length) >= 2 {
      $"https://github.com/($parts.0)/($parts.1)"
    } else {
      $"https://ghcr.io/($repo)"
    }
  } else if $display_registry == "codeberg.org" {
    $"https://codeberg.org/($repo)"
  } else {
    $"https://($display_registry)/($repo)"
  }
}

def parse-auth-challenge [header: string]: nothing -> record<realm: string, service: string> {
  let realm = (
    $header
    | parse --regex 'realm="([^"]+)"'
    | get -o 0.capture0
    | default ""
  )
  let service = (
    $header
    | parse --regex 'service="([^"]+)"'
    | get -o 0.capture0
    | default ""
  )
  { realm: $realm, service: $service }
}

def fetch-token [challenge: record<realm: string, service: string>, repos: list<string>]: nothing -> any {
  if ($challenge.realm | is-empty) {
    return null
  }
  let params = (
    (if ($challenge.service | is-not-empty) { [$"service=($challenge.service)"] } else { [] })
    | append ($repos | uniq | each { |r| $"scope=repository:($r):pull" })
    | str join "&"
  )
  let sep = if ($challenge.realm | str contains "?") { "&" } else { "?" }
  let url = $"($challenge.realm)($sep)($params)"
  try {
    let resp = (http get --max-time 15sec $url)
    $resp | get -o token | default ($resp | get -o access_token)
  } catch {
    null
  }
}

def discover-registry-auth [registry: string, repos: list<string>]: nothing -> record<challenge: record<realm: string, service: string>, token: any> {
  let empty_challenge = { realm: "", service: "" }
  try {
    let resp = (http get --full --allow-errors --max-time 10sec $"https://($registry)/v2/")
    if $resp.status != 401 {
      return { challenge: $empty_challenge, token: null }
    }
    let www_auth = (
      $resp.headers.response
      | where { |h| ($h.name | str downcase) == "www-authenticate" }
      | get -o 0.value
      | default ""
    )
    let challenge = (parse-auth-challenge $www_auth)
    let token = (fetch-token $challenge $repos)
    { challenge: $challenge, token: $token }
  } catch {
    { challenge: $empty_challenge, token: null }
  }
}

def auth-headers [token: any, accept: string]: nothing -> record {
  if ($token | is-not-empty) {
    { Authorization: $"Bearer ($token)", Accept: $accept }
  } else {
    { Accept: $accept }
  }
}

def manifest-head [
  registry: string
  repo: string
  tag: string
  auth: record<challenge: record<realm: string, service: string>, token: any>
]: nothing -> record<status: int, digest: string, error: string> {
  let url = $"https://($registry)/v2/($repo)/manifests/($tag)"
  let attempt = { |tok|
    try {
      let headers = (http head --max-time 15sec -H (auth-headers $tok $MANIFEST_ACCEPT) $url)
      let digest = (
        $headers
        | where { |h| ($h.name | str downcase) == "docker-content-digest" }
        | get -o 0.value
        | default ""
      )
      { status: 200, digest: $digest, error: "" }
    } catch { |err|
      let msg = ($err.msg? | default "request failed")
      if ($msg =~ '\b404\b') {
        { status: 404, digest: "", error: "" }
      } else if ($msg =~ '\b401\b') {
        { status: 401, digest: "", error: $msg }
      } else {
        { status: 0, digest: "", error: $msg }
      }
    }
  }

  let first = (do $attempt $auth.token)
  if $first.status == 401 and ($auth.challenge.realm | is-not-empty) {
    let single_tok = (fetch-token $auth.challenge [$repo])
    if ($single_tok | is-not-empty) {
      return (do $attempt $single_tok)
    }
  }
  $first
}

def compare-digest [
  img: record
  auth: record
]: nothing -> record {
  if ($img.local_digests | is-empty) {
    return {
      reference: $img.reference
      url: $img.url
      status: "unknown"
      result: { has_update: false, info: {}, error: "no local repo digest" }
    }
  }

  let head = (manifest-head $img.registry $img.repo $img.tag $auth)
  if $head.status != 200 or ($head.digest | is-empty) {
    let err_msg = if ($head.error | is-not-empty) { $head.error } else { $"manifest check returned ($head.status)" }
    return {
      reference: $img.reference
      url: $img.url
      status: "unknown"
      result: { has_update: false, info: {}, error: $err_msg }
    }
  }

  if ($head.digest in $img.local_digests) {
    {
      reference: $img.reference
      url: $img.url
      status: "up_to_date"
      result: { has_update: false, info: {} }
    }
  } else {
    {
      reference: $img.reference
      url: $img.url
      status: "digest"
      result: {
        has_update: true
        info: {
          type: "digest"
          remote_digest: $head.digest
        }
      }
    }
  }
}

def check-major-tag [
  img: record
  prefix: string
  major: int
  suffix: string
  auth: record
]: nothing -> record {
  mut highest = $major
  for step in 1..20 {
    let candidate_num = ($major + $step)
    let candidate_tag = $"($prefix)($candidate_num)($suffix)"
    let probe = (manifest-head $img.registry $img.repo $candidate_tag $auth)
    if $probe.status == 200 {
      $highest = $candidate_num
    } else if $probe.status == 404 {
      break
    } else {
      return {
        reference: $img.reference
        url: $img.url
        status: "unknown"
        result: { has_update: false, info: {}, error: $probe.error }
      }
    }
  }

  if $highest > $major {
    let new_tag = $"($prefix)($highest)($suffix)"
    {
      reference: $img.reference
      url: $img.url
      status: "major"
      result: {
        has_update: true
        info: {
          type: "version"
          version_update_type: "major"
          current_version: $img.tag
          new_version: $new_tag
        }
      }
    }
  } else {
    compare-digest $img $auth
  }
}

def parse-semver-tag [tag: string]: nothing -> any {
  let m3 = (
    $tag
    | parse --regex '^(?P<prefix>v?)(?P<major>0|[1-9]\d*)\.(?P<minor>0|[1-9]\d*)\.(?P<patch>0|[1-9]\d*)(?P<suffix>[-+][A-Za-z][A-Za-z0-9._-]*)?$'
    | get -o 0
  )
  if $m3 != null {
    return {
      parts: 3
      prefix: ($m3.prefix | default "")
      major: ($m3.major | into int)
      minor: ($m3.minor | into int)
      patch: ($m3.patch | into int)
      suffix: ($m3.suffix | default "")
    }
  }

  let m2 = (
    $tag
    | parse --regex '^(?P<prefix>v?)(?P<major>0|[1-9]\d*)\.(?P<minor>0|[1-9]\d*)(?P<suffix>[-+][A-Za-z][A-Za-z0-9._-]*)?$'
    | get -o 0
  )
  if $m2 != null {
    return {
      parts: 2
      prefix: ($m2.prefix | default "")
      major: ($m2.major | into int)
      minor: ($m2.minor | into int)
      patch: 0
      suffix: ($m2.suffix | default "")
    }
  }

  null
}

def check-semver-tag [
  img: record
  cur: record
  auth: record
]: nothing -> record {
  let base_url = $"https://($img.registry)/v2/($img.repo)/tags/list?n=1000"
  mut next_url = $base_url
  mut pages = 0
  mut all_tags: list<string> = []
  mut complete_scan = false

  while ($next_url | is-not-empty) and $pages < 5 {
    $pages = ($pages + 1)
    let page_res = (
      try {
        let r = (http get --full --max-time 15sec -H (auth-headers $auth.token "application/json") $next_url)
        { ok: true, resp: $r }
      } catch {
        { ok: false, resp: null }
      }
    )
    if not $page_res.ok {
      break
    }
    let page_tags = ($page_res.resp.body | get -o tags | default [])
    $all_tags = ($all_tags | append $page_tags)
    let link_hdr = (
      $page_res.resp.headers.response
      | where { |h| ($h.name | str downcase) == "link" }
      | get -o 0.value
      | default ""
    )
    let rel_next = (
      $link_hdr
      | parse --regex '<([^>]+)>;\s*rel="next"'
      | get -o 0.capture0
      | default ""
    )
    if ($rel_next | is-empty) {
      $complete_scan = true
      $next_url = ""
    } else if ($rel_next | str starts-with "http") {
      $next_url = $rel_next
    } else {
      $next_url = $"https://($img.registry)($rel_next)"
    }
  }

  if not $complete_scan {
    return (compare-digest $img $auth)
  }

  let best = (
    $all_tags
    | each { |t|
      let p = (parse-semver-tag $t)
      if $p != null and $p.parts == $cur.parts and $p.prefix == $cur.prefix and $p.suffix == $cur.suffix {
        $p | insert raw $t
      } else {
        null
      }
    }
    | compact
    | sort-by major minor patch
    | last
  )

  if $best == null {
    return (compare-digest $img $auth)
  }

  let is_newer = (
    ($best.major > $cur.major)
    or ($best.major == $cur.major and $best.minor > $cur.minor)
    or ($best.major == $cur.major and $best.minor == $cur.minor and $best.patch > $cur.patch)
  )

  if not $is_newer {
    return (compare-digest $img $auth)
  }

  let utype = if $best.major > $cur.major {
    "major"
  } else if $best.minor > $cur.minor {
    "minor"
  } else {
    "patch"
  }

  {
    reference: $img.reference
    url: $img.url
    status: $utype
    result: {
      has_update: true
      info: {
        type: "version"
        version_update_type: $utype
        current_version: $img.tag
        new_version: $best.raw
      }
    }
  }
}

def check-image [img: record, auth_map: record]: nothing -> record {
  let auth = ($auth_map | get -o $img.registry | default { challenge: { realm: "", service: "" }, token: null })

  let major_match = (
    $img.tag
    | parse --regex '^(?P<prefix>[^\d]*)(?P<major>0|[1-9]\d{0,2})(?P<suffix>[^\d]*)$'
    | get -o 0
  )
  if $major_match != null {
    return (
      check-major-tag
        $img
        ($major_match.prefix | default "")
        ($major_match.major | into int)
        ($major_match.suffix | default "")
        $auth
    )
  }

  let semver_match = (parse-semver-tag $img.tag)
  if $semver_match != null {
    return (check-semver-tag $img $semver_match $auth)
  }

  compare-digest $img $auth
}

def inspect-local [kind: string, ids: list<string>]: nothing -> list<record> {
  if ($ids | is-empty) { return [] }

  # Docker emits JSON for objects it found even when another object disappeared.
  let result = (^docker $kind inspect ...$ids | complete)
  if $result.exit_code != 0 {
    let errors = ($result.stderr | lines | str trim | where { |line| $line != "" })
    let missing = $"No such ($kind): "
    let only_missing = ($errors | all { |line|
      $line | str replace --regex "^(Error response from daemon: |Error: )" "" | str starts-with $missing
    })
    if ($errors | is-empty) or not $only_missing {
      error make { msg: $"docker ($kind) inspect failed: ($result.stderr | str trim)" }
    }
  }

  $result.stdout | from json
}

def collect-local-images []: nothing -> list<record> {
  let listing = (^docker ps -a --format '{{.ID}}' | complete)
  if $listing.exit_code != 0 {
    error make { msg: $"docker ps failed: ($listing.stderr | str trim)" }
  }
  let container_ids = ($listing.stdout | lines | str trim | where { |line| $line != "" })
  let containers = (inspect-local container $container_ids)
  let image_ids = ($containers | get Image | uniq)
  let images = (inspect-local image $image_ids)

  let image_by_id = (
    $images
    | reduce -f {} { |im, acc| $acc | upsert $im.Id $im }
  )

  $containers
  | each { |c|
    let im = ($image_by_id | get -o $c.Image)
    if $im == null {
      return null
    }
    let cfg_ref = ($c | get -o Config.Image | default "")
    let raw_ref = if ($cfg_ref | is-empty) or ($cfg_ref | str starts-with "sha256:") {
      $im | get -o RepoTags.0 | default ""
    } else {
      $cfg_ref
    }
    if ($raw_ref | is-empty) or ($raw_ref | str contains "@sha256:") {
      return null
    }

    let parsed = (parse-reference $raw_ref)
    let local_digests = (
      $im
      | get -o RepoDigests
      | default []
      | each { |d|
        let parts = ($d | split row "@")
        if ($parts | length) > 1 { $parts | get 1 } else { null }
      }
      | compact
      | uniq
    )
    let labels = ($im | get -o Config.Labels | default {})
    let label_url = (
      $labels
      | get -o "org.opencontainers.image.source"
      | default ($labels | get -o "org.opencontainers.image.url" | default "")
    )
    let url = if ($label_url | is-not-empty) {
      $label_url
    } else {
      fallback-url $parsed.display_registry $parsed.repo
    }

    $parsed | merge {
      local_digests: $local_digests
      url: $url
    }
  }
  | compact
  | uniq-by key
}

def status-rank [status: string]: nothing -> int {
  match $status {
    "major" => 0
    "minor" => 1
    "patch" => 2
    "digest" => 3
    "unknown" => 4
    _ => 5
  }
}

def main [output: path = "/home/innocentzero/docker/state/glance/updates.json"] {
  let local_images = (collect-local-images)

  let auth_map = if ($local_images | is-empty) {
    {}
  } else {
    $local_images
    | group-by registry
    | items { |reg, imgs| { registry: $reg, repos: ($imgs | get repo | uniq) } }
    | par-each { |entry|
      {
        registry: $entry.registry
        auth: (discover-registry-auth $entry.registry $entry.repos)
      }
    }
    | reduce -f {} { |row, acc| $acc | upsert $row.registry $row.auth }
  }

  let checked = (
    $local_images
    | par-each { |img| check-image $img $auth_map }
    | insert rank { |r| status-rank $r.status }
    | sort-by rank reference
  )

  let monitored = ($checked | length)
  let up_to_date = ($checked | where status == "up_to_date" | length)
  let unknown = ($checked | where status == "unknown" | length)
  let updates_available = ($checked | where { |r| $r.result.has_update } | length)

  let payload = {
    metrics: {
      monitored_images: $monitored
      up_to_date: $up_to_date
      updates_available: $updates_available
      unknown: $unknown
    }
    images: ($checked | reject status rank)
    last_updated: (date now | format date "%Y-%m-%dT%H:%M:%S%:z")
  }

  let tmp_output = $"($output).tmp"
  $payload | to json | save -f $tmp_output
  mv -f $tmp_output $output
}
