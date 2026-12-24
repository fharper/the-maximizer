# repository-template

The starting point for my new repositories: community files, issue templates, Dependabot, and GitHub Actions that check the code, docs and configuration using the shared configurations in [fharper/gh-configs](https://github.com/fharper/gh-configs).

## After creating a repository from it

1. Delete the workflows the project doesn't need (see below).
2. Replace the [license](LICENSE) if the project needs a different one.
3. If you keep `update-license.yml`, turn on **Settings → Actions → General → Allow GitHub Actions to create and approve pull requests**. It's off by default and settings aren't copied from a template.
4. Upload a social preview in **Settings → General → Social preview → Edit**: a PNG, JPG or GIF under 1 MB, ideally 1280×640. It's a setting, so it isn't copied from a template.
5. Protect `main` in **Settings → Branches → Add classic branch protection rule** once the workflows you kept have run on `main`. Settings aren't copied from a template, so each repository needs its own rule:
   - **Require a pull request before merging**, with **Require approvals** at 1 and **Dismiss stale pull request approvals when new commits are pushed**.
   - **Require status checks to pass before merging**, with **Require branches to be up to date before merging** and every job of the `check-*.yml` workflows you kept, except `check-labels.yml` and `check-tags.yml`, which don't run on pull requests.
   - **Require conversation resolution before merging**, **Require signed commits** and **Require linear history**.
   - **Allow force pushes**, with **Specify who can force push** set to you alone.
   - Leave **Allow deletions** off, and **Do not allow bypassing the above settings** off so your own pushes to `main` still go through.
6. Turn on the security features in **Settings → Advanced Security**. They're settings too, so they aren't copied from a template:
   - **Private vulnerability reporting**.
   - **Dependabot alerts** and **Dependabot security updates**.
   - **Secret Protection**, then **Push protection** in its section.
   - **CodeQL analysis** under **Code Security**: **Set up → Default**, then **Enable CodeQL**. For Swift without an Xcode project or a Swift package, click **Edit** and leave Swift out, since its automatic build fails.
7. Replace this README.

## Workflows

These fail with a message naming the file to delete when the project has none of what they check:

| Workflow | Checks | Delete when the project has no… |
| --- | --- | --- |
| `check-cpp.yml` | C++ with cppcheck, and clang-format when there's a `.clang-format` | C++ (also delete `.tools/cppcheck/` and `.tools/clang-format/`, and their lines in the `pip` entry of `.github/dependabot.yml`) |
| `check-css.yml` | CSS with stylelint | CSS (also delete `.tools/stylelint/`) |
| `check-docker.yml` | Dockerfile with hadolint | Dockerfile (also delete `.tools/hadolint/` and its line in the `docker` entry of `.github/dependabot.yml`) |
| `check-homebrew.yml` | Homebrew casks and formulae with `brew test-bot`, which also installs and uninstalls every cask | Homebrew casks or formulae |
| `check-json.yml` | JSON syntax | JSON |
| `check-nodejs.yml` | JavaScript with ESLint and neostandard | `package.json` (also delete `.tools/eslint/`) |
| `check-plist.yml` | Property list syntax | `.plist` files |
| `check-shell.yml` | `sh`, `bash`, `dash` and `ksh` scripts with ShellCheck | shell scripts other than zsh (also delete `.tools/shellcheck/` and its line in the `pip` entry of `.github/dependabot.yml`) |
| `check-svg.yml` | SVG files against SVG 1.1, which needs the XML declaration and SVG 1.1 DOCTYPE | SVG |
| `check-swift.yml` | Swift with swift-format | Swift (also delete `.tools/swift-format/` and its line in the `docker` entry of `.github/dependabot.yml`) |
| `check-terraform.yml` | Terraform with TFLint | Terraform |
| `check-zsh.yml` | zsh scripts with `zsh -n` and ZShellCheck | zsh scripts (also delete `.tools/zshellcheck/` and its line in the `gomod` entry of `.github/dependabot.yml`) |
| `update-license.yml` | Copyright year in the license | Year in its license |

The other workflows apply to every repository: commit messages, signed commits, tag names (semantic versioning, like `1.2.0`), issue labels and assignment, Markdown, links, spelling and style, YAML, GitHub Actions and GitHub configuration.
