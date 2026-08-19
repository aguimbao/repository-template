def script-source [] {
  let current = ($env.CURRENT_FILE? | default "")
  if ($current | is-empty) { null } else { $current | path dirname }
}

def safe-relative [path: string] {
  let parts = ($path | path split)
  if ($path | is-empty) or ($parts | any {|part| $part == ".." or $part == "/" or $part == "~"}) {
    error make $"Unsafe template path: ($path)"
  }
  $path
}

def node-label [node: string] {
  let name = ($node | path basename)
  if $name == "repository-template" { "Templates" } else { $name }
}

def node-items [node: string] {
  mut items = []

  for child in (ls -a $node | where type == dir | where name != "commands" and name != "templates" | sort-by name) {
    let name = ($child.name | path basename)
    $items = ($items | append {
      kind: node
      path: $child.name
      display: $"Enter ($name)/ — browse this node"
    })
  }

  let commands = ($node | path join "commands")
  if ($commands | path type) == "dir" {
    for file in (ls -a $commands | where type == file | sort-by name) {
      let command = (open --raw $file.name | decode utf-8 | str trim)
      let name = ($file.name | path basename)
      let display = ($command | str replace --all (char nl) " ")
      $items = ($items | append {
        kind: command
        path: $file.name
        command: $command
        display: $"Run ($name) — ($display)"
      })
    }
  }

  let templates = ($node | path join "templates")
  if ($templates | path type) == "dir" {
    for file in (glob ($templates | path join "**/*") --no-dir | sort) {
      let relative = ($file | path relative-to $templates)
      let relative = (safe-relative $relative)
      $items = ($items | append {
        kind: template
        path: $file
        relative: $relative
        display: $"Copy ($relative) — to ($relative)"
      })
    }
  }

  $items
}

def walk-node [node: string] {
  let items = (node-items $node)
  if ($items | is-empty) { return [] }

  let selected = ($items | input list --multi --fuzzy --display {|item| $item.display } $"(node-label $node): select actions")
  mut plan = []
  for item in $selected {
    if $item.kind == "node" {
      $plan = ($plan ++ (walk-node $item.path))
    } else {
      $plan = ($plan | append $item)
    }
  }
  $plan
}

def stage-local [source: string, staging: string] {
  let template = ($source | path join "repository-template")
  if ($template | path type) != "dir" {
    error make "No repository-template/ directory was found."
  }
  cp -r $template $staging
  $staging | path join "repository-template"
}

def stage-remote [staging: string] {
  if (which git | is-empty) {
    error make "Remote execution requires git."
  }

  let repository = ($staging | path join "repository")
  let result = (do { ^git clone --depth 1 https://github.com/aguimbao/repository-template.git $repository } | complete)
  if $result.exit_code != 0 {
    if not ($result.stderr | is-empty) { print -e ($result.stderr | str trim) }
    error make "Could not clone the repository."
  }

  let template = ($repository | path join "repository-template")
  if ($template | path type) != "dir" {
    error make "The cloned repository does not contain repository-template/."
  }
  $template
}

def copy-template [item: record, destination: string] {
  let relative = (safe-relative $item.relative)
  let target = ($destination | path join $relative)

  if ($target | path exists) {
    if ($target | path type) != "file" {
      error make $"Refusing to replace non-file path: ($target)"
    }
    if (open --raw $target) == (open --raw $item.path) {
      print $"skip ($relative) (unchanged)"
      return
    }
    error make $"Refusing to overwrite existing file: ($target)"
  }

  mkdir ($target | path dirname)
  cp $item.path $target
  print $"created ($relative)"
}

def run-command [item: record, destination: string] {
  print $"running: ($item.command)"
  let result = (do { cd $destination; nu -c $item.command } | complete)
  if $result.exit_code != 0 {
    if not ($result.stderr | is-empty) { print -e ($result.stderr | str trim) }
    error make $"Command failed: ($item.command)"
  }
}

def apply-plan [plan: list, destination: string] {
  for item in $plan {
    if $item.kind == "template" {
      copy-template $item $destination
    } else {
      run-command $item $destination
    }
  }
}

def main [] {
  if not (is-terminal --stdin) {
    error make "An interactive terminal is required."
  }

  let destination = (pwd)
  let staging = (mktemp -d)
  try {
    let source = (script-source)
    let template_root = if ($source | is-empty) {
      stage-remote $staging
    } else {
      stage-local $source $staging
    }

    print $"Initializing ($destination)"
    let plan = (walk-node $template_root)
    if ($plan | is-empty) {
      print "Nothing selected."
      return
    }

    print ""
    print "Selected actions:"
    for item in $plan {
      if $item.kind == "template" {
        print $"  copy ($item.relative)"
      } else {
        print $"  run ($item.command)"
      }
    }

    let answer = (input "Apply these actions? [y/N] ")
    if ($answer | str lowercase) != "y" {
      print "Cancelled."
      return
    }
    apply-plan $plan $destination
  } finally {
    rm -rf $staging
  }
}

main
