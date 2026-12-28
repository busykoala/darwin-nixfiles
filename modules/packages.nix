{ pkgs, ... }:

let
  littlesnitchNixRules = pkgs.writeShellApplication {
    name = "littlesnitch-nix-rules";
    text = ''
      exec ${pkgs.python3}/bin/python3 ${../scripts/littlesnitch-nix-rules.py} "$@"
    '';
  };

  coreTools = with pkgs; [
    bat # Cat with syntax highlighting
    curl # HTTP client
    eza # Modern ls
    fd # Fast file finder
    jq # JSON processor
    ripgrep # Fast text search
    rsync # File sync (newer than the rsync macOS ships)
    tree # Directory tree viewer
    unzip # Zip extraction
    wget # HTTP downloader
    whois # Whois lookup
    yq # YAML processor
    zip # Zip archiver
  ];

  androidTools = with pkgs; [
    # NOT pkgs.jdk/openjdk: its meta.platforms lists no darwin. temurin-bin-21
    # is the prebuilt aarch64-darwin JDK and is the version the Android Gradle
    # Plugin 8.13 / Gradle 8.14 pair targets.
    #
    # The Android SDK itself is deliberately NOT here: sdkmanager has to write
    # into the SDK root, and a /nix/store path is read-only. The cmdline-tools
    # cask in modules/homebrew.nix owns that root instead.
    temurin-bin-21 # Eclipse Temurin JDK 21 for Gradle and the Android SDK tools
  ];

  cloudTools = with pkgs; [
    aws-sam-cli # AWS SAM app tooling
    awscli2 # AWS CLI
    azure-cli # Azure CLI
    rclone # Cloud file sync
  ];

  developerTools = with pkgs; [
    ast-grep # Structural code search; useful for agents too
    dive # Container image explorer
    dust # Disk usage viewer
    ffmpeg # Media conversion
    file # File type detection
    gh # Github cli
    git-crypt # Git file encryption
    gnumake # GNU Make
    go # Go toolchain
    htop # Process viewer
    imagemagick # Image processing
    jwt-cli # JWT decoder
    littlesnitchNixRules # Repair Little Snitch rules after Nix store path changes
    nodejs # Node.js runtime
    openssl # TLS and crypto toolkit
    opentofu # Terraform-compatible IaC (tf alias, claude-code rules)
    pnpm # JavaScript package manager
    skim # Fuzzy finder
    statix # Nix linter
    tcpdump # Packet capture
    uv # Python package manager
  ];

  kubernetesTools = with pkgs; [
    k9s # Kubernetes TUI
    kube-score # Kubernetes manifest checks
    kubectl # Kubernetes CLI
    kubernetes-helm # Helm package manager
    stern # Kubernetes log tailer
  ];

  dataTools = with pkgs; [
    kafkactl # Kafka topics, consumer groups and ACLs
    openbao # Secret store CLI (bao)
    postgresql # psql and pg_dump
    valkey # valkey-cli and redis-cli
  ];

  securityTools = with pkgs; [
    dalfox # Cross-site scripting tests
    dnsx # DNS toolkit
    ffuf # Web path and parameter discovery
    gitleaks # Secrets in git history
    httpx # HTTP probing
    katana # Web crawler
    kubescape # Kubernetes manifest and cluster hardening checks
    mtr # Network route diagnostics
    naabu # Port scanner
    nmap # Network scanner
    nuclei # Known-vulnerability checks
    sqlmap # SQL injection testing
    ssh-audit # SSH server algorithm checks
    subfinder # Subdomain discovery
    testssl # TLS configuration checks
    trivy # Vulnerability and misconfig scanner
    websocat # WebSocket client
    wireshark # Packet analyzer
    zizmor # GitHub Actions workflow checks
  ];

  desktopTools = with pkgs; [
    # gimp is deliberately absent: its meta.platforms lists no darwin, so it is
    # the "gimp" cask in modules/homebrew.nix instead.
    drawio # Diagram editor
    nerd-fonts.fira-code # Fira Code Nerd Font
    roomeqwizard # REW Sound
  ];

in
{
  # No platform filtering: a package that does not support this platform should
  # fail evaluation loudly, not vanish from the profile.
  home.packages =
    coreTools
    ++ androidTools
    ++ cloudTools
    ++ developerTools
    ++ kubernetesTools
    ++ dataTools
    ++ securityTools
    ++ desktopTools;
}
