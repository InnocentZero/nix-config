#| # Idle warning and lock screen
#|
#| Warn before suspending, then ask logind to lock before the machine sleeps.
#| Hyprlock shows time, date, notifications, and the battery on the lock screen.
#|
{
  pkgs,
  lib,
  config,
  ...
}:

lib.mkMerge [
  {
    #| idle daemon
    userconfig.services.hypridle = {
      enable = true;
      settings = {
        general = {
          before_sleep_cmd = "${lib.getExe' pkgs.systemd "loginctl"} lock-session";
          lock_cmd = "${lib.getExe' pkgs.procps "pidof"} hyprlock || ${lib.getExe config.programs.hyprlock.package}";
          inhibit_sleep = 1;
        };
        listener = [
          {
            #| Warn 15 seconds before the suspend action.
            timeout = 45;
            on-timeout = "${lib.getExe' pkgs.libnotify "notify-send"} --app-name=screenlockwarning \"Screen will lock soon\"";
          }
          {
            timeout = 60;
            on-timeout = "systemctl suspend";
          }
        ];
      };
    };

  }
  {
    #| locker
    programs.hyprlock.enable = true;

    userconfig.programs.hyprlock = {
      enable = true;
      settings = {
        "$font" = "Monospace";

        general = {
          hide_cursor = false;
          ignore_empty_input = true;
        };

        animations = {
          enabled = true;
          bezier = [
            "linear, 1, 1, 0, 0"
          ];
          animation = [
            "fadeIn, 1, 5, linear"
            "fadeOut, 1, 5, linear"
            "inputFieldDots, 1, 2, linear"
          ];
        };
        background = {
          monitor = "";
          path = "screenshot";
          blur_passes = 2;
        };

        input-field = {
          monitor = "";

          size = "20%, 5%";
          outline_thickness = 3;

          inner_color = "rgba(0, 0, 0, 0.0)";

          outer_color = "rgba(33ccffee) rgba(00ff99ee) 45deg";
          check_color = "rgba(00ff99ee) rgba(ff6633ee) 120deg";
          fail_color = "rgba(ff6633ee) rgba(ff0066ee) 40deg";

          font_color = "rgb(143, 143, 143)";
          fade_on_empty = false;
          rounding = 15;

          font_family = "$font";
          placeholder_text = "Input password...";
          fail_text = "$PAMFAIL";

          dots_size = 0.4;
          dots_spacing = 0.3;

          position = "0, -20";
          halign = "center";
          valign = "center";
        };

        label = [
          {
            monitor = "";
            text = "$TIME";
            font_size = 90;
            font_family = "$font";

            position = "-30, 0";
            halign = "right";
            valign = "top";
          }

          {
            monitor = "";
            text = ''cmd[update:60000] date +"%A, %d %B %Y"'';
            font_size = 25;
            font_family = "$font";

            position = "-30, -150";
            halign = "right";
            valign = "top";
          }

          {
            monitor = "";
            text = ''
              cmd[update:180000] ${lib.getExe pkgs.nushell} -c '\
                   let count = ${lib.getExe' pkgs.mako "makoctl"} list \
                          | lines \
                          | where {|line| $line =~ "Notification"} \
                          | length; \
                          if $count == 0 {\
                              print "󰂚  No notifications"; \
                          } else if $count == 1 { \
                              print $"󰂚  1 notification"; \
                          } else { \
                              print $"󰂚  ($count) notifications"; \
                          }'
            '';
            font_size = 22;
            font_family = "$font";

            position = "-30, -210";
            halign = "right";
            valign = "top";
          }

          {
            monitor = "";
            text = ''
              cmd[update:60000] "${lib.getExe pkgs.bash}" -c '\
                                 b=$(cat /sys/class/power_supply/BAT0/capacity);\
                                        echo "🔋 ''${b}%"'
            '';
            font_size = 22;
            font_family = "$font";

            position = "-30, -260";
            halign = "right";
            valign = "top";
          }
        ];

      };
    };
  }
]
