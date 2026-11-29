# Justfiles

How the recipes in `files/justfiles/` end up on the system and how to run them.

## What the image ships

The `justfiles` module copies every `.just` file from `files/justfiles/` to
`/usr/share/bluebuild/justfiles/` and writes an `import` line for each one into
`/usr/share/bluebuild/justfiles/60-custom.just`.

BlueBuild's `blujust` reads `/usr/share/bluebuild/justfile`, which imports both
BlueBuild's own recipes (`00-default.just`) and `60-custom.just`.

## Two ways to run them

- `just <recipe>` — only this repo's recipes. It works because `~/justfile`
  imports `60-custom.just`. At each login, `user-tmpfiles.d/justfile.conf`
  links `~/justfile` to `/usr/share/bluewhale/justfile`, for new users and for
  ones who rebased onto the image alike. If `~/justfile` already exists, it is
  left alone.

  `just` looks for a justfile in the current directory and then its parents,
  so this works anywhere under `~`, but not from outside the home folder
  (e.g. `/etc` or `/tmp`). A directory with its own justfile takes precedence.
- `blujust <recipe>` — this repo's recipes plus BlueBuild's defaults. Works
  from any directory.

## Writing recipes

- All files are imported into one namespace, so recipe and variable names must
  be unique across `files/justfiles/`.
- Recipes starting with `_` are private: hidden from `--list`, still runnable.
