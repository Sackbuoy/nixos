# Nix Profiles

A collection of development environment tools managed with Nix flakes.

## Prerequisites

- [Nix](https://nixos.org/download.html) with flakes enabled

To enable flakes, add the following to your Nix configuration (`~/.config/nix/nix.conf` or `/etc/nix/nix.conf`):

```
experimental-features = nix-command flakes
```

## Available Profiles

| Profile    | Contents                    | Install on        |
|------------|-----------------------------|-------------------|
| `shared`   | Tools used on every machine | (base / testing)  |
| `work`     | `shared` + work-only tools  | Work Mac          |
| `personal` | `shared` + personal-only tools (Linux) | fw-laptop |

`work` and `personal` already include `shared`, so each machine installs
**exactly one** profile. `default` is `shared`.

## Usage

### Installing a Profile

```bash
nix profile install .#work       # work machine
nix profile install .#personal   # personal machine
```

### Updating a Profile

To update packages to their latest versions:

```bash
# Update the flake inputs
nix flake update

# Upgrade the installed profile
nix profile upgrade work      # or: personal
```

### Removing a Profile

```bash
# List installed profiles to find the index
nix profile list

# Remove by index (e.g., index 0)
nix profile remove 0
```

### Testing Before Installing

You can try out packages without installing them:

```bash
# Enter a shell with the work profile
nix develop .#work

# Or run a one-off command
nix shell .#work -c <command>
```

## Project Structure

```
.
├── flake.nix              # Outputs: shared, work, personal (default = shared)
├── packages/
│   ├── default.nix        # Aggregator: packages.{shared,work,personal}.<set>
│   ├── shared/            # cli, go, python, rust, web, nix, workflow, kubernetes, dev-misc
│   ├── work/              # terraform, work-misc
│   └── personal/          # zig, haskell, ansible, desktop, misc-linux, personal-misc
│                          #   (meshtastic.nix is defined but not included)
└── profiles/
    ├── default.nix        # work = shared ++ work.nix; personal = shared ++ personal.nix
    ├── shared.nix
    ├── work.nix           # work-only sets
    └── personal.nix       # personal-only sets
```

## Customization

### Adding New Packages

Pick the folder by **where** you need it, then the file by topic:

- Needed on both machines → `packages/shared/`
- Work only → `packages/work/`
- Personal only → `packages/personal/`

Don't put a package in more than one folder.

### Adding a New Package Set

1. Create the file in the right folder (e.g. `packages/personal/games.nix`)
2. Register it in `packages/default.nix` under that folder's attribute set
3. Add it to the matching `profiles/<name>.nix`

## Supported Systems

- `aarch64-darwin` (Apple Silicon macOS)
- `x86_64-linux` (Linux x86_64)
