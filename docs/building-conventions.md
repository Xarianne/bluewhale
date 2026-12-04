# Building conventions

How to edit and curate this repo.

## Building

- Each image has a master recipe in `recipes/`; CI builds the recipes listed in
  [`.github/workflows/build.yml`](../.github/workflows/build.yml), on the
  triggers set there. `Containerfile` is generated during the build (gitignored)
  — don't hand-edit it.
- Validate locally with `scripts/check-structure` (runs `bluebuild validate` plus
  the repo structure and doc checks; pass `--staged` to check staged changes).

## Recipe conventions

- Prefer BlueBuild built-in modules over custom scripts (e.g. adding a COPR +
  packages belongs in the `dnf` module).
- Custom scripts must be explicitly referenced from the recipe to run.
- Keep the master recipe modular: package lists go in `recipes/packages/`, other
  module files in `recipes/modules/`, each pulled in with `from-file`.

## Comments and docs

Write comments and docs that stay true as long as the code next to them doesn't change.

- **One place per fact.** Each piece of information lives in exactly one place:
  a comment next to the code it explains, or a doc. Everywhere else points to it.
- **A comment by default; a doc only when needed.** If a module or feature works
  in a way the code doesn't make apparent and a comment can't cover it, give it
  its own doc in `docs/` and point to it from the code (`# Notes: docs/<name>.md`).
  This file is not an index of those docs.
- Prefer **why** over **what**. If the code already shows what it does
  (e.g. `base-image: quay.io/fedora-ostree-desktops/base-atomic`), don't comment it.
  Only explain *what* when the code can't make it obvious.
- Don't restate what the recipes and files already say (the base image, which
  images are built or paused, package lists). Read them instead.
- Don't describe things outside the file: where it's backed up or published,
  which other images use it, what the server does, or what's in your home folder.
  These change without anyone touching the file.
- Don't copy information that lives somewhere else (port numbers of a firewalld
  service, a list of upstream recipes, a timer's interval). Point to where it
  lives instead. If a copy is unavoidable, say it's a copy and what to update it from.
- Don't mention versions or dates ("as of bootc 1.16", "since last week") unless
  the code depends on them.
- Docs aren't a history log. When something is removed, delete what described
  it; git history keeps it.

If you are an AI Agent: don't commit, push, or open PRs without explicit review and approval.
