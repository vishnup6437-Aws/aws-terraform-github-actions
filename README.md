# Automating AWS infrastructure deployment with Terraform and GitHub Actions

**GUVI Project 03 · Vishnu P · AWS Mumbai (`ap-south-1`)**

This project deploys an Nginx web server on Amazon EC2 and gives it a stable public address through an Elastic IP. A push to `main` starts a Terraform plan. A reviewer approves the saved plan before GitHub Actions applies it and tests the website.

[Deployment history](https://github.com/vishnup6437-Aws/aws-terraform-github-actions/actions/workflows/terraform.yml) · [Workflow source](.github/workflows/terraform.yml) · [Deployment results](#deployment-results)

## Architecture

```mermaid
flowchart TD
    push["Push to main or manual run"] --> plan["Plan job · AWS Plan role"]
    plan --> review{"Production approval"}
    review -->|Approved| apply["Apply job · AWS Apply role"]
    review -->|Rejected| stop["Deployment stops"]
    plan -->|Read and lock| state[("S3 remote state")]
    apply -->|Update and lock| state
    apply -->|Provision| bucket[("Private application bucket")]
    apply -->|Provision| vpc
    browser["Browser"] -->|HTTP port 80| eip["Elastic IP"]
    subgraph vpc["VPC · 10.0.0.0/16"]
        gateway["Internet gateway"] --> routes["Public route table"]
        routes --> a["Public subnet · 10.0.1.0/24"]
        routes --> b["Public subnet · 10.0.2.0/24"]
        a --> web["EC2 · Nginx"]
    end
    eip -->|Associated with| web
    apply -->|Check page content| eip
```

The two public subnets span different Availability Zones. A single EC2 instance serves the site, so this demo has no automatic failover. On first boot, [user data](modules/compute/userdata.sh) installs Nginx and publishes the **Hello from Amazon EC2** page. The application bucket is separate from the Terraform state bucket.

## Deployment results

| Milestone | Observed result |
| --- | --- |
| Initial plan | Terraform proposed 17 additions, 0 changes and 0 deletions. |
| [Run #4](https://github.com/vishnup6437-Aws/aws-terraform-github-actions/actions/runs/53197154978) | After recovery, the approved apply and all infrastructure and website checks passed. |
| [Run #5](https://github.com/vishnup6437-Aws/aws-terraform-github-actions/commit/03c48f6) | After removal of the temporary recovery workflow, both jobs passed in 1 minute 54 seconds. Terraform reported no changes. |

The final plan confirmed that the deployed resources matched the configuration at the time of the run. The workflow checks the page for `GUVI PROJECT 03`, so a default Nginx page would fail the test.

## Repository guide

| Path | Responsibility |
| --- | --- |
| [main.tf](main.tf) | Connects the networking and compute modules with the application bucket configuration. |
| [modules/networking](modules/networking) | Creates the VPC, subnets, internet gateway, routes and route table associations. |
| [modules/compute](modules/compute) | Defines the web server, security group, Elastic IP and startup script. |
| [iam.tf](iam.tf) | Defines the EC2 role and instance profile. |
| [backend.tf](backend.tf) | Configures encrypted S3 remote state and native S3 locking. |
| [provider.tf](provider.tf) and [versions.tf](versions.tf) | Configure AWS, default tags and version constraints. |
| [variables.tf](variables.tf) and [outputs.tf](outputs.tf) | Set deployment inputs and expose resource identifiers and the application URL. |
| [.github/workflows/terraform.yml](.github/workflows/terraform.yml) | Runs the plan, approval, apply and verification stages. |

## How the pipeline works

1. **Plan.** The Ubuntu runner sets up Terraform 1.14.7, checks formatting, assumes the Plan role through GitHub OIDC, initializes the backend and validates the configuration. It writes the proposed actions and commit ID to the run summary.
2. **Save the plan.** The workflow bundles the plan with the provider lock file, encrypts the bundle using GPG with AES-256 and records its SHA-256 digest. The artifact also includes a readable review summary and has a seven-day retention period.
3. **Review.** The `production` environment restricts deployment to `main` and requires reviewer approval. Review any replacement or deletion before approving.
4. **Apply.** The second job verifies the digest, decrypts the bundle, assumes the Apply role and initializes Terraform with the provider lock file in read-only mode. It applies the reviewed plan.
5. **Verify.** AWS CLI checks confirm the EC2 running state, VPC, Elastic IP association, instance profile and inbound HTTP rule. The job also checks S3 versioning, SSE-S3 encryption and all four public access blocks, then requests the website through its Elastic IP.

## Reproduce the deployment

### Prepare a separate AWS environment

- Create a dedicated S3 state bucket and enable versioning. Set your own bucket, key and region in `backend.tf`. The demonstrated deployment used `project03/terraform.tfstate` with `use_lockfile = true`.
- Configure the GitHub OIDC provider in AWS. Create separate Plan and Apply roles and update both role ARNs in the workflow. Scope trust to your repository, the `main` branch for planning and the protected `production` environment for deployment.
- Give the Plan role access to read the infrastructure and state and manage the state lock. Give the Apply role the permissions required to manage the project resources, write state, manage the lock and perform verification checks. Review the resource names in the workflow before changing the EC2 role or instance profile.
- Review `variables.tf`. The demo uses a `t3.micro` instance and a pinned AMI in Mumbai. For another deployment, choose an available, compatible Amazon Linux 2023 image in the target region. Check that the application bucket name is globally unique.

### Configure GitHub

1. Create the `production` environment under **Settings → Environments**. Add a required reviewer and restrict deployment branches to `main`.
2. Under **Settings → Secrets and variables → Actions**, create a repository secret named `TF_PLAN_PASSWORD`. Generate its value privately with `openssl rand -base64 32`. Both jobs need access to it. Keep the value out of commits, screenshots and logs.
3. Protect workflow changes on `main`. The jobs use temporary AWS credentials through OIDC. No long-lived AWS access keys are required.

### Run and verify

Open **Actions → Terraform AWS Project 03 → Run workflow** and select `main`. Review the commit and resource changes in **Summary**. If they match the intended deployment, select **Review deployments → production → Approve and deploy**.

After the apply job succeeds, open the `application_url` shown in **Terraform outputs**. The expected heading is **Hello from Amazon EC2**. Run the workflow again without changing the configuration to check for unexpected differences.

## Recovery notes

The first deployment associated the Elastic IP, then failed while reading its attributes. Terraform marked the address as tainted and proposed replacing it. After correcting read permissions, the recovery job checked that the address belonged to the EC2 instance tracked in state before clearing the flag.

A subsequent plan identified a different AMI as the reason for replacing the instance. Pinning the running instance’s AMI preserved the server. Future image updates should be deliberate, with a review of the replacement plan and expected downtime. The temporary recovery workflow was removed after validation.

## Operating limits and cleanup

The demo exposes HTTP on port 80. It does not provide HTTPS. Avoid sending credentials or private information through the page.

EC2, storage and public IPv4 resources can incur charges while provisioned. After evaluation, use the same backend and an authorized identity to review a destroy plan. Confirm the target account and resources, preserve any required data and handle versioned bucket contents before teardown. Keep the state backend available until cleanup is verified.
