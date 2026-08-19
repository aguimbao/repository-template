# Repository initializer

A small Nushell initializer for bootstrapping a repository from the folder tree in `repository-template/`.

The script stages the source tree in a temporary directory, then walks `repository-template/` with an interactive TUI.

## Requirements

- `mise`
- `git`

## Usage

```bash
mise install
mise up
```

```bash
nu -c (http get "https://raw.githubusercontent.com/aguimbao/repository-template/main/init.nu")
```

Review remote scripts before running them. The fetched script clones this repository into a temporary directory, walks its `repository-template/` tree, and removes the temporary directory when the script exits.

## Template tree

Every directory is a node. `commands` and `templates` are reserved directories:

```text
repository-template/
└── vcs/
    ├── commands/
    ├── templates/
    ├── git/
    │   ├── commands/
    │   └── templates/
    └── jj/
        ├── commands/
        └── templates/
```

The TUI walks this tree recursively. Files under `templates/` are copied to the destination, preserving their path relative to that directory. Files under `commands/` are Nushell command files; their contents are shown before they are run in the destination directory.

A node may contain direct actions, child nodes, or both. The same traversal is used at every level.
