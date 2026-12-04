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

    # Distinct names only: shadowing ls/diff/du with replacements kept breaking
    # scripts and agents that expect the real tools (commit 19b5dce).
    la = "eza -hal --icons";
    fuzzy = "sk -i -c 'rg {} --color=always' --ansi";

    ".." = "cd ..";
    "..." = "cd ../..";
  };
}
