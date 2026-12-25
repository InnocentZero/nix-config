# Check running container images and produce the Glance JSON report
def main [output?: path] {
  let report = (build-report)
  if $output == null { return ($report | to json) }
  write-report $report $output
}

# Build the report of docker updates
def build-report []: nothing -> record {
  let local_images = (collect-local-images)

  let auth_map = (
    $local_images
    | where { $in | get local_digests | is-not-empty }
    | group-by --to-table registry
    | update items { get repo | uniq }
    | rename --column {items: repos}
    | par-each {|entry| registry-auth-entry $entry }
    | transpose -r
    | get -o 0
    | default {}
  )

  let checked = (
    $local_images
    | par-each {|img| check-image $img $auth_map }
    | insert rank { get status | status-rank }
    | sort-by rank reference
  )

  let monitored = ($checked | length)
  let up_to_date = ($checked | where status == "up_to_date" | length)
  let unknown = ($checked | where status == "unknown" | length)
  let updates_available = ($checked | where {|r| $r.result.has_update } | length)

  {
    metrics: {
      monitored_images: $monitored
      up_to_date: $up_to_date
      updates_available: $updates_available
      unknown: $unknown
    }
    images: ($checked | reject status rank)
    last_updated: (date now | format date "%Y-%m-%dT%H:%M:%S%:z")
  }
}

# Write the report and move it over to the json atomically
def write-report [report: record output: path] {
  let destination = ($output | path expand --no-symlink)
  if ($destination | path type) == "dir" {
    error make {msg: $"Report destination is a directory: ($destination)"}
  }

  let staging = (mktemp --directory --tmpdir-path ($destination | path dirname) glance-updates.XXXXXX)
  let temporary = ($staging | path join report.json)
  try {
    $report | to json | save $temporary
    mv -f $temporary $destination
  } catch {|err|
    rm -rf $staging
    error make {msg: $"Could not publish ($destination): ($err.msg)"}
  }
  rm -r $staging
}

# Collect the local image metadata of the containers
def collect-local-images []: nothing -> table<reference: string, registry: string, display_registry: string, repo: string, tag: string, key: string, local_digests: list<string>, url: string> {
  let socket = (docker-socket)
  let listing = (engine-get $socket "/containers/json?all=true")
  if $listing.status != 200 { error make {msg: $"Docker container listing failed: HTTP ($listing.status)"} }
  let containers = (inspect-local $socket containers ($listing.body | get -o Id | default []))
  let image_ids = ($containers | get -o Image | default [] | uniq)
  let image_by_id = (
    inspect-local $socket images $image_ids
    | each {|image| {key: $image.Id value: $image} }
    | transpose -r
    | get -o 0
    | default {}
  )

  $containers
  | each {|container| normalize-local-image $container ($image_by_id | get -o $container.Image) }
  | compact
  | uniq-by key
}

# Collect the auth tokens of the registries
def registry-auth-entry [entry: record]: nothing -> record {
  {key: $entry.registry value: (discover-registry-auth $entry.registry $entry.repos)}
}

const EMPTY_AUTH = {challenge: {realm: "" service: ""} token: null}

# Major-only tags have one numeric run, e.g. 18-alpine or v3.
const MAJOR_TAG = '^(?P<prefix>[^\d]*)(?P<major>0|[1-9]\d{0,2})(?P<suffix>[^\d]*)$'

# Check image updates by type:
# if unknown, skip
# if major only, check for major updates
# if semver, check for semver updates
# otherwise check for digest updates
def check-image [img: record auth_map: record]: nothing -> record {
  if ($img.local_digests | is-empty) {
    return {
      reference: $img.reference
      url: $img.url
      status: "unknown"
      result: {has_update: false info: {} error: "no local repo digest"}
    }
  }

  let auth = ($auth_map | get -o $img.registry | default $EMPTY_AUTH)

  let major_match = (
    $img.tag
    | parse --regex $MAJOR_TAG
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

# Rank according to the update status
def status-rank []: string -> int {
  match $in {
    "major" => 0
    "minor" => 1
    "patch" => 2
    "digest" => 3
    "unknown" => 4
    _ => 5
  }
}

# Find the docker socket
def docker-socket []: nothing -> path {
  let context = ($env.DOCKER_CONTEXT? | default "")
  let host = ($env.DOCKER_HOST? | default "")
  let endpoint = if ($context | is-empty) and ($host | is-not-empty) {
    $host
  } else {
    let args = ([$context] | where { is-not-empty })
    ^docker context inspect ...$args --format '{{.Endpoints.docker.Host}}'
  }
  if not ($endpoint | str starts-with "unix://") {
    error make {msg: "Glance updates requires a Docker Unix socket"}
  }
  $endpoint | str replace "unix://" ""
}

# inspect local containers and images
def inspect-local [socket: path resource: string ids: list<string>]: nothing -> list<record> {
  $ids
  | each {|id| {id: $id response: (engine-get $socket $"/($resource)/($id)/json")} }
  | each { inspect-result $resource }
  | compact
}

# bould one update-check row from a container and its image
def normalize-local-image [container: record image: any]: nothing -> any {
  if $image == null { return null }
  let reference = ($container.Config?.Image? | default "")
  let tagged = (
    [$reference ($image.RepoTags?.0? | default "")]
    | where {|ref| ($ref | is-not-empty) and not ($ref | str starts-with "sha256:") }
    | first
  )
  if ($tagged | is-empty) or ($tagged | str contains "@sha256:") { return null }

  let parsed = (parse-reference $tagged)
  let labels = $image.Config?.Labels?
  let link = (
    [$labels."org.opencontainers.image.source"? $labels."org.opencontainers.image.url"?]
    | compact
    | where {|url| ($url | is-not-empty) }
    | first
  )
  let digests = (
    $image.RepoDigests?
    | default []
    | each {|digest| $digest | split row "@" | get -o 1 }
    | compact
    | uniq
  )
  $parsed | merge {local_digests: $digests url: ($link | default (fallback-url $parsed.display_registry $parsed.repo))}
}

# check whether a registry requests authentication and fetches a pull token for the repositories being checked
def discover-registry-auth [registry: string repos: list<string>]: nothing -> record {
  let response = (registry-get $"https://($registry)/v2/" 10sec {})
  if $response.status? != 401 { return $EMPTY_AUTH }

  let challenge = (parse-auth-challenge (header-value $response.headers?.response? "www-authenticate"))
  {challenge: $challenge token: (fetch-token $challenge $repos)}
}

def check-major-tag [
  img: record
  prefix: string
  major: int
  suffix: string
  auth: record
]: nothing -> record {
  let limit = 32
  let beyond_limit = ($limit + 1)
  mut found = 0
  mut missing = $beyond_limit

  # Double the offset until a tag is missing, then bisect the remaining range.
  # This assumes major tags with this prefix and suffix are contiguous.
  while ($missing - $found) > 1 {
    let step = if $missing == $beyond_limit {
      [1 ($found * 2)] | math max
    } else {
      ($found + $missing) // 2
    }
    let candidate_tag = $"($prefix)($major + $step)($suffix)"
    let probe = (manifest-head $img.registry $img.repo $candidate_tag $auth)
    match $probe.status {
      200 => { $found = $step }
      404 => { $missing = $step }
      _ => { return (compare-digest $img $auth --tag-scan-incomplete) }
    }
  }

  if $found == 0 { return (compare-digest $img $auth) }
  version-update $img major $"($prefix)($major + $found)($suffix)"
}

const VERSION_TAG = (
  [
    '^(?P<prefix>v?)' # Optional conventional v prefix.
    '(?P<major>0|[1-9]\d*)\.' # Major and minor forbid leading zeroes.
    '(?P<minor>0|[1-9]\d*)'
    '(?:\.(?P<patch>0|[1-9]\d*))?' # Match two- and three-part tags.
    '(?P<suffix>[-+][A-Za-z][A-Za-z0-9._-]*)?$' # Preserve variants such as -alpine.
  ] | str join ''
)

def parse-semver-tag [tag: string]: nothing -> any {
  let parsed = ($tag | parse --regex $VERSION_TAG | first)
  if $parsed == null { return null }
  {
    parts: (if $parsed.patch == null { 2 } else { 3 })
    prefix: $parsed.prefix
    major: ($parsed.major | into int)
    minor: ($parsed.minor | into int)
    patch: ($parsed.patch | default '0' | into int)
    suffix: ($parsed.suffix | default '')
    raw: $tag
  }
}

def check-semver-tag [img: record cur: record auth: record]: nothing -> record {
  let tags = (list-registry-tags $img $auth)
  if $tags == null {
    return (compare-digest $img $auth --tag-scan-incomplete)
  }

  let best = (
    $tags
    | each {|tag| parse-semver-tag $tag }
    | compact
    | where parts == $cur.parts
    | where prefix == $cur.prefix
    | where suffix == $cur.suffix
    | sort-by major minor patch
    | last
  )
  if $best == null { return (compare-digest $img $auth) }
  if $best.major > $cur.major { return (version-update $img major $best.raw) }
  if $best.major == $cur.major and $best.minor > $cur.minor {
    return (version-update $img minor $best.raw)
  }
  if $best.major == $cur.major and $best.minor == $cur.minor and $best.patch > $cur.patch {
    return (version-update $img patch $best.raw)
  }
  compare-digest $img $auth
}

def compare-digest [
  img: record
  auth: record
  --tag-scan-incomplete
]: nothing -> record {
  let checked = (check-current-digest $img $auth)
  if not $tag_scan_incomplete { return $checked }

  let result = ($checked | insert result.tag_scan_incomplete true)
  if $checked.status == "up_to_date" {
    return ($result | update status "unknown" | insert result.current_tag_matches true)
  }
  $result
}

def check-current-digest [img: record auth: record]: nothing -> record {
  let head = (manifest-head $img.registry $img.repo $img.tag $auth)
  if $head.status != 200 or ($head.digest | is-empty) {
    let err_msg = if ($head.error | is-not-empty) { $head.error } else { $"manifest check returned ($head.status)" }
    return {
      reference: $img.reference
      url: $img.url
      status: "unknown"
      result: {has_update: false info: {} error: $err_msg}
    }
  }

  if ($head.digest in $img.local_digests) {
    {
      reference: $img.reference
      url: $img.url
      status: "up_to_date"
      result: {has_update: false info: {}}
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

const HUB_ALIASES = ["docker.io" "index.docker.io" "registry-1.docker.io"]

const DOCKER_HUB = "registry-1.docker.io"

# Turn the image URL to a registry lookup
def parse-reference [raw: string]: nothing -> record {
  let parsed = (split-tag $raw)
  let first = $parsed.segments.0
  let explicit_registry = (($parsed.segments | length) > 1) and (
    ($first | str contains ".") or ($first | str contains ":") or $first == "localhost"
  )
  let registry = if $explicit_registry and ($first not-in $HUB_ALIASES) { $first } else { $DOCKER_HUB }
  let segments = if $explicit_registry { $parsed.segments | skip 1 } else { $parsed.segments }
  let name = ($segments | str join "/")
  let tag = $parsed.tag
  let is_hub = $registry == $DOCKER_HUB
  let repo = if $is_hub and ($segments | length) == 1 { $"library/($name)" } else { $name }
  let display_name = if not $is_hub {
    $"($registry)/($repo)"
  } else if $explicit_registry and ($segments | length) == 2 and $segments.0 == "library" {
    $segments.1
  } else {
    $name
  }

  {
    reference: $"($display_name):($tag)"
    registry: $registry
    display_registry: (if $is_hub { "docker.io" } else { $registry })
    repo: $repo
    tag: $tag
    key: $"($registry)/($repo):($tag)"
  }
}

def fallback-url [display_registry: string repo: string]: nothing -> string {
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
  {realm: $realm service: $service}
}

def header-value [headers: any name: string]: nothing -> string {
  $headers
  | default []
  | where {|h| ($h.name | str lowercase) == $name }
  | get -o 0.value
  | default ""
}

# Fetch auth token
def fetch-token [challenge: record repos: list<string>]: nothing -> any {
  if ($challenge.realm | is-empty) { return null }

  let params = (
    [$challenge.service]
    | where { is-not-empty }
    | each {|service| {key: service value: $service} }
    | append ($repos | uniq | each {|repo| {key: scope value: $"repository:($repo):pull"} })
    | url build-query
  )
  let separator = if ($challenge.realm | str contains "?") { "&" } else { "?" }
  let response = (registry-get $"($challenge.realm)($separator)($params)" 15sec {})
  if $response.status? != 200 { return null }
  $response.body?.token? | default $response.body?.access_token?
}

# Ask the registry for the headers for one particular tag
def manifest-head [registry: string repo: string tag: string auth: record]: nothing -> record {
  let url = $"https://($registry)/v2/($repo)/manifests/($tag)"
  let first = (probe-manifest $url $auth.token)
  if $first.status != 401 { return $first }

  let token = (fetch-token $auth.challenge [$repo])
  if ($token | is-empty) { return $first }
  probe-manifest $url $token
}

# Registry pagination uses Link: <URL>; rel="next".
const NEXT_LINK = '<([^>]+)>;\s*rel="next"'

# List the top 5k registry tags for the image
# Partials scan fall back to digest checks in parent
def list-registry-tags [img: record auth: record]: nothing -> any {
  let origin = $"https://($img.registry)"
  let headers = (auth-headers $auth.token "application/json")
  mut next_url = $"($origin)/v2/($img.repo)/tags/list?n=1000"
  mut tags = []

  for _ in 1..5 {
    let page = (registry-get $next_url 15sec $headers)
    if $page.status? != 200 { return null }
    $tags = ($tags | append ($page.body?.tags? | default []))
    let link = (header-value $page.headers?.response? "link" | parse --regex $NEXT_LINK | get -o 0.capture0)
    if $link == null { return $tags }
    if ($link | str starts-with $"($origin)/") {
      $next_url = $link
    } else if ($link | str starts-with '/') and not ($link | str starts-with '//') {
      $next_url = $"($origin)($link)"
    } else {
      return null
    }
  }
  null
}

# Separate the name from the tag of the repo
def split-tag [raw: string]: nothing -> record {
  let path = ($raw | split row "@" | first | split row "/")
  let leaf = ($path | last | split row --number 2 ":")
  {segments: ($path | drop 1 | append $leaf.0) tag: ($leaf.1? | default "latest")}
}

const MANIFEST_ACCEPT = (
  [
    "application/vnd.oci.image.index.v1+json"
    "application/vnd.docker.distribution.manifest.list.v2+json"
    "application/vnd.oci.image.manifest.v1+json"
    "application/vnd.docker.distribution.manifest.v2+json"
  ] | str join ", "
)

# Probe the URL for the manifest once
def probe-manifest [url: string token: any]: nothing -> record<status: int, digest: string, error: string> {
  let response = (
    try {
      http head --full --allow-errors --max-time 15sec -H (auth-headers $token $MANIFEST_ACCEPT) $url
    } catch {|err|
      {status: 0 transport_error: ($err.msg? | default "manifest request failed")}
    }
  )
  if $response.status == 0 { return {status: 0 digest: "" error: $response.transport_error} }
  let status = $response.status
  let digest = (header-value $response.headers?.response? "docker-content-digest")
  let message = if $status in [200 404] { "" } else { $"manifest check returned HTTP ($status)" }
  {status: $status digest: $digest error: $message}
}

def auth-headers [token: any accept: string]: nothing -> record {
  let headers = {Accept: $accept}
  if ($token | is-empty) { return $headers }
  $headers | insert Authorization $"Bearer ($token)"
}

# Inspect local docker results
def inspect-result [resource: string]: record -> any {
  let row = $in
  let status = $row.response.status
  match $status {
    200 => { $row.response.body }
    404 => { null }
    _ => { error make {msg: $"Docker inspect failed for ($resource)/($row.id): HTTP ($status)"} }
  }
}

def engine-get [socket: path route: string]: nothing -> record {
  http get --unix-socket $socket --full --allow-errors --max-time 15sec $"http://localhost($route)"
}

def version-update [img: record kind: string tag: string]: nothing -> record {
  {
    reference: $img.reference
    url: $img.url
    status: $kind
    result: {
      has_update: true
      info: {type: "version" version_update_type: $kind current_version: $img.tag new_version: $tag}
    }
  }
}

# HTTP status failures are values, only transport failures need a catch
def registry-get [url: string timeout: duration headers: record]: nothing -> any {
  try { http get --full --allow-errors --max-time $timeout -H $headers $url } catch { null }
}
