# Lakeview Web Servers: Built with Terraform, Set Up with Ansible

> **Loom walkthrough:** _link coming soon_ · **Status:** built and tested

**AWS Lab 3 of the Lakeview Health cloud engineering series.**

Lakeview Health sets up its web servers by hand. It takes too long, and no two servers end up the same. This repo builds the servers from code with Terraform, then installs and starts nginx on all three with one Ansible command.

## What this proves

| Skill | Evidence |
| --- | --- |
| Infrastructure as code | A server and an S3 bucket built, changed and removed from code ([`main.tf`](terraform/server-and-storage/main.tf)) |
| Reusable modules | One [`ec2` module](terraform/server-and-storage/modules/ec2) that takes an AMI, a size and a name |
| Network security | SSH from one address only, plus between servers in the group ([`web-servers/main.tf`](terraform/web-servers/main.tf)) |
| Input checks | Terraform rejects any SSH range wider than one address ([`variables.tf`](terraform/web-servers/variables.tf)) |
| Configuration management | One [playbook](ansible/playbook.yml) that sets up every server in the inventory |
| Safe to run twice | The second run changed only the server that still needed work ([screenshot 14](screenshots/14-playbook-run.png)) |
| Troubleshooting | Real errors found and fixed, listed under What I learned |
| No secrets in code | IPs, AMI and bucket name come from `terraform.tfvars`, which Git ignores ([`.gitignore`](.gitignore)) |

## Design

```
Laptop (Terraform) ──▶ AWS API ──▶ security group + WebServer1, 2, 3
   │
   │  SSH :22, from one address only
   ▼
MainServer (Ansible, launched in the console)
   │  inventory.ini lists the private IPs
   │  SSH :22, allowed only inside the same security group
   ├──▶ WebServer1  nginx
   ├──▶ WebServer2  nginx
   └──▶ WebServer3  nginx

Security group: port 22 in, everything out. Port 80 stays closed.
```

Terraform decides **what exists**. Ansible decides **what is installed on it**.

## Decisions and trade-offs

| Chose | Instead of | Why | Production would |
| --- | --- | --- | --- |
| Terraform to build, Ansible to configure | One tool for both | Each tool does the job it is best at | Do the same, or bake nginx into a machine image |
| A control server inside AWS | Running Ansible from a laptop | It reaches the web servers on private IPs | Use Systems Manager, so no SSH port is open at all |
| SSH from one address | SSH open to the internet | Port 22 open to everyone gets attacked constantly | Remove SSH and use Session Manager |
| Copying the lab key to the control server | SSH agent forwarding | Simple, and the key was only for this lab | Never store a private key on a server |
| Keeping the code as it ran in the lab | Adding security settings I haven't tested | Every result here matches this code. The Trivy scan lists the gaps | Require IMDSv2, encrypt disks and set the S3 public access block in code |
| `state: started` for nginx | Also setting `enabled: true` | It matched the lab goal | Add `enabled: true`, so nginx comes back after a reboot |

## Results

| Test | Expected | Result |
| --- | --- | --- |
| Build a server from code | 1 resource added | ✅ 1 added, in 13 seconds (02) |
| Resize it from `t3.micro` to `t3.small` | Changed in place, not rebuilt | ✅ 0 added, 1 changed, 0 destroyed (03, 03a) |
| Destroy it | Server gone | ✅ 1 destroyed (04) |
| Create an S3 bucket | 1 resource added | ✅ 1 added (05) |
| Build a server from the module | Server running | ✅ 1 added, running in the console (07, 07a) |
| Clean up the server and bucket | Nothing left running | ✅ 2 destroyed, both servers terminated (08, 08a) |
| Build three web servers | 4 resources: 3 servers, 1 security group | ✅ 4 added, all three running (10, 10a) |
| Run the playbook on every server | No failures | ✅ `failed=0` and `unreachable=0` on all three (14) |
| Run the playbook again | Finished servers stay the same | ✅ `changed=0` on the two that were already done (14) |
| nginx is running | `active (running)` | ✅ Confirmed on WebServer1 (15) |

**Not captured:** nginx in a browser, because port 80 stayed closed, and the teardown of the three web servers.

The code here is what ran in the lab. The one change since then is that the IP, AMI, key name and bucket name moved into variables, and outputs now print the private IPs.

## Screenshots

Redacted: resource IDs, IPs and request IDs.

| # | Shows |
| --- | --- |
| 01 | Terraform initialized with the AWS provider |
| 02 | First server created |
| 03, 03a | Server resized to `t3.small`, in the terminal and the console |
| 04 | Server destroyed |
| 05 | S3 bucket created |
| 06 | Error from running Terraform in the wrong folder |
| 07, 07a | Server built from the module, then running |
| 08, 08a | Everything from the first part destroyed |
| 09 | Error from access keys that were already deleted |
| 10, 10a | Three web servers and the security group created, then running |
| 11 | Ansible inventory |
| 12 | Ansible installed on the control server |
| 13 | First playbook run: one server unreachable |
| 14 | Second run: all three servers done |
| 15 | nginx active on WebServer1 |

## What I learned

- **Run Terraform from the root folder, not the module folder.** I ran `terraform apply` inside `modules/ec2`. Terraform asked for the empty variables, my `yes` went into the server size, and AWS answered `Invalid value 'yes' for InstanceType`. From the root folder, the module gets its values and the apply works.
- **Ansible needs to trust each server first.** The first run failed on one server with `Host key verification failed`, because I had never accepted its SSH host key. I connected to it once, accepted the key and ran the playbook again.
- **A second run is safe.** Ansible checked all three servers and changed only the one that was missing nginx.
- **Old access keys fail with a clear error.** `InvalidClientTokenId` meant my laptop was still using keys I had deleted. New keys fixed it. `aws sts get-caller-identity` is now my first check.
- **Know which computer you are on.** I tried to copy the SSH key from the control server, but the key was on my laptop. The prompt tells you where you are.

## Explain it three ways

- **To engineers:** Terraform builds three EC2 instances and a security group that allows SSH from one address and from members of the group. An Ansible control node installs and starts nginx over private IPs, and repeat runs change only what is missing.
- **To managers:** Server setup is now a written, reviewed process instead of one person's memory. Adding or rebuilding a server follows the same steps each time.
- **To executives:** New servers come out the same every time, which lowers the risk of outages caused by setup mistakes. Staff spend less time on repeat work.

## Engineering standards

- **Every push:** format and validate checks, and a Trivy scan for misconfigurations and committed secrets, published to the repo's Security tab.
- **Changes go through pull requests** with a template (what and why, testing, risk and rollback, security impact) and a CODEOWNERS review.

## Run it

See [LAB-GUIDE.md](LAB-GUIDE.md). Built on [aws-landing-zone](https://github.com/jasonroland-tech/aws-landing-zone).

---

## Lakeview Health cloud engineering series

| # | Project | Focus |
| --- | --- | --- |
| 1 | [aws-landing-zone](https://github.com/jasonroland-tech/aws-landing-zone) | Organizations, SCPs, org CloudTrail, Okta sign in |
| 2 | [aws-app-platform](https://github.com/jasonroland-tech/aws-app-platform) | VPC, ECS Fargate, ALB with WAF, Multi AZ RDS |
| 3 | **aws-terraform-ansible** (this repo) | Terraform modules, EC2, S3, Ansible, nginx |
| 4 | [aws-container-cicd](https://github.com/jasonroland-tech/aws-container-cicd) | Docker, Jenkins pipeline, Kubernetes manifests |
| 5 | [aws-vpc-mysql](https://github.com/jasonroland-tech/aws-vpc-mysql) | VPC, public and private subnets, Linux, MySQL |
| 6 | [aws-iam-access](https://github.com/jasonroland-tech/aws-iam-access) | IAM users, groups, roles, custom policy, MFA |

Identity and access management labs: see the [identity lab series](https://github.com/jasonroland-tech/active-directory-lab#lakeview-health-identity-lab-series).
