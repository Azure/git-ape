# Routes and delivery

## Authoritative sources

Reviewed on 2026-12-01. Recheck current sources and installed help for each build;
do not infer support across products, preview releases or tenant rollouts.

| Source | Decision it supports |
|---|---|
| [CAF AI strategy](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ai/strategy) | Business value, governance, workforce readiness and least operational responsibility |
| [CAF agent adoption strategy](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ai-agents/executive-strategy) | Code vs RAG vs agents; buy vs build; ownership and risk |
| [CAF operational standards](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ai-agents/operational-standards) | Evaluation, runtime safeguards, memory, release, monitoring and retirement |
| [Choose plugin development tools](https://learn.microsoft.com/en-us/plugins/choose-plugin-development-tools) | WIQD default for supported plugins; product-specific alternatives and boundaries |
| [Agent Framework overview](https://learn.microsoft.com/en-us/agent-framework/overview/?pivots=programming-language-csharp) | Code-first reasoning, tools and agent/workflow selection |
| [Agent Framework workflows](https://learn.microsoft.com/en-us/agent-framework/concepts/workflows/) | Typed .NET graph executors, explicit edges, events and checkpoints |
| [Bring agents into Copilot](https://learn.microsoft.com/en-us/microsoft-365/copilot/extensibility/bring-agents-to-copilot) | Custom-engine integration via Agents SDK/Toolkit; WIQD does not target custom engines |
| [WIQD build a plugin](https://microsoft.github.io/wiqd/getting-started/build-a-plugin/) | Plugin composition, scope, lifecycle, returned links and publishing |
| [WIQD CLI reference](https://microsoft.github.io/wiqd/cli/reference/) | Commands and flags; compare against installed help |
| [WIQD installation](https://microsoft.github.io/wiqd/getting-started/installation/) | User-controlled prerequisites and EULA |
| [WIQD authentication](https://microsoft.github.io/wiqd/getting-started/authentication/) | Independent providers and user-owned sign-in |
| [Publish and release an AI app or agent](https://learn.microsoft.com/en-us/partner-center/marketplace-offers/artificial-intelligence-app-agent-publish-release) | Offer selection, programme enrolment, listing, monetisation and submission |

## Choosing tools without forcing WIQD

WIQD is the preferred route for the supported Microsoft 365 plugin format, not a
general host for all agents. Existing projects remain with their source-owning
tool unless migration is explicitly requested and its compatibility is verified.

| Need | Prefer | Boundary |
|---|---|---|
| Microsoft 365 plugin with skills, connectors, optional declarative agent | Required WIQD community skill | CLI-backed community skill is guidance, not the upstream host plugin |
| Existing declarative-agent project | Its documented WIQD agent lifecycle or Agents Toolkit | Do not apply plugin commands to an agent project or recreate it |
| Managed low-code workflow, Power Platform connectors | Copilot Studio | Separate product lifecycle and tenant controls |
| Custom engine/model/orchestration | Agent Framework and a selected hosting platform | SDK does not deploy infrastructure or publish to a store |
| Custom engine surfaced in Microsoft 365 Copilot | Agents SDK/Toolkit with the documented channel integration | Preserve custom backend; no automatic WIQD conversion |
| GitHub Copilot/Claude/Cursor host plugin | The host's documented plugin format and marketplace workflow | Not a Microsoft 365 tenant package or public Microsoft Marketplace offer |
| Azure-hosted commercial agent service | Appropriate Marketplace offer and Partner Center hand-off | WIQD packaging is not SaaS fulfilment or container-offer certification |

## Skill dependencies

The `agent-building` pack contains the builder and its WIQD dependency as two
independent community skills. Their installation never executes their contents,
installs the WIQD CLI or authenticates an account. They remain separately
invocable; verify session discovery after installation/reload.

The Microsoft 365 plugin route requires an available `wiqd` skill and its CLI
prerequisites. Missing either blocks that route; do not bypass the dependency
by reading a sibling SKILL.md or recreating its CLI lifecycle in the builder.
Offer the existing explicit `git-ape-skills` pack/single-skill installation flow,
with scope, full pinned revision, complete file list and destination approval.
Already installed skills must not be overwritten: install only the missing
member through the single-skill flow if pack preview reports a conflict.

Custom-engine and Copilot Studio routes use their current upstream tools and
do not require WIQD. Azure integrations require the available Git-Ape skills
listed in the builder, plus separate operation approval. The community pack
does not contain or replace those core skills. No source-file link may depend
on a sibling skill directory; composition is by available skill invocation.

## WIQD compatibility and execution

Read-only inspection on 2026-12-01 found WIQD `1.1.0-alpha.20261117.1`.
Observed help covered plugin create, validate, package and publish. No project,
tenant mutation, upload or runtime test was performed for this contribution.
The existing community WIQD reference was based on `0.25.0`; therefore do not
copy its flags blindly or rewrite its historical evidence.

Delegate actual commands to the available WIQD skill. Pass only the selected
operation, resolved project, environment, verified tenant/audience where known,
and existing evidence/approval scope. A dependency invocation grants no extra
permissions. Let WIQD resolve missing prerequisites and ask its own required
questions; do not assume the builder's general build request approves uploads
or tenant changes.

Require version/help inspection and compare upstream semantics. Do not downgrade
controls because an installed CLI has newer flags. Missing CLI, EULA acceptance
or sign-in remains a user-owned prerequisite, not something to install or accept
automatically. Never invoke `wiqd auth login` from an agent or CI.
Azure CLI/GitHub OIDC is not Microsoft 365 sign-in.

Inspect help before provision/share/add/evaluation commands: their detailed flags
were not verified in this contribution. Do not invent flags from examples.
Inspect the effective lifecycle even for commands labelled dry-run or package.
`publish --dry-run` can perform network/runtime checks; it is not an offline
source-validation substitute. Do not run marketplace validation with automatic
model/runtime collection or an external AI provider without approving those
specific data flows, target calls, costs and resulting evidence persistence.
Stop dependent steps on non-zero exit, reported payload failure, malformed output
or unmet postconditions. Reconcile uncertain outcomes before retry; preserve
partial evidence and never automatically delete successful resources.

## Delivery branches

### Local source or package only

Stop after the requested source/build/package checks. Standard WIQD packaging
may need an existing `TEAMS_APP_ID`; missing identity is a blocker, not permission
to provision. Do not fabricate an ID or copy one from another environment.

Only for explicit offline-preview intent, and only if installed help supports
the project's components, use WIQD's offline package route. Require preview
agreement and both canonical source manifest fields:

```json
{
  "manifestVersion": "devPreview",
  "$schema": "https://developer.microsoft.com/en-us/json-schemas/teams/vDevPreview/MicrosoftTeams.schema.json"
}
```

These are field requirements, not a complete manifest. Revalidate source after
approved changes. Do not set a deployment ID manually. Offline `--env` labels
output; it does not select a provisioned tenant context. Inspect the returned
ZIP, contents and local ID; do not claim registration or server validation.

### Microsoft 365 Copilot delivery

For a supported WIQD plugin, select the exact authorised next operation:

1. Source checks and behaviour gates.
2. Explicitly approved provisioning, or reuse a verified existing environment.
3. Standard packaging; inspect the exact output path, contents and SHA-256 digest.
4. Separately approved upload of that ZIP to upstream package validation.
5. Separately approved named-user or tenant-wide sharing, or tenant catalogue
   submission. Do not perform both unless requested and approved.

Sharing requires verified effective shared scope, not an environment called
`dev`. Do not relabel personal scope or copy IDs to make sharing work.
Keep the target environment consistent across approved steps.
`wiqd plugin publish` submits to the tenant organisation catalogue for
administrator approval. Sharing is not submission; submission is not approval
or verified end-user availability. Keep provisioning and publication IDs distinct.
Test the actual target experience with authorised users; return only links from
successful tool results or verified upstream state.

For a custom engine, use Agents SDK/Toolkit's documented application/channel and
tenant-delivery procedure instead. Inspect generated lifecycle actions and apply
the same approvals. Provisioning a channel identity or uploading an app package
is a separate side effect, not implied by building application code.

### Public Microsoft Marketplace preparation

Confirm that "marketplace" means public Microsoft Marketplace, not Git-Ape's
community registry, a coding-assistant plugin marketplace or the tenant catalogue.
Identify the actual agent/offer type and programme before producing a hand-off.
Public and tenant destinations can both be selected, but have separate evidence
and approvals. Tenant delivery does not establish public readiness.

Prepare, without submitting:

- Exact package/release path and digest, source revision and compatible host.
- Publisher ownership and required Partner Center programme/enrolment status;
  mark unknown prerequisites rather than assuming eligibility.
- Listing copy, icons/screenshots, publisher/support/privacy/terms URLs,
  permissions rationale and authorised reviewer/testing instructions.
- Relevant source/package/runtime evidence, known limitations, data handling,
  operating/support model and all required policy checks for the selected offer.
- For a paid SaaS route, confirmed entitlement/fulfilment and lifecycle design;
  do not generate billing or claim transactable readiness by default.
- A named publisher/admin hand-off with unresolved requirements, exact artefact
  and the current Partner Center submission/certification instructions.

WIQD `validate --mode marketplace`, if supported, performs package/readiness
checks and uploads the ZIP. Inspect help and obtain exact upload approval plus
approval for any additional network/AI/functional collection first. Its pass is
not public-store submission, certification or approval. Do not run
`wiqd plugin publish` as a substitute.

This skill stops at the public submission hand-off. Report `succeeded` only for
completed preparation, not publication; missing required readiness evidence is
`partial` or `blocked`. Public submission requires a separate explicit request
and a suitable verified publishing workflow; do not silently select a connector,
Partner Center account, offer or submission API.
