# README
This is a repo template 👨🏼‍🔬

## Description 🤝

Short.
What was your motivation?  
What problem does it solve?  
What application does?
Why you used the technologies you used?

* ⚠️ Do not change repo settings manually in UI. It is managged by Terraform, including variables, secrets, environmetns, protected branches etc.  
## Getting started 🚀

##  Development 🐙

### Configuring

- There are TODO comments in the code.
- Install git hooks. Run this command `git config core.hooksPath .githooks`.
- [Configure GPG keys if required](doc/GPG-KEYS.md)

Setup GitHub authentication

```bash
brew install gh
gh auth login
gh auth setup-git
git clone <this repo>
```

### Building 🧱

### Deploying 🏋🏼

### Branching strategy 🚨

- Branches are named after environments.
- Number of environments `==` number of branches. E.g. for `prod`, `stg`, `dev` environments, you should have `prod`, `stg`, `dev` branches respectively.
- The default branch should be `prod`, not `master`/`main`.
- Do development on `dev` branch. Propagate changes from `dev` -> `stg` -> `prod` branches. CI/CD will deploy to respective environments upon merging. Merging is a deployment trigger.
  Also recommended:
- Do not protect `dev` branch. Do [Trunk Based Development](https://www.youtube.com/watch?v=v4Ijkq6Myfc) on a `dev` branch e.g. everyone can push there. Developers collaborate by doing pull-rebase/push often. Automated tests is a must.
- Configure on-demand mini-dev per-developer so developers can experiment there, but dev should be accessible to push to integrate changes frequently.
- If a startup with no users, do everything in `prod` and `prod` branch.

With this branching strategy you are always certain which version of code is deployed to your envs.
Merging is deploying.

#### Semantic Versioning

Code is versioned according to this convention [conventional commits](https://www.conventionalcommits.org/en/v1.0.0/#summary).  
When a commit is pushed to the default branch (`prod`) and its tests pass, the job `git-tag-release` calls
`.github/workflows/semver-tag.yaml`, which runs `scripts/semver-tag` on exactly that commit: `feat` = minor, `fix`,
`perf`, `revert` = patch, `type!:` or `BREAKING CHANGE:` = major, other types no tag. Every repository of codelawcorp
and magzim21 calls the same workflow (`uses: codelawcorp/template/.github/workflows/semver-tag.yaml@prod`), so a fix
here reaches all of them. It replaced `npx semantic-release` on 2026-12-13, which skipped the tag, green, whenever
another push landed during the tests (why: the header of `scripts/semver-tag`; tests: `scripts/semver-tag.test.sh`).

- To force-trigger a new version without actually making any changes, run `git commit --allow-empty -m "fix: trigger release with empty commit" && git push`

## Useful links

- [Choose License](https://choosealicense.com/)
- Use [this tool](https://githubnext.com/projects/repo-visualization/) to explore the project if it is large
- Use autoclosing issues if you work with Github issues/projects [doc](https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/linking-a-pull-request-to-an-issue#linking-a-pull-request-to-an-issue-using-a-keyword). In 2023 there is no out-of-the-box solution for automatically opening issues with a commit message.
- [.gitignore file generator](https://www.toptal.com/developers/gitignore/)
- [Useful git aliases](https://medium.com/@lordmoma/so-you-think-you-know-git-673f9c4b0792)
- [Markdown table generator](https://www.tablesgenerator.com/markdown_tables)
- [Kubernetes Manifests Generator](https://k8syaml.com/)
- [Generate banner online](https://manytools.org/hacker-tools/ascii-banner/)
- [Jam - UI bug reports](https://jam.dev/)
- [CLI tools catalog Terminal Trove](https://terminaltrove.com/)
  Enjoy Coding ❤
