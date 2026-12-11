{
  # Host side of Moshi (getmoshi.app): the phone connects to the normal
  # OpenSSH server, and `mosh` keeps that session alive across network changes.
  # No port forwarding is configured here, but these firewall rules are
  # interface-agnostic: 22/tcp and mosh's UDP range are accepted on every
  # network the laptop joins, including a future tailnet.
  #
  # ~/.ssh/authorized_keys is deliberately left user-owned so Moshi's Easy
  # Pair (`moshi-hook host setup`) or a manual step can add the phone's key.
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  # One mosh-server UDP port per session, in mosh's default range.
  networking.firewall.allowedUDPPortRanges = [
    {
      from = 60000;
      to = 61000;
    }
  ];
}
