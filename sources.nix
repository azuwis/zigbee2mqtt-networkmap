# Update sources:
# nix-instantiate --option tarball-ttl 1 --strict --eval --arg update true sources.nix > sources.tmp && mv sources.tmp sources.lock

{
  update ? false,
}:

builtins.mapAttrs
  (
    name: input:
    let
      lock = (import ./sources.lock).${name} or { };
      isLocked = update == false && lock != { };
      fetchGitArgs = {
        exportIgnore = false;
        shallow = true;
      }
      // input
      // (
        if isLocked then
          removeAttrs lock [
            "lastModifiedDate"
            "outPath"
            "shortRev"
          ]
        else
          { }
      );
    in
    builtins.fetchGit fetchGitArgs
  )
  {
    nixpkgs = {
      url = "https://github.com/NixOS/nixpkgs";
      ref = "nixpkgs-26.11";
    };
  }
