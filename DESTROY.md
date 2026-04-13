# Destroying AWS Resources

This document describes how to delete resources from the AWS account used by
this project. Read the whole file before running anything — these operations
are **irreversible**.

> WARNING: Every command below permanently deletes data. There is no undo.
> Back up anything you need (RDS snapshots, CloudWatch logs, etc.) before
> proceeding.

---

## Option 1 — Destroy only Terraform-managed resources (recommended)

This removes just what this repo created: EC2 instances, ECS cluster/service,
RDS instance, CloudWatch dashboard/alarms/log groups, SNS topic, and IAM roles.

### 1a. Local destroy

```bash
# From the repo root
terraform init
terraform plan -destroy    # review what will be removed
terraform destroy          # confirm with "yes"
```

If you use a `terraform.tfvars` file, pass it explicitly:

```bash
terraform destroy -var-file=terraform.tfvars
```

### 1b. Destroy via the existing GitHub Actions workflow

The `Terraform Apply` workflow already supports `destroy` via
`workflow_dispatch`.

1. Go to the repo on GitHub → **Actions** → **Terraform Apply**.
2. Click **Run workflow**.
3. Set **Terraform action to perform** = `destroy`.
4. Run it against `main`.

The workflow runs `terraform destroy -auto-approve` with the AWS credentials
stored in the `production` environment secrets.

### Known pitfalls for `terraform destroy`

- **RDS deletion protection / final snapshot** — `rds.tf` may require
  `skip_final_snapshot = true` and `deletion_protection = false`. If destroy
  fails on the DB, update the resource, `terraform apply`, then re-run
  destroy.
- **CloudWatch log groups** — if log retention is set, destroy still removes
  them. Export logs first if you need them.
- **SNS email subscriptions** — any confirmed email subscription is deleted
  with the topic.
- **Orphaned ENIs / security groups** — if a dependency is stuck, check for
  network interfaces still attached and delete them manually, then retry.

---

## Option 2 — Wipe the entire AWS account (everything, not just this repo)

If you truly want to delete **every** resource in the AWS account — including
things this repo never created — use a dedicated nuke tool. Do **not** attempt
this by hand; AWS has hundreds of resource types.

> DANGER: This will delete IAM users/roles, S3 buckets (including Terraform
> state if stored there), KMS keys, Route53 zones, EBS snapshots, Lambda
> functions, and anything else in the account. Run it only in a throwaway or
> sandbox account.

### 2a. Using `aws-nuke` (ekristen fork, actively maintained)

Repo: https://github.com/ekristen/aws-nuke

```bash
# 1. Install (macOS example; see repo for other platforms)
brew install ekristen/tap/aws-nuke

# 2. Create a config file (nuke-config.yaml)
cat > nuke-config.yaml <<'YAML'
regions:
  - global
  - us-east-1            # add every region you've ever used
  - us-west-2

account-blocklist:
  - "999999999999"       # REPLACE with any prod account IDs you must protect

accounts:
  "111111111111":        # REPLACE with your target account ID
    filters:
      IAMUser:
        - "my-break-glass-user"   # keep your own login so you aren't locked out
      IAMUserPolicyAttachment:
        - property: RoleName
          value: "my-break-glass-user"
YAML

# 3. Dry run first — lists what WOULD be deleted, deletes nothing
aws-nuke run --config nuke-config.yaml

# 4. Actually delete (requires --no-dry-run and interactive confirmation)
aws-nuke run --config nuke-config.yaml --no-dry-run
```

`aws-nuke` will:
- Refuse to run without an `account-blocklist`.
- Prompt twice for the account alias before deleting.
- Iterate until the account is empty or only filtered resources remain.

### 2b. AWS-native alternative — close the account

If the account exists only for this test, the cleanest "delete everything" is
to close the AWS account itself:

1. Sign in to the AWS root account.
2. **Account** → **Close Account**.
3. AWS retains the account for 90 days, then purges all resources.

This is the only method that guarantees zero residual billing.

---

## Recommended order of operations

1. Run **Option 1** (`terraform destroy`) first to cleanly remove everything
   this repo manages.
2. If anything is left over (manually-created resources, older experiments),
   run **Option 2a** (`aws-nuke`) with a dry run, review the plan, then
   execute.
3. Verify with:
   ```bash
   aws resourcegroupstaggingapi get-resources --region us-east-1 \
     --query 'ResourceTagMappingList[].ResourceARN' --output table
   ```
   Repeat per region. An empty list means the region is clean.
4. Check the **AWS Billing** console the next day to confirm no new charges.

---

## Do NOT do this

- Don't delete the IAM user/role you are currently authenticated as — you
  will lock yourself out mid-run.
- Don't run `aws-nuke` against a shared or production account.
- Don't skip the dry run.
- Don't delete the S3 bucket holding your Terraform state before running
  `terraform destroy` — you'll lose the ability to cleanly tear down managed
  resources.
