dotfiles
========

My configuration files

The basic layout is
|            | Target Directory   | Description                                    |
| --------:  | :----------------: | :----------                                    |
| `config/`  | `$XDG_CONFIG_HOME` | Configuration dotfiles                         |
| `home/`    | `$HOME`            | Non-XDG supported configuration dotfiles       |
| `local/`   | `$HOME/.local`     | Files for `bin/`, `lib/`, and `share/`         |
| `windows/` |                    | Microsoft windows specific configuration files |
| `machine/` |                    | Machine specific configuration files           |
| `scripts/` |                    | Miscalleneous scripts                          |


# Setup

Clone the repo and then from inside it run

Bash on Linux/MacOS:
```sh 
source install.sh
```
Powershell on Windows:
```ps1
install.ps1 -Machine ...
```

## Local configuration
* symlink machine specific configs from `machine/`:
    * bashrc -> ~/.bashrc-machine
* On Windows, pass a machine setup script in `machine/` (without `.ps1`) to
  `install.ps1`, which runs it at the end.
* edit `config/git/config-local-template` and then copy it to `config/git/config-local`
