def main [output: path = "/home/innocentzero/docker/state/glance/sysinfo.json"] {
  let phys_disks = (physical-disks)
  let iface = (detect-iface)

  # Sample network counters around iostat's one-second disk sample.
  let net1 = (read-net $iface)
  let sample = (
    timeit --output {
      let disk_io = (sample-disk-io $phys_disks)
      {disk_io: $disk_io net: (read-net $iface)}
    }
  )
  let net2 = $sample.output.net

  let cpu_usage = (sys cpu --long | get cpu_usage | math avg | math round)
  let host = (sys host)
  let mem = (sys mem)
  let disks = (sys disks)

  let payload = {
    hostname: ($host.hostname | default $host.name)
    ram: {
      total_bytes: $mem.total
      used_bytes: ($mem.total - $mem.available)
      free_bytes: $mem.free
      cached_bytes: ([$mem.available - $mem.free 0b] | math max)
    }
    cpu: (
      {
        usage_percent: $cpu_usage
        temp_celsius: (cpu-temperature (sys temp))
      } | compact
    )
    disk: (
      {
        root_percent: (disk-percent $disks "/")
        home_percent: (disk-percent $disks "/home")
      } | compact
    )
    diskIO: $sample.output.disk_io
    netbird: (get-netbird)
    net: {
      interface: $iface
      down_bytes_per_sec: (net-rate ($net2.recv - $net1.recv) $sample.time)
      up_bytes_per_sec: (net-rate ($net2.sent - $net1.sent) $sample.time)
    }
  }

  let tmp_output = $"($output).tmp"
  $payload | to json | save -f $tmp_output
  mv -f $tmp_output $output
}

def physical-disks []: nothing -> list<string> {
  ^lsblk --json --nodeps -o NAME,TYPE
  | from json
  | get -o blockdevices
  | default []
  | where type == "disk" and name !~ '^zram'
  | get name
}

def detect-iface []: nothing -> string {
  let non_virtual = '^(lo|wt\d+|docker\d+|br-|veth)'
  let default_iface = (
    ^ip -j route show default
    | from json
    | where {|r| ($r | get -o dev | default "") !~ $non_virtual }
    | get -o 0.dev
  )

  if $default_iface != null {
    $default_iface
  } else {
    sys net
    | where name !~ $non_virtual
    | sort-by recv -r
    | get -o 0.name
    | default "N/A"
  }
}

def read-net [iface: string]: nothing -> record<recv: filesize, sent: filesize> {
  sys net | where name == $iface | select recv sent | get -o 0
  | default {recv: 0b sent: 0b}
}

def sample-disk-io [disks: list<string>]: nothing -> record<read_mib_per_sec: number, write_mib_per_sec: number> {
  if ($disks | is-empty) {
    sleep 1sec
    {read_mib_per_sec: 0 write_mib_per_sec: 0}
  } else {
    let stats = (
      ^iostat -d -m -y -o JSON 1 1 ...$disks
      | from json
      | get -o sysstat.hosts.0.statistics.0.disk
      | default []
    )
    let read_mbs = if ($stats | is-empty) { 0.0 } else { $stats | get "MB_read/s" | math sum }
    let write_mbs = if ($stats | is-empty) { 0.0 } else { $stats | get "MB_wrtn/s" | math sum }
    {
      read_mib_per_sec: $read_mbs
      write_mib_per_sec: $write_mbs
    }
  }
}

def cpu-temperature [sensors: table]: nothing -> any {
  let temps = ($sensors | where temp > 0 and temp < 150)
  let preferred = (
    $temps
    | where unit =~ '(?i)(package|tctl|tdie|cpu)'
    | get -o 0
    | default ($temps | where unit =~ '(?i)(coretemp|k10temp)' | get -o 0)
  )
  if $preferred == null {
    null
  } else {
    $preferred.temp | math round
  }
}

def disk-percent [disks: table mountpoint: string]: nothing -> any {
  let row = (
    $disks
    | where mount == $mountpoint
    | get -o 0
    | default ($disks | where mount == "/" | get -o 0)
  )
  let total = ($row.total? | default 0b)
  if $total == 0b { return null }
  let used = ($total - $row.free)
  (($used / $total) * 100) | math round
}

def get-netbird []: nothing -> record {
  let nb = (
    try {
      let res = (^netbird status --json | complete)
      if $res.exit_code == 0 { $res.stdout | from json } else { null }
    } catch {
      null
    }
  )

  if $nb == null {
    {}
  } else {
    {
      ip: ($nb | get -o netbirdIp)
      IPv6: ($nb | get -o netbirdIpv6)
      online_peers: ($nb | get -o peers.connected)
      total_peers: ($nb | get -o peers.total)
    } | compact
  }
}

def net-rate [delta: filesize elapsed: duration]: nothing -> filesize {
  ([$delta 0b] | math max) / ($elapsed / 1sec)
}
