#| # On-demand disk health checks
#|
#| I've kept `smartd` off: I want `smartctl` for manual checks,
#| without committing to background polling or alerts. Glance already reports
#| host metrics on a timet anyways.
#|
#| - [ ] Check which drives support SMART and add their health to the Glance status
#|   script (`sysinfo.nu`).
#|
{ pkgs, ... }:

{
  #| Provides `smartctl` for manual checks
  environment.systemPackages = [ pkgs.smartmontools ];
}
