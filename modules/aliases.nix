{
  home.shellAliases = {
    gd = "git diff --color";
    gdf = "git diff --color --cached";
    gp = "git pull";
    gco = "git checkout";
    gs = "git status";
    gcm = "git commit -m";

    tf = "tofu";
    k = "kubectl";
    la = "eza -hal --icons";
    fuzzy = "sk -i -c 'rg {} --color=always' --ansi";
    y = "yazi";

    ".." = "cd ..";
    "..." = "cd ../..";

    # Binary replacements
    # cat = "bat";
    ls = "eza";
    diff = "delta";
    # find = "fd";
    du = "dust";
    df = "dua";
    # grep = "rg";
    fzf = "sk --preview 'bat --color=always {}'";
    # curl = "xh";
  };
}
