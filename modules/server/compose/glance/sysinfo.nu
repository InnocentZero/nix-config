def fmt-gib [bytes: filesize]: nothing -> string {
  let gib = (($bytes | into int) / (1gib | into int) | into string --decimals 1)
  $"($gib) GB"
}

def fmt-kbs [bytes_per_sec: int]: nothing -> string {
  let clamped = ([$bytes_per_sec, 0] | math max)
  let val = ($clamped / (1kib | into int) | into string --decimals 2)
  $"($val) KB/s"
}

def physical-disks []: nothing -> list<string> {
  ^lsblk --json --nodeps -o NAME,TYPE
  | from json
  | get -o blockdevices
  | default []
  | where type == "disk" and name !~ '^zram'
  | get name
}

def sample-disk-io [disks: list<string>]: nothing -> record<read: string, write: string> {
  if ($disks | is-empty) {
    sleep 1sec
    { read: "0.0 MB/s", write: "0.0 MB/s" }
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
      read: $"($read_mbs | into string --decimals 1) MB/s"
      write: $"($write_mbs | into string --decimals 1) MB/s"
    }
  }
}

def detect-iface []: nothing -> string {
  let non_virtual = '^(lo|wt\d+|docker\d+|br-|veth)'
  let default_iface = (
    ^ip -j route show default
    | from json
    | where { |r| ($r | get -o dev | default "") !~ $non_virtual }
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

def read-net [iface: string]: nothing -> record<rx: int, tx: int> {
  let row = (sys net | where name == $iface | get -o 0)
  if $row == null {
    { rx: 0, tx: 0 }
  } else {
    {
      rx: ($row.recv | into int)
      tx: ($row.sent | into int)
    }
  }
}

def disk-percent [disks: table, mountpoint: string]: nothing -> string {
  let row = (
    $disks
    | where mount == $mountpoint
    | get -o 0
    | default ($disks | where mount == "/" | get -o 0)
  )
  if $row == null or ($row.total | into int) == 0 {
    "N/A"
  } else {
    let total = ($row.total | into int)
    let used = ($total - ($row.free | into int))
    let pct = (($used * 100 / $total) | math round | into int)
    $"($pct)%"
  }
}

def get-cpu-temp []: nothing -> string {
  let temps = (sys temp | where temp > 0 and temp < 150)
  let preferred = (
    $temps
    | where unit =~ '(?i)(package|tctl|tdie|cpu)'
    | get -o 0
    | default ($temps | where unit =~ '(?i)(coretemp|k10temp)' | get -o 0)
    | default ($temps | get -o 0)
  )
  if $preferred == null {
    "N/A"
  } else {
    $"($preferred.temp | math round | into int) °C"
  }
}

def get-netbird []: nothing -> record<ip: string, IPv6: string, online: string, total: string> {
  let nb = (
    try {
      let res = (^netbird status --json | complete)
      if $res.exit_code == 0 { $res.stdout | from json } else { null }
    } catch {
      null
    }
  )

  if $nb == null {
    { ip: "N/A", IPv6: "N/A", online: "N/A", total: "N/A" }
  } else {
    {
      ip: ($nb | get -o netbirdIp | default "N/A")
      IPv6: ($nb | get -o netbirdIpv6 | default "N/A")
      online: ($nb | get -o peers.connected | default 0 | into string)
      total: ($nb | get -o peers.total | default 0 | into string)
    }
  }
}

def main [output: path = "/home/innocentzero/docker/state/glance/sysinfo.json"] {
  let phys_disks = (physical-disks)
  let iface = (detect-iface)

  # iostat -y 1 1 sleeps 1s internally, so bracketing it with read-net measures both across the same 1s window.
  let net1 = (read-net $iface)
  let disk_io = (sample-disk-io $phys_disks)
  let net2 = (read-net $iface)

  let cpu_usage = (sys cpu --long | get cpu_usage | math avg | math round | into int)
  let host = (sys host)
  let mem = (sys mem)
  let disks = (sys disks)

  let payload = {
    hostname: ($host.name | default $host.hostname)
    ram: {
      total: (fmt-gib $mem.total)
      used: (fmt-gib ($mem.total - $mem.available))
      free: (fmt-gib $mem.free)
      cached: (fmt-gib ([$mem.available - $mem.free, 0b] | math max))
    }
    cpu: {
      usage: $"($cpu_usage)%"
      temp: (get-cpu-temp)
    }
    disk: {
      root: (disk-percent $disks "/")
      home: (disk-percent $disks "/home")
    }
    diskIO: $disk_io
    netbird: (get-netbird)
    net: {
      interface: $iface
      down: (fmt-kbs ($net2.rx - $net1.rx))
      up: (fmt-kbs ($net2.tx - $net1.tx))
    }
  }

  let tmp_output = $"($output).tmp"
  $payload | to json | save -f $tmp_output
  mv -f $tmp_output $output
}
