# sxmshell-git (AUR)

The PKGBUILD for an AUR package built from the git main branch. It is not
published yet; to try it locally:

```sh
cd packaging/aur/sxmshell-git
makepkg -si
sxmshell-setup        # Hyprland lines for your user (no packages)
```

Publishing to the AUR needs an AUR account and a `.SRCINFO`
(`makepkg --printsrcinfo > .SRCINFO`); that is the maintainer's step.
