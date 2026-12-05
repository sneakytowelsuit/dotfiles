# PLACEHOLDER: replace this whole file with the one generated on battlestation.
#
#   cp /etc/nixos/hardware-configuration.nix ~/Development/dotfiles/nixos/hosts/battlestation/
#
# (See nixos/README.md, "Setting up battlestation".) It exists so the flake
# evaluates and CI can check battlestation before the real file is committed.
# The disks below are made up, so the check at the bottom refuses to switch
# or boot into a system built from this file.
{ lib, modulesPath, ... }:

{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "ahci"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.kernelModules = [ "kvm-amd" ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/PLACEHOLDER-root";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/PLACEHOLDER-boot";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  system.preSwitchChecks.placeholderHardwareConfiguration = ''
    echo "battlestation still uses the placeholder hosts/battlestation/hardware-configuration.nix."
    echo "Copy /etc/nixos/hardware-configuration.nix over it (and git add it) first."
    exit 1
  '';
}
