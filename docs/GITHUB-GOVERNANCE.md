# GitHub domain governance setup

The repository contains a CI workflow and should use CODEOWNERS. Repository owners must enable the following in GitHub Settings → Rules → Rulesets (or Branch protection):

1. Protect `main`; require pull requests and at least one approval.
2. Require the `api-check`, `web-build`, and `planning-tests` status checks.
3. Require conversation resolution and block force pushes/deletions.
4. Require CODEOWNERS review for `apps/api/database/**`, `apps/api/src/**`, and `services/planning/**`.
5. Use reviewed, ordered SQL migrations and create a release tag only after CI passes.

These settings cannot be applied from a source ZIP; the repository owner must configure them on the destination GitHub repository.
