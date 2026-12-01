# My Dotfiles

Configuration for my Arch Linux ([Omarchy](https://omarchy.org/) / Hyprland)
setup, managed with [GNU Stow](https://www.gnu.org/software/stow/).

The repo mirrors `$HOME`: every file here is symlinked to the same path in the
home folder. Most configs are linked as whole directories
(`~/.config/nvim -> ../dotfiles/.config/nvim`), so editing a config edits the
repo directly.

## Restoring on a new installation

### 1. Install the requirements

```sh
sudo pacman -S --needed git stow zsh fzf zoxide tmux neovim
```

### 2. Clone into the home folder

Stow links into the parent of the repo, so it must live at `~/dotfiles`.

```sh
git clone https://github.com/anakinsonone/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

(Use `git@github.com:anakinsonone/dotfiles.git` once an SSH key is set up.)

### 3. Move existing configs out of the way

A fresh install already has some of these files (`~/.zshrc`, `~/.config/hypr`,
`~/.config/omarchy`, ...). Stow refuses to overwrite them, and a directory that
already exists would be linked file by file instead of as a whole. Move them
into a backup folder first:

```sh
cd ~/dotfiles
backup=~/dotfiles-conflicts-$(date +%Y%m%d-%H%M%S)
for path in .zshrc .zsh_aliases .p10k.zsh .config/* .local/share/icons/*; do
  if [ -e "$HOME/$path" ] && [ ! -L "$HOME/$path" ]; then
    mkdir -p "$backup/$(dirname "$path")"
    mv "$HOME/$path" "$backup/$path"
  fi
done
```

### 4. Create the symlinks

Preview first (`-n` changes nothing), then link for real:

```sh
cd ~/dotfiles
stow -n -v --ignore='^\.zprofile$' --ignore='^\.xinitrc$' --ignore='^\.Xresources$' .
stow -v --ignore='^\.zprofile$' --ignore='^\.xinitrc$' --ignore='^\.Xresources$' .
```

The three ignored files belong to the old X11/i3 setup. **Do not link
`.zprofile` on a Hyprland system**: it runs `startx` on login. On an X11/i3
machine, link everything with a plain `stow .` instead.

### 5. Finish up

```sh
# zsh as the login shell (plugins install themselves on first start)
chsh -s /usr/bin/zsh

# tmux plugin manager, then press prefix + I inside tmux to install plugins
git clone https://github.com/tmux-plugins/tpm ~/.config/tmux/plugins/tpm

# pick up the Hyprland and Omarchy configs
hyprctl reload
omarchy restart shell
omarchy theme set "Tokyo Night"   # regenerates the themed files
```

Neovim installs its plugins the first time it starts; run `:MasonInstallAll`
afterwards for the language servers.

### Not in this repo

These are ignored by `.gitignore` and have to be restored separately:

| What | Where it goes | How to get it back |
|------|---------------|--------------------|
| Wallpapers | `~/.config/omarchy/backgrounds/` | copy from a backup |
| Dynamic Island plugin | `~/.config/omarchy/plugins/io.github.ofa14-prog.dynamic-island/` | `git clone https://github.com/ofa14-prog/omarchy-dynamic-island` into that path |
| Voxtype settings plugin | `~/.config/omarchy/plugins/io.voxtype.settings` | symlink to `/usr/share/voxtype/omarchy-plugin/io.voxtype.settings` (from the `voxtype-bin` package) |
| Hyprland shaders | `~/.config/hypr/shaders/` | links into `/usr/share/aether/shaders/` |
| SSH host config | `~/.config/hypr/.ssh/` | private, recreate by hand |

`~/.config/hypr/monitors.lua` describes this laptop's displays and may need
editing on other hardware.

## Day-to-day use

Linked configs are already in the repo, so changes only need committing:

```sh
cd ~/dotfiles
git status
git add -A && git commit -m "..." && git push
```

To start tracking a new config directory, move it into the repo and link it
back:

```sh
mv ~/.config/foo ~/dotfiles/.config/foo
cd ~/dotfiles && stow -v --ignore='^\.zprofile$' --ignore='^\.xinitrc$' --ignore='^\.Xresources$' .
```

To remove all the symlinks again (the files stay in the repo):

```sh
cd ~/dotfiles && stow -D .
```

(In case you forget something, refer to [this video](https://youtu.be/y6XCebnB9gs?si=dqDu_gkoBmzraEi9).)
