# i3

i3 window manager config, run inside a MATE session (Ubuntu MATE).

Salvaged from the retired `emanspeaks/dotfiles` and `emanspeaks/ansible` repos; the notes below are what the Ansible playbook used to do.

## Packages

Ubuntu packages the config expects: `i3`, `i3lock`, `i3status`, `dmenu`, `compton`, `pavucontrol`, `xbacklight`, `ubuntu-mate-desktop`.

## MATE settings

Make i3 the MATE window manager and hide the desktop icons:

```bash
dconf write /org/mate/desktop/session/required-components/windowmanager "'i3'"
dconf write /org/mate/desktop/background/show-desktop-icons "false"
```
