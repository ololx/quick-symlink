# Contributing

🎉 Thanks for contributing to Quick Symlink! See the [pull request process](#pull-request-process) for branch names and merge instructions.
Please add a short entry about your contribution to [Author and Contributors](README.md#authors).

When contributing to this repository, please first discuss the change you wish to make via issue,
email, or any other method with the owners of this repository before making a change. 

Please note this repository have a [code of conduct](CODE_OF_CONDUCT.md), please follow it in all your interactions with the project. 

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

Start a short-lived branch from the latest `main` for each change. Open a PR back to `main`.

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

1. Give the PR a title that can serve as the final commit message, such as `fix(finder): handle paths with spaces`. Use the [PR template](.github/pull_request_template.md) to explain the change and how you verified it.
2. For user-visible changes, add a short entry under the current `-SNAPSHOT` heading in the [changelog](CHANGELOG.md). Update the [README](README.md) if usage or requirements change. Leave version numbers to the maintainer.
3. After at least one other developer approves, the maintainer selects **Squash and merge** and checks the final commit message. Each PR becomes one commit on `main`. Contributors can keep their individual commits during review.

## Releases

The maintainer chooses versions using [Semantic Versioning](https://semver.org/). This example publishes `0.11.0` and starts work on `0.12.0`.

1. Create `release/0.11.0` from `main`. Set the README version to `0.11.0` and change the changelog heading to `## [0.11.0] - YYYY-MM-DD` using the release date. Verify that Xcode's `MARKETING_VERSION` is `0.11.0` in both Debug and Release.
2. Build and test the release, then **Squash and merge** the release PR into `main`.
3. Tag the resulting squash commit on `main` as `v0.11.0`. Build the distribution from that tag and publish it as a GitHub Release. The release branch can now be deleted.
4. Open a separate PR from `chore/next-version`. Set the README version to `0.12.0-SNAPSHOT`, add a new `## [0.12.0-SNAPSHOT]` heading above the released entries, and set Xcode's `MARKETING_VERSION` to `0.12.0`.
