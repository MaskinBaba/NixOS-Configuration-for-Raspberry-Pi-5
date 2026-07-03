{ config, pkgs, inputs, ... }:
let
  pkgs-unstable = import inputs.nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
  };
in
{
  imports = [
    ./hardware-configuration.nix
    ./sops.nix
    # ./../../modules/server/immich.nix
    # ./../../modules/server/dashboard.nix
    # ./../../modules/server/onlyoffice.nix
    # ./../../modules/server/vault.nix
    # ./../../modules/server/servarr.nix
    # ./../../modules/server/torrent.nix
  ];

  # System tags
  system.nixos.tags =
    let
      cfg = config.boot.loader.raspberry-pi;
    in
    [
      "raspberry-pi-${cfg.variant}"
      cfg.bootloader
      config.boot.kernelPackages.kernel.version
    ];

  boot.initrd.systemd.enable = false;

  # Enable Fwupd
  services.fwupd.enable = true;


  nix.gc = {
    automatic = true;
    dates = "daily";
    options = "--delete-older-than 14d";
  };

  nix.settings = {
    auto-optimise-store = true;
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    substituters = [
      "https://nixos-raspberrypi.cachix.org"
      "https://cache.nixos.org/"
      "https://attic.mintux.de/cameo007"
    ];
    trusted-public-keys = [
      "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
      "cameo007:rZXjerhPngqzNCb4U0M8Z874xlvqG7zqARhw/bxl0YY="
    ];
  };

  nix.nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];

  # Networking
  networking = {
    hostName = "marinefordv2";
    networkmanager.enable = true;
    nameservers = [ "1.1.1.1" "1.0.0.1" ];

    # Enable firewall
    firewall = {
      enable = true;
      allowedTCPPorts = [ 22 80 8080 ]; # SSH
      allowedUDPPorts = [ ];
    };

    # Use iwd instead of wpa_supplicant. It has a user friendly CLI
    # wireless.enable = false;
    # wireless.iwd.enable = true;
  };

  # Set your time zone.
  time.timeZone = "Asia/Kolkata";
  networking.timeServers = [
    "ptbtime1.ptb.de"
    "ptbtime2.ptb.de"
    "ptbtime3.ptb.de"
    "ptbtime4.ptb.de"
  ];

  # Set NTS servers
  services.chrony = {
    enable = true;
    enableNTS = true;
    servers = [
      "ptbtime1.ptb.de"
      "ptbtime2.ptb.de"
      "ptbtime3.ptb.de"
      "ptbtime4.ptb.de"
    ];
  };
  
  i18n.defaultLocale = "en_US.UTF-8";

  # Enable sound with ALSA.
  security.rtkit.enable = true;
  # hardware.alsa.enable = true;

  # Enable Bluetooth
  hardware.bluetooth.enable = true;

  # Enable Git
  # programs.git.enable = true;
  # programs.git.config.safe.directory = "/etc/nixos";

  # Disable root user
  # users.users.root.hashedPassword = "";

  # Don't require sudo/root to `reboot` or `poweroff`.
  security.polkit = {
    enable = true;
    extraConfig = ''
      polkit.addRule(function (action, subject) {
        if (
          subject.isInGroup("users") &&
          [
            "org.freedesktop.login1.reboot",
            "org.freedesktop.login1.reboot-multiple-sessions",
            "org.freedesktop.login1.power-off",
            "org.freedesktop.login1.power-off-multiple-sessions",
          ].indexOf(action.id) !== -1
        ) {
          return polkit.Result.YES;
        }
      });
    '';
  };

  # Limit journald log size
  services.journald.extraConfig = "SystemMaxUse=100M";

  # Enable OpenSSH server
  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "yes";
    settings.PasswordAuthentication = true;
    settings.KbdInteractiveAuthentication = true;
    settings = {
      UseDns = false;
      Macs = [
        "hmac-sha2-512-etm@openssh.com"
        "hmac-sha2-256-etm@openssh.com"
        "umac-128-etm@openssh.com"
        "hmac-sha2-256"
      ];
    };
  };

  services.printing.enable = true;

  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };

  services.nginx = {
    enable = true;
    virtualHosts.localhost = {
      # locations."/" = {
      #   return = "200 '<html><body>Its working</body></html>'";
      #   extraConfig = ''
      #     default_type text/html;
      #   '';
      # };
      # listen = [ { addr = "127.0.0.1"; port = 8080; } ];
    };
  };

  environment.etc."nextcloud-admin-pass".source = config.sops.secrets."server/nextcloud_admin".path;
  services.nextcloud = {
    enable = true;
    package = pkgs.nextcloud32;
    hostName = "localhost";
    config = {
      adminpassFile = "/etc/nextcloud-admin-pass";
      dbtype = "sqlite";
    };
    settings = {
      trusted_domains = [
        "192.168.1.14"
        "127.0.0.1"
        "maskinscache.xyz"
        "nc.maskinscache.xyz"
        "ignat.ns.cloudflare.com"
        "rihana.ns.cloudflare.com"
      ];
    };
  };

  # services.filebrowser = {
  #   enable = true;
  #   user = "maskin";
  #   settings.port = 8070;
  # };

  # services.cloudflared = {
  #   enable = true;
  #   # package = "pkgs.cloudflared";
  #   tunnels = {
  #     "1cbc7afb-97ee-487a-80c0-1e74f6960f3d" = {
  #       # credentialsFile = "/var/lib/cloudflared/1cbc7afb-97ee-487a-80c0-1e74f6960f3d.json";
  #       credentialsFile = config.sops.secrets."server/marineford_cf_tunnel_keys".path;
  #       ingress = {
  #         "nc.maskinscache.xyz" = "http://localhost:80";
  #         # "nc.maskinscache.xyz" = {
  #         #   service = "http://localhost:80";
  #         #   # path = "/*.(jpg|png|css|js)";
  #         # };
  #         # "www.nc.maskinscache.xyz" = "http://localhost:80";
  #       };
  #       default = "http_status:404";
  #     };
  #   };
  # };

  # services.jellyfin = {
  #   enable = true;
  #   openFirewall = true;
  #   user = "maskin";
  # };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.maskin = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "dialout" "video" "plugdev" ];
    shell = pkgs.zsh;
    packages = with pkgs; [
      tree
    ];
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    # autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    shellAliases = {
      ll = "ls -l";
      update = "sudo nixos-rebuild switch --flake .#punkhazard";
    };
    # history.size = 10000;
  };

  programs.firefox.enable = true;

  environment.systemPackages = (with pkgs; [
    vim 
    tmux
    wget
    # git
    cloudflared
    htop
    fastfetch
    neovim
    sops
    eza
    wget
  ])

  ++

  (with pkgs-unstable; [
    home-manager
  ]);

  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };



  # Do not take down the network for too long when upgrading,
  # This also prevents failures of services that are restarted instead of stopped.
  # It will use `systemctl restart` rather than stopping it with `systemctl stop`
  # followed by a delayed `systemctl start`.
  systemd.services = {
    systemd-networkd.stopIfChanged = false;
    # Services that are only restarted might be not able to resolve when resolved is stopped before
    systemd-resolved.stopIfChanged = false;
  };

  services.udev.extraRules = ''
    # Ignore partitions with "Required Partition" GPT partition attribute
    # On our RPis this is firmware (/boot/firmware) partition
    ENV{ID_PART_ENTRY_SCHEME}=="gpt", \
      ENV{ID_PART_ENTRY_FLAGS}=="0x1", \
      ENV{UDISKS_IGNORE}="1"
  '';

  # Allow unfree packages
  nixpkgs.config = {
    allowUnfree = true;
  };

  system.stateVersion = "23.05";
}
