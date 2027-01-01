# Committing

1. `git pull` before any work.
2. Run the tests (command in `CLAUDE.md`) when the change touches anything
   other than markdown.
3. Update the version in `project.godot` (`config/version`) and add an entry
   at the top of `changelog.md` with `scripts/changelog-add.sh`, except for
   changes to `backlog.md` or `roadmap.md` alone.
4. Commit to `main` as `<type>: <description>`, with the type one of `feat`,
   `fix`, `refactor`, `docs`, `test` or `chore`. Then push.

Commit the `.uid` and `.import` files that Godot creates. `.godot/` is a
cache and stays out.
