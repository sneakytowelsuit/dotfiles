# AMD Radeon GPU (written for the RX 9070 XT, RDNA 4). The amdgpu kernel
# driver and Mesa's RADV Vulkan driver do the work; both need to be recent for
# RDNA 4, which the latest kernel and nixos-unstable's Mesa are.
{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.dotfiles.hardware.amdGpu.enable {
  # Load amdgpu in the initrd: the boot screen and SDDM come up at native
  # resolution, without a mode switch.
  hardware.amdgpu.initrd.enable = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # 32-bit Vulkan/OpenGL, for Steam and older games
  };

  # OpenCL through ROCm (Blender, Darktable, compute tools).
  hardware.amdgpu.opencl.enable = true;

  environment.systemPackages = with pkgs; [
    amdgpu_top # live GPU load, clocks, VRAM, power, temps (amdgpu_top --gui)
    nvtopPackages.amd # htop-style GPU process monitor
    vulkan-tools # vulkaninfo, vkcube
    clinfo # check OpenCL
  ];

  # ROCm tools (and the ollama service) use /dev/kfd and the render node.
  users.users.austin.extraGroups = [
    "render"
    "video"
  ];
}
