# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config,  pkgs, ... }:


       
       
{

  imports = [
    /home/jimmy/projects/findprecinct/deploy/gopinfo.nix
    # Include the results of the hardware scan.
      ./hardware-configuration.nix
      <home-manager/nixos>
    ];
   services.xserver.videoDrivers = [ "nvidia" ];
   hardware.nvidia.open = true;
   services.qemuGuest.enable = true;
   virtualisation.libvirtd.enable = true;
   hardware.nvidia.package = config.boot.kernelPackages.nvidiaPackages.stable;
   services.udisks2.enable = true;
   hardware.ledger.enable = true;
    # Essentials only: available to every user and to root, and still there if
    # Home Manager breaks. Personal apps and dev tools live in ./home.nix.
    environment.systemPackages = with pkgs; [
       # Editors and core tools
       vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
       git
       wget
       rsync
       file
       tree
       killall
       htop-vim
       zsh

       # Archives
       zip
       unzip
       p7zip

       # Disks, filesystems and devices
       usbutils
       exfatprogs
       ntfs3g
       udiskie
       libmtp
       jmtpfs
       simple-mtpfs     # or jmtpfs
       alsa-utils

       # Desktop integration
       xdg-utils
       xdg-desktop-portal
       xdg-desktop-portal-gtk
       kdePackages.ksshaskpass
       noto-fonts
       noto-fonts-color-emoji

       # Networking and virtualisation (go with the services enabled below)
       tailscale
       wgnord
       virtualbox
       virt-manager
       virt-viewer
     ];

    # Home Manager, run as part of nixos-rebuild. Needs the home-manager channel:
    #   sudo nix-channel --add https://github.com/nix-community/home-manager/archive/release-25.11.tar.gz home-manager
    #   sudo nix-channel --update
    home-manager.useGlobalPkgs = true;    # same nixpkgs and allowUnfree as the system
    home-manager.useUserPackages = true;  # install into /etc/profiles/per-user/jimmy
    home-manager.backupFileExtension = "hm-backup";
    home-manager.users.jimmy = import ./home.nix;
    xdg.mime.enable = true;    
    xdg.mime.defaultApplications = {
        "inode/directory" = [ "fileBrowser.desktop" ];
    };


    nix = {
      extraOptions = ''
        experimental-features = nix-command flakes
      '';
    };

#services.udev.packages = with pkgs; [udev-rules libmtp ];


  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  services.tailscale = {
    enable = true;
    openFirewall = true;                 # opens UDP 41641 (WireGuard) automatically
    useRoutingFeatures = "client";       # or "server" if you’ll advertise routes
    # extraUpFlags = [ "--ssh" ];        # enable Tailscale SSH at boot
    # authKey = "tskey-..."              # optional: headless auth key
  };

  # Use latest kernel.
  nixpkgs.config.cudaSupport = true;
  networking.hostName = "NMC"; # Define your hostname.
  # Pick only one of the below networking options.
   #networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
   networking.networkmanager.enable = true;  # Easiest to use and most distros use this by default.

  # Set your time zone.
   time.timeZone = "America/Chicago";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  #i18n.defaultLocale = "en_US.UTF-8";
  #console = {
  #  font = "Lat2-Terminus16";
  #  keyMap = "us";
  #  useXkbConfig = true; # use xkb.options in tty.
  #};

  # Enable the X11 windowing system.
  services.xserver.enable = true;
  services.displayManager.gdm.enable = true;
  programs.hyprland = {
     enable = true;
     xwayland.enable = true;
  };

  

  # Configure keymap in X11
   services.xserver.xkb.layout = "us";
   services.xserver.xkb.options = "caps:escape";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  #services.pulseaudio.enable = true;
  # OR
  # services.pipewire = {
  #   enable = true;
  #   pulse.enable = true;
  # };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
   users.users.jimmy = {
     isNormalUser = true;
     extraGroups = [ "wheel" "vboxusers" "libvirtd" "networkmanager" ]; # Enable ‘sudo’ for the user.
     shell = pkgs.zsh;
     # User packages are in ./home.nix (Home Manager).
   };
# networking.firewall.checkReversePath = false;

   users.users.root = {
	shell = pkgs.zsh;
   };
   programs.zsh = {
       enable = true; # Add this line
     # plugins = [
     #  {name = "zsh-nix-shell";
     #     file = "nix-shell.plugin.zsh";
     #     src = pkgs.fetchFromGitHub {
     #       owner = "chisui";
     #       repo = "zsh-nix-shell";
     #       rev = "v0.8.0";
     #       sha256 = "1lzrn0n4fxfcgg65v0qhnj7wnybybqzs4adz7xsrkgmcsr0ii8b7";
     #     };
     #   }
     # ];
   };
   users.defaultUserShell = pkgs.zsh;

#  programs.firefox.enable = true;
  nixpkgs.config.allowUnfree =true;
  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  virtualisation.virtualbox.host.enable = true; 
  
   #hardware.opengl.enable = true;
   #hardware.opengl.driSupport32bit = true;
   programs.steam.enable = true;
#programs.steam.extraPackages = pkgs: with pkgs; [ libGLU ];
  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
   programs.mtr.enable = true;
   programs.gnupg.agent = {
     enable = true;
     enableSSHSupport = true;
   };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
   services.openssh.enable = true;

  # Graphical password / host-key prompt for ssh and git when no terminal is attached.
   programs.ssh.enableAskPassword = true;
   programs.ssh.askPassword = "${pkgs.kdePackages.ksshaskpass}/bin/ksshaskpass";

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
   system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.05"; # Did you read the comment?
  
}

