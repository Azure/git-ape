# git-ape-runners — Git-Ape deploying Git-Ape

This is a **Git-Ape deployment artifact** for the private GitHub Actions runners
that run Git-Ape's own workflows. Instead of provisioning runners with imperative
`az deployment group create`, this folder is scaffolded into your working copy at
`.azure/deployments/git-ape-runners/` and deployed through the normal Git-Ape
flow — so you get an **architecture diagram, cost estimate, managed deploy, and
single-command destroy** for the runner infrastructure itself.

| File | Purpose |
|------|---------|
| `template.json` | Subscription-scoped Deployment Stack: RG + nested inner deployment (UAMI, ACR, AcrPull, Key Vault, KV Secrets User, ACA managed env, ACA job) |
| `parameters.json` | Non-secret parameters. Set `githubOwnerRepo`. **Never** put the PAT here. |
| `architecture.md` | Mermaid topology + bootstrap sequence |
| `metadata.json` | Git-Ape deployment metadata (`deploymentId: git-ape-runners`) |

## Why this exists

The runner infra is the one part of onboarding that is pure Azure IaC, so it is
the natural thing to hand to Git-Ape. What stays imperative (and why):

- **Entra app + OIDC + subscription RBAC** for the deploy identity — this is the
  identity Git-Ape's own OIDC login uses, so it must exist *before* Git-Ape can
  deploy anything (circular dependency).
- **GitHub environments / secrets / variables** — GitHub API, not ARM.
- **`az acr build`** — a build action, not IaC. Runs *after* the stack creates
  the ACR.
- **AKS runners** — stay Helm / Actions Runner Controller managed.

## Deploy (Git-Ape flow)

> Prereq: onboarding has already created the Entra app, OIDC, RBAC, and GitHub
> environments/secrets. This deployment only provisions the runner compute.

1. **Set `githubOwnerRepo`** in `parameters.json` (e.g. `Azure/git-ape`). Adjust
   `runnerScope`, `location`, `maxRunners`, and `minRunners` as needed.
   `enableRunner` must remain `false` for the first deployment. Defaults for
   `acrName` / `keyVaultName` are deterministic and globally unique.

2. **Deploy the infrastructure without the runner job.** The first deploy runs
   on a public runner or locally, because the private runner doesn't exist yet.
   With `enableRunner: false`, this stage creates the resource group, managed
   identity, ACR, Key Vault, role assignments, and ACA environment, but does not
   create a job that references a missing image or secret.

   Local:
   ```bash
   /azure-stack-deploy git-ape-runners
   ```
   CI: before merging a PR that adds `.azure/deployments/git-ape-runners/`, set
   the repository variable to `ubuntu-latest` so both bootstrap deployments run
   on GitHub-hosted runners, even if an organization variable is set:
   ```bash
   gh variable set GIT_APE_RUNNER_LABEL --repo <owner>/<repo> --body "ubuntu-latest"
   ```
   The `git-ape-deploy.yml` workflow deploys the merged artifact.

3. **Build & push the runner image** into the ACR the stack just created.
   Deployment outputs are persisted at `state.json.outputs` by Git-Ape. The
   stock `actions-runner` image lacks `az`/`gh`/`jq` and a registration
   entrypoint. From the repository root, point `RUNNER_TEMPLATES` at the
   installed onboarding skill's `templates/runners` directory:
   ```bash
   RUNNER_TEMPLATES=".github/skills/git-ape-onboarding/templates/runners"
   # If the skill is installed elsewhere, replace this with its absolute path.
   ACR=$(jq -er '.outputs.acrLoginServer.value' .azure/deployments/git-ape-runners/state.json)
   az acr build --registry "${ACR%%.*}" --image git-ape-runner:latest \
     --file "$RUNNER_TEMPLATES/Dockerfile" "$RUNNER_TEMPLATES" --no-logs
   ```

4. **Seed the GitHub PAT into Key Vault** (never committed or passed as a
   deployment parameter). The signed-in operator needs Key Vault data-plane
   secret-write access, for example **Key Vault Secrets Officer** on this vault;
   `Contributor` alone does not grant it. Ask an authorized administrator for
   access if needed. Use a fine-grained PAT with Actions + Administration (Read & Write),
   or a classic PAT with `repo` scope:
   ```bash
   (
     set -e
     KV=$(jq -er '.outputs.keyVaultName.value' .azure/deployments/git-ape-runners/state.json)
     umask 077
     secret_file=$(mktemp)
     trap 'rm -f "$secret_file"' EXIT
     read -rsp "GitHub PAT: " GITHUB_PAT; echo
     printf '%s' "$GITHUB_PAT" > "$secret_file"
     unset GITHUB_PAT
     az keyvault secret set --vault-name "$KV" --name github-pat --file "$secret_file" --output none
   )
   ```

5. **Enable and deploy the runner job.** Set `enableRunner` to `true` in
   `parameters.json`, then redeploy locally or merge a PR containing the
   parameter-file change. The job is now created only after both the image and
   Key Vault secret exist. Git-Ape's deploy workflow detects changes to
   `parameters.json` as well as `template.json`.

6. **Point Git-Ape workflows at the deployed runner and verify it:**
   ```bash
   gh variable set GIT_APE_RUNNER_LABEL --repo <owner>/<repo> --body "git-ape-runner"
   gh workflow run git-ape-verify.yml --repo <owner>/<repo>
   ```
   With `minRunners: 0`, the runner appears only after a matching job is queued;
   the verification run supplies that job. Confirm it runs successfully on the
   private runner. If it stays queued, cancel that run and restore hosted
   runners for subsequent runs with
   `gh variable set GIT_APE_RUNNER_LABEL --repo <owner>/<repo> --body "ubuntu-latest"`.
   From here, every Git-Ape deploy — including re-deploys of *this* stack — runs
   on the private runner. That is Git-Ape deploying Git-Ape.

## Destroy

Before destroying or disabling the runner, override `GIT_APE_RUNNER_LABEL` at
repository scope so the workflow does not queue on the runner it is removing.
This also overrides an organization-level runner label:

```bash
gh variable set GIT_APE_RUNNER_LABEL --repo <owner>/<repo> --body "ubuntu-latest"
/azure-stack-destroy git-ape-runners
```
Runs `az stack sub delete --action-on-unmanage deleteAll` (removes RG, ACA job,
environment, ACR, identity, role assignments, Key Vault in one call) and purges
the soft-deleted Key Vault.

## Notes

- **Key Vault** uses RBAC authorization, soft-delete on, and purge protection
  **off** so the destroy flow can fully purge it between deploy/destroy cycles.
- **`minRunners: 0`** is the default for scale-to-zero. Set `1` if you prefer a
  warm runner and can accept the additional cost.
- Validate the template with `az deployment sub validate` before deploying it
  with `az stack sub create`, as with other Git-Ape deployments.
- ACI remains available as a raw template under `../../runners/aci/` for users
  who don't want the managed-stack flow.
