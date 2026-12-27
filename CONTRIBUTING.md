# Contributing

Before you start, discuss the change with the maintainer in a GitHub issue or by email.
If you've already agreed on a change, see [Pull Request Process](#pull-request-process).

Please follow our [code of conduct](CODE_OF_CONDUCT.md).

## Contributing Factors

### 🐞 Did you find a bug?

- Ensure the bug was not already reported by searching on GitHub under **Issues**.
- If you're unable to find an open issue addressing the problem, open a **new one**.  Be sure to include a title and clear description, as much relevant information as possible, and a code sample or an executable test case demonstrating the expected behavior that is not occurring.
- Provide test images, which can be used for reproducing.

#### Bug Report Template

For the creating **Issues**, please see this template.

----

|    name    |               about                | title | labels | assignees |
| :--------: | :--------------------------------: | :---: | :----: | --------: |
| Bug report | Create a report to help us improve |       |        |           |

**Describe the bug** A clear and concise description of what the bug is.

**To Reproduce** Steps to reproduce the behavior:

1. Go to '...'
2. Click on '....'
3. Scroll down to '....'
4. See error

**Expected behavior** A clear and concise description of what you expected to happen.

**Screenshots** If applicable, add screenshots to help explain your problem.

**Desktop (please complete the following information):**

- OS: [e.g. iOS]
- Browser [e.g. chrome, safari]
- Version [e.g. 22]

**Smartphone (please complete the following information):**

- Device: [e.g. iPhone6]
- OS: [e.g. iOS8.1]
- Browser [e.g. stock browser, safari]
- Version [e.g. 22]

**Additional context** Add any other context about the problem here.

----

### 🩹 Did you write a patch that fixes a bug?

- Open a new GitHub **pull request** with the patch.

- Ensure the **pull request** description clearly describes the problem and solution. Include the relevant issue number if applicable.

### 🎈 Did you fix whitespace, format code, or make a purely cosmetic patch?

- Changes that are cosmetic in nature and do not add anything substantial to the stability, 
functionality, or testability of this project - you are welcome.

### ⚙️ Do you intend to add a new feature or change an existing one?

- Suggest your change in the **feature request** and wait for approval to avoid writing code, which won't be added.
- Do not open a **pull request** on GitHub until you have collected positive feedback about the change.

#### Feature Request Template

For the creating **feature request**, please see this template.

----

|      name       |              about               | title | labels | assignees |
| :-------------: | :------------------------------: | :---: | :----: | --------: |
| Feature request | Suggest an idea for this project |       |        |           |

**Is your feature request related to a problem? Please describe.**
A clear and concise description of what the problem is. Ex. I'm always frustrated when [...]

**Describe the solution you'd like**
A clear and concise description of what you want to happen.

**Describe alternatives you've considered**
A clear and concise description of any alternative solutions or features you've considered.

**Additional context**
Add any other context or screenshots about the feature request here.

----

## Pull Request Process

Create a short-lived branch from `main` for each change. Open your pull request against `main`.

### Branch names

Use `<type>/<short-description>` with lowercase words separated by hyphens.

| Change | Example |
| --- | --- |
| Feature | `feat/relative-links` |
| Bug fix | `fix/paths-with-spaces` |
| Documentation | `docs/contribution-workflow` |
| Refactoring | `refactor/link-creation` |
| Tests | `test/move-rollback` |
| Maintenance | `chore/update-dependencies` |
| Release preparation | `release/0.11.0` |

### Review and merge

Write the PR title as a commit message, e.g. `fix(finder): handle paths with spaces`.
In the [PR description](.github/pull_request_template.md), explain what changed, why and how you tested it.

If the change affects users, add a short note under the current `-SNAPSHOT` heading in the [changelog](CHANGELOG.md).
Update the [README](README.md) if the instructions or requirements change. Keep the current version number.
Please add your name and contribution to [Author and Contributors](README.md#authors).

Once another developer approves the PR, the maintainer uses **Squash and merge**.
You can keep separate commits during review. The PR lands on `main` as one commit.

## Releases

Only the README and changelog use `-SNAPSHOT`. Xcode always uses a numeric version.

### Example release of 0.11.0

1. Branch off `main` as `release/0.11.0`.
2. Remove `-SNAPSHOT` from the README and changelog. Add the release date to the changelog heading (`## [0.11.0] - YYYY-MM-DD`).
3. Check that `MARKETING_VERSION` is `0.11.0` for both Debug and Release. Build the app and run the tests.
4. Use **Squash and merge** on the release PR. Tag the resulting commit on `main` as `v0.11.0`.
5. Build from `v0.11.0` and attach the ZIP to the GitHub release. Delete the release branch.

### Next version

Open a separate PR from `chore/next-version`. For example, if the next version is `0.12.0`,
set `MARKETING_VERSION` to `0.12.0`, update the README to `0.12.0-SNAPSHOT` and add
`## [0.12.0-SNAPSHOT]` at the top of the changelog.
