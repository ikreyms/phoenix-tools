# phoenix-tools

One command, `phoenix`, to set up and run the Phoenix development environment.

```bash
phoenix setup [-t parent_dir] [-d name]   # clone all repos into a new project (default /var/www/phoenix)
phoenix up    [-t project_dir] [-b] [-r]  # start containers and install dependencies (-r: skip installs)
phoenix down  [-t project_dir]            # stop and remove the containers
phoenix branch [-t project_dir]           # show the current branch of api, gate, vue, angular
phoenix api   <artisan command> [args]    # run php artisan in the API container
phoenix api   bash                        # open a shell in the API container
phoenix api   logs                        # follow the API laravel.log live
phoenix gate  <artisan command> [args]    # run php artisan in the Gate container
phoenix gate  bash                        # open a shell in the Gate container
phoenix gate  logs                        # follow the Gate laravel.log live
phoenix vue     logs                      # follow the Vue watcher log live
phoenix angular logs                      # follow the Angular gulp log live
phoenix update                            # update these tools
```

With no flags, `up`, `down` and `branch` work on the current folder when it is a Phoenix project, otherwise on `/var/www/phoenix`. See [Which project folder is used](#which-project-folder-is-used).

## Requirements

- Linux, macOS, or Windows through WSL2 (run everything inside the WSL2 shell)
- `git` and `docker` with Compose v2 (`docker compose version`)
- A GitHub SSH key with access to `ikreyms/phoenix-tools` and the `aasandhadev` organisation. Test with `ssh -T git@github.com`.

## Install

Run these as your normal user. Do not start with `sudo` (see [Using sudo](#using-sudo)).

### Standard install

```bash
git clone git@github.com:ikreyms/phoenix-tools.git ~/.phoenix-tools
bash ~/.phoenix-tools/install
```

This puts the tools in `~/.phoenix-tools` and links `phoenix` into `~/.local/bin`.

### With the GitHub CLI

Needs [`gh`](https://cli.github.com/) installed and logged in:

```bash
gh api repos/ikreyms/phoenix-tools/contents/install \
  -H "Accept: application/vnd.github.raw" | bash
```

### Custom locations

Two environment variables change where things go:

| Variable | Default | Meaning |
|---|---|---|
| `PHOENIX_HOME` | `~/.phoenix-tools` | where the repo is cloned |
| `PHOENIX_BIN_DIR` | `~/.local/bin` | where the `phoenix` link is created |

Locations you own, no sudo needed. Always run the `install` file by its full path:

```bash
# Different link folder (after the standard clone)
PHOENIX_BIN_DIR=~/bin bash ~/.phoenix-tools/install

# Different tools folder: clone there yourself, then point PHOENIX_HOME at it
git clone git@github.com:ikreyms/phoenix-tools.git ~/tools/phoenix
PHOENIX_HOME=~/tools/phoenix bash ~/tools/phoenix/install

# Both
PHOENIX_HOME=~/tools/phoenix PHOENIX_BIN_DIR=~/bin bash ~/tools/phoenix/install
```

With the CLI install, put the variables before `bash`:

```bash
gh api repos/ikreyms/phoenix-tools/contents/install \
  -H "Accept: application/vnd.github.raw" | PHOENIX_BIN_DIR=~/bin bash
```

### Using sudo

Install as yourself and use `sudo` only for the step that needs root. Running the whole installer as root makes git use root's SSH keys (the clone fails) and leaves root-owned files that `phoenix update` can't change.

**Link `phoenix` into `/usr/local/bin`** (a PATH folder that needs root):

```bash
bash ~/.phoenix-tools/install
sudo ln -sf ~/.phoenix-tools/phoenix /usr/local/bin/phoenix
```

Other users on the machine can only run this if they can read your home folder, so for a shared machine use the `/opt` layout below.

**Install the tools under `/opt`** (create the folder, give it to yourself, then clone into it):

```bash
sudo mkdir -p /opt/phoenix-tools
sudo chown "$USER" /opt/phoenix-tools
git clone git@github.com:ikreyms/phoenix-tools.git /opt/phoenix-tools
PHOENIX_HOME=/opt/phoenix-tools bash /opt/phoenix-tools/install
```

**Both, system-wide** (shared machine):

```bash
sudo mkdir -p /opt/phoenix-tools && sudo chown "$USER" /opt/phoenix-tools
git clone git@github.com:ikreyms/phoenix-tools.git /opt/phoenix-tools
PHOENIX_HOME=/opt/phoenix-tools bash /opt/phoenix-tools/install
sudo ln -sf /opt/phoenix-tools/phoenix /usr/local/bin/phoenix
```

**Already ran the installer with sudo?** Take ownership back:

```bash
sudo chown -R "$USER" ~/.phoenix-tools
```

### Add to PATH (if `phoenix` is not found)

If the link folder isn't on your PATH, the installer adds it for you: to `~/.zshrc` for zsh, `~/.bashrc` for bash, or `~/.profile` for any other shell. Reruns don't add it twice. Open a new terminal (or `source` that file) to pick it up.

To add it yourself:

```bash
# bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc && source ~/.bashrc

# zsh (macOS default)
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

Using a custom `PHOENIX_BIN_DIR`? Add that folder instead. Or skip PATH and call it by full path: `~/.phoenix-tools/phoenix up`.

### Check it works

```bash
phoenix help
```

### Uninstall

```bash
rm -f ~/.local/bin/phoenix
rm -rf ~/.phoenix-tools
sudo rm -f /usr/local/bin/phoenix    # only if you linked it there
```

Projects created with `phoenix setup` are not touched.

## Commands

### Which project folder is used

`phoenix up`, `phoenix down` and `phoenix branch` pick the project folder in this order:

1. The folder given with `-t`, if any.
2. The current folder, if it contains `docker-compose.phoenix.yml` (the file `phoenix setup` puts in every project root).
3. `/var/www/phoenix`.

So inside a project root, plain `phoenix up` / `phoenix down` / `phoenix branch` is enough. If the chosen folder does not exist, the command stops with an error.

Note: for `setup`, `-t` is the **parent** folder the project is created in. For `up`, `down` and `branch`, `-t` is the **project folder itself**.

### `phoenix setup`: create a project

Clones the project and all its repos, then asks which branch to use for each app.

```bash
phoenix setup [-t parent_dir] [-d name]
```

| Flag | Default | Meaning |
|---|---|---|
| `-t parent_dir` | `/var/www` | folder to create the project in (created if missing) |
| `-d name` | `phoenix` | name of the project folder (a name only, no `/`) |

With no flags, the project is created at `/var/www/phoenix`.

```bash
phoenix setup                      # /var/www/phoenix
phoenix setup -t ~/projects        # ~/projects/phoenix
phoenix setup -t . -d feenix       # ./feenix
```

- The project folder must not already exist. Nothing is overwritten.
- Ctrl+C or a failed clone removes the half-made project, so you can just re-run.
- At the branch prompts, press Enter to accept the default in brackets.
- If a checkout fails, setup finishes with a warning. Switch that repo's branch by hand.
- `/var/www` not writable? Use `-t ~/projects`, or run `sudo chown "$USER" /var/www` once.

### `phoenix up`: start everything

Starts the containers and installs dependencies in each app.

```bash
phoenix up [-t project_dir] [-b] [-r]
```

| Flag | Default | Meaning |
|---|---|---|
| `-t project_dir` | current folder if it has `docker-compose.phoenix.yml`, else `/var/www/phoenix` | the project folder to start ([details](#which-project-folder-is-used)) |
| `-b` | off: existing images are reused | rebuild all images with `--no-cache` before starting |
| `-r` | off: all install steps run | quick restart: skip the dependency installs, only start the containers and watchers |

```bash
cd /var/www/phoenix && phoenix up    # current project
phoenix up -t ~/projects/phoenix     # a specific project
phoenix up -b                        # rebuild first
phoenix up -r                        # quick restart after phoenix down or a reboot
```

- The gulp and Vue watchers run in the background. Re-running does not start duplicates.
- Gate's Passport keys are generated only if `storage/oauth-private.key` is missing, so re-running does not log everyone out.
- When it finishes it prints a reminder of the manual steps: import the gate and phoenix databases, and set the `.env` files (not with `-r`).
- Watch their logs with `phoenix angular logs` and `phoenix vue logs` (see below).

- Run it again any time. After a reboot or `phoenix down`, `phoenix up -r` is enough: dependencies live in the project folders, so they survive. After pulling changes or switching branches, run plain `phoenix up` so new dependencies get installed.
- `-r` stops with an error if a dependency folder (`vendor/`, `node_modules/`) is missing. Run plain `phoenix up` once first.

### `phoenix down`: stop everything

Stops and removes the containers. Volumes are kept, so imported databases are still there on the next `phoenix up`. To start again quickly, use `phoenix up -r`.

```bash
phoenix down [-t project_dir]
```

| Flag | Default | Meaning |
|---|---|---|
| `-t project_dir` | current folder if it has `docker-compose.phoenix.yml`, else `/var/www/phoenix` | the project folder to stop ([details](#which-project-folder-is-used)) |

```bash
cd /var/www/phoenix && phoenix down    # current project
phoenix down -t ~/projects/phoenix     # a specific project
```

### `phoenix branch`: show the current branches

Shows which branch each app repo (`api`, `gate`, `vue`, `angular`) has checked out. It only reads; nothing is changed.

```bash
phoenix branch [-t project_dir]
```

| Flag | Default | Meaning |
|---|---|---|
| `-t project_dir` | current folder if it has `docker-compose.phoenix.yml`, else `/var/www/phoenix` | the project folder to check ([details](#which-project-folder-is-used)) |

```bash
cd /var/www/phoenix && phoenix branch    # current project
phoenix branch -t ~/projects/phoenix     # a specific project
```

- A repo on a detached commit shows `detached at <commit>`.
- A missing repo folder is reported and the others are still shown.
- Containers don't need to be running.

### `phoenix api` / `phoenix gate`: artisan, shell and logs

Runs `php artisan` in the API container (`api_phoenix`) or the Gate container (`app_gate`), as the container's `user`. They take no flags: everything after `api` or `gate` is passed to artisan. They work from any folder, but the containers must be running (`phoenix up`).

```bash
phoenix api migrate                 # php artisan migrate in the API container
phoenix gate route:list --path=api  # arguments are passed through as-is
phoenix api bash                    # a shell instead of artisan
phoenix gate logs                   # follow gate's laravel.log live
```

- `bash` as the first argument opens a shell instead of running artisan.
- `logs` on its own follows `storage/logs/laravel.log` live, starting with the last 50 lines. Ctrl+C to stop. If the file doesn't exist yet (nothing logged so far), it waits for it.
- With no arguments, they stop with an error and an example.

### `phoenix vue logs` / `phoenix angular logs`: watch the build logs

Follows the background watcher logs live, starting with the last 50 lines. Press Ctrl+C to stop; the watcher keeps running.

```bash
phoenix vue logs        # Vue watcher: /tmp/vue-watch.log in vue_phoenix
phoenix angular logs    # Angular gulp: /tmp/gulp.log in app_phoenix
```

- No flags. `logs` is the only subcommand.
- They work from any folder, but the containers must be running and the watcher started by `phoenix up`.

### `phoenix update`: update the tools

```bash
phoenix update
```

Pulls the latest version. You can also re-run `bash ~/.phoenix-tools/install`, which additionally repairs the link and file permissions.

## Troubleshooting

| Problem | Fix |
|---|---|
| `phoenix: command not found` | Add the install folder to PATH (see above), then open a new terminal. |
| `Permission denied` running a script | `bash ~/.phoenix-tools/install` (repairs permissions). |
| `Permission denied (publickey)` | SSH key missing or no repo access. Check `ssh -T git@github.com`. |
| `already exists` during setup | Choose another `-d` or `-t`, or delete the old folder if it is disposable. |
| `Invalid directory name` | `-d` takes a name only. Use `-t . -d feenix`, not `-d ./feenix`. |
| `docker: 'compose' is not a docker command` | Install Docker Compose v2 or update Docker Desktop. |
| `No such container` | Containers are not running. Run `phoenix up` (or `phoenix up -r`) from inside the project. |
| `not a TTY` | Run `phoenix up` from a normal terminal, not cron or CI. |
