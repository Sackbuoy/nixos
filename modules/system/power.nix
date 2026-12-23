# Power management configuration module
#
# Default backend is power-profiles-daemon, which AMD and Framework recommend
# for Ryzen 7040 laptops: on amd-pstate-epp it drives the EPP hint, the ACPI
# platform_profile (firmware power limits), per-core CPU boost (off in
# power-saver), and amdgpu panel power savings (ABM) together. A small service
# switches the profile when the charger is plugged in or pulled, so it is as
# hands-off as auto-cpufreq.
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.mySystem.power;
  ppd = config.services.power-profiles-daemon.package;

  # Picks the profile for the current power source. Run at boot and on every
  # power_supply change (see the udev rule below).
  ppdAuto = pkgs.writeShellScript "ppd-auto" ''
    online=0
    for s in /sys/class/power_supply/*; do
      [ "$(cat "$s/type" 2>/dev/null)" = Mains ] || continue
      [ "$(cat "$s/online" 2>/dev/null)" = 1 ] && online=1
    done

    if [ "$online" = 1 ]; then
      profile=${cfg.ppd.acProfile}
    else
      profile=${cfg.ppd.batteryProfile}
    fi

    # PPD sets per-core boost itself. Don't touch the global
    # cpufreq/boost knob: with it at 0 the kernel rejects PPD's per-core
    # writes and every profile change fails.
    exec ${ppd}/bin/powerprofilesctl set "$profile"
  '';
in {
  options.mySystem.power = {
    enable = mkEnableOption "laptop power management";

    backend = mkOption {
      type = types.enum ["power-profiles-daemon" "auto-cpufreq"];
      default = "power-profiles-daemon";
      description = "Which daemon manages CPU/platform power.";
    };

    ppd = {
      batteryProfile = mkOption {
        type = types.enum ["power-saver" "balanced" "performance"];
        default = "power-saver";
        description = "Profile applied automatically when on battery.";
      };

      acProfile = mkOption {
        type = types.enum ["power-saver" "balanced" "performance"];
        default = "balanced";
        description = "Profile applied automatically when on AC.";
      };
    };

    pcieAspmPowersupersave = mkOption {
      type = types.bool;
      default = true;
      description = ''
        Boot with pcie_aspm.policy=powersupersave (enables ASPM L1 substates).
        Turn off if NVMe or Wi-Fi misbehave after resume.
      '';
    };

    # auto-cpufreq backend settings
    batteryGovernor = mkOption {
      type = types.enum ["powersave" "schedutil" "conservative" "ondemand" "performance"];
      default = "powersave";
      description = "CPU governor when on battery (auto-cpufreq backend)";
    };

    batteryTurbo = mkOption {
      type = types.enum ["never" "auto" "always"];
      default = "never";
      description = "Turbo boost when on battery (auto-cpufreq backend)";
    };

    chargerGovernor = mkOption {
      type = types.enum ["powersave" "schedutil" "conservative" "ondemand" "performance"];
      default = "performance";
      description = "CPU governor when charging (auto-cpufreq backend)";
    };

    chargerTurbo = mkOption {
      type = types.enum ["never" "auto" "always"];
      default = "auto";
      description = "Turbo boost when charging (auto-cpufreq backend)";
    };
  };

  config = mkIf cfg.enable (mkMerge [
    # ── Backend-independent laptop tweaks ─────────────────────────
    {
      boot.kernelParams = optional cfg.pcieAspmPowersupersave "pcie_aspm.policy=powersupersave";

      # Wi-Fi power saving (NetworkManager defaults to leaving it to the driver)
      networking.networkmanager.wifi.powersave = mkDefault true;
    }

    # ── power-profiles-daemon ─────────────────────────────────────
    (mkIf (cfg.backend == "power-profiles-daemon") {
      services.auto-cpufreq.enable = false;
      services.tlp.enable = false;
      services.power-profiles-daemon.enable = true;

      systemd.services.ppd-auto = {
        description = "Pick power profile for current power source";
        after = ["power-profiles-daemon.service"];
        requires = ["power-profiles-daemon.service"];
        # PPD itself is After=multi-user.target / WantedBy=graphical.target;
        # hooking this to multi-user.target creates an ordering cycle.
        wantedBy = ["graphical.target"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = ppdAuto;
        };
      };

      services.udev.extraRules = ''
        SUBSYSTEM=="power_supply", ATTR{type}=="Mains", RUN+="${pkgs.systemd}/bin/systemctl start --no-block ppd-auto.service"
      '';
    })

    # ── auto-cpufreq ──────────────────────────────────────────────
    (mkIf (cfg.backend == "auto-cpufreq") {
      services.power-profiles-daemon.enable = false;

      services.auto-cpufreq = {
        enable = true;
        settings = {
          battery = {
            governor = cfg.batteryGovernor;
            turbo = cfg.batteryTurbo;
            energy_performance_preference = "power";
            platform_profile = "low-power";
          };
          charger = {
            governor = cfg.chargerGovernor;
            turbo = cfg.chargerTurbo;
          };
        };
      };
    })
  ]);
}
