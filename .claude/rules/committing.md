# Committing

1. `git pull` before any work.
2. Run all the tests with `tests/all.sh` when the change touches anything
   other than markdown. A push runs them too, and stops if one fails. The tests in a window,
   `tests/starter.sh` and `tests/blend_to_gltf.sh` are apart: see `CLAUDE.md`.
3. Update the version in `project.godot` (`config/version`) and add an entry
   at the top of `changelog.md`, except for changes to `backlog.md` or
   `roadmap.md` alone.
4. Commit to `main` as `<type>: <description>`, with the type one of `feat`,
   `fix`, `refactor`, `docs`, `test` or `chore`. Then push.

Commit the `.uid` and `.import` files that Godot creates. `.godot/` is a
cache and stays out.
