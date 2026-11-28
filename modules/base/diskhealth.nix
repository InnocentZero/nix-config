#| # On-demand disk health checks
#|
#| I moved the SMART tools out of the desktop setup so both hosts can check
#| their drives. I kept `smartd` off: I want `smartctl` for manual checks,
#| without committing to background polling or alerts. Glance already reports
#| host metrics.
#|
#| - [ ] Check which drives support SMART and add their health to the Glance status
#|   script (`sysinfo.nu`).
#|
{ pkgs, ... }:

{
  #| Provides `smartctl` for manual checks.
  environment.systemPackages = [ pkgs.smartmontools ];
}
