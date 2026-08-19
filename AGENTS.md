# Agent instructions

- Keep the initializer short and dependency-free beyond Nushell and git.
- Discover categories and subcategories from the `repository-template/` folder tree; do not add a manifest for this.
- Use one recursive node walker for every level.
- The selected files and commands always have to apply to the caller's current directory.
- Stage remote sources by cloning the repository in a system temporary directory and clean it up with `finally`.
- Keep command execution explicit, visible in the preview, and failure-aware.
- Validate template paths and never overwrite differing files silently.
