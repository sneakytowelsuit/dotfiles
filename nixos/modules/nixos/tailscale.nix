# Tailscale: reach this machine (and your others) over a private tailnet.
# After the first rebuild, join once with `sudo tailscale up` and sign in.
{ config, lib, ... }:

lib.mkIf config.dotfiles.tailscale.enable {
  services.tailscale = {
    enable = true;
    # Opens UDP 41641 so peers can connect directly instead of via relays.
    openFirewall = true;
    # Lets this machine act as a client of subnet routes and exit nodes.
    useRoutingFeatures = "client";
  };

  # tailscale0 is trusted: the tailnet's own ACLs decide who may reach what.
  networking.firewall.trustedInterfaces = [ "tailscale0" ];
}
