# AMD Ryzen desktop CPU (written for the 9950X3D: two CCDs, one with 3D V-Cache).
{ config, lib, ... }:

lib.mkIf config.dotfiles.hardware.amdCpu.enable {
  hardware.cpu.amd.updateMicrocode = true;

  # amd-pstate in "active" (EPP) mode: the CPU picks its own clocks, steered
  # by the power profile (Plasma's battery/power applet, power-profiles-daemon)
  # and by GameMode, which switches to "performance" while a game runs. This is
  # the kernel default on Zen 5; stated so it stays that way.
  boot.kernelParams = [ "amd_pstate=active" ];

  # X3D CPUs with two CCDs: the amd_3d_vcache driver lets the scheduler prefer
  # the V-Cache CCD ("cache") or the higher-clocked one ("frequency"). Games
  # gain from the cache; long compiles slightly from frequency. Prefer cache.
  # The driver loads by itself (ACPI device AMDI0101); this sets the mode when
  # it binds. Check or change it live:
  #   cat /sys/bus/platform/drivers/amd_x3d_vcache/AMDI0101:00/amd_x3d_mode
  #   echo frequency | sudo tee /sys/bus/platform/drivers/amd_x3d_vcache/AMDI0101:00/amd_x3d_mode
  services.udev.extraRules = ''
    ACTION=="add|bind", SUBSYSTEM=="platform", DRIVER=="amd_x3d_vcache", ATTR{amd_x3d_mode}="cache"
  '';
}
