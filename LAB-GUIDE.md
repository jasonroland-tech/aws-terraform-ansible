# Lab guide: web servers with Terraform and Ansible

**Scenario:** Lakeview Health sets up its web servers by hand. It takes too long, and no two servers end up the same. The team wants servers built from code and set up the same way every time.

**Two parts, about 45 and 60 minutes.**
**Cost while running: about 2 cents an hour** for Part 1 and **about 6 cents an hour** for Part 2 (four small servers with public IPs). Finish each part in one sitting and run `terraform destroy` at the end.

📸 = screenshot for the README. Redact account IDs, resource IDs and IPs.

## Before you start

- [ ] Terraform 1.10+ and AWS CLI v2.
- [ ] An AWS sign in that can manage EC2 and S3. If you built [aws-landing-zone](https://github.com/jasonroland-tech/aws-landing-zone), use your dev profile. Check it first:
```bash
aws sts get-caller-identity
```
- [ ] A default VPC in `us-east-1`. This lab uses it.
- [ ] Clone this repo into your labs folder.

## Part 1: A server and a bucket from code (45 min)

**1. Find the current Amazon Linux 2023 AMI.**
```bash
aws ssm get-parameter --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 --region us-east-1 --query Parameter.Value --output text
```
*Why:* AMI IDs change with every update and differ by region. An old ID from a tutorial often fails.

**2. Add your values.**
```bash
cd terraform/server-and-storage
cp terraform.tfvars.example terraform.tfvars
```
Open `terraform.tfvars`. Paste the AMI ID and choose a bucket name nobody else has used.

*Why:* Git ignores `terraform.tfvars`, so your values stay on your computer.

**3. Initialize.**
```bash
terraform init
```
📸 `Terraform has been successfully initialized!`

*Why:* This downloads the AWS provider and connects the module.

**4. Preview, then build.**
```bash
terraform plan
terraform apply
```
Type `yes`. Expect `2 added`: the server and the bucket. 📸 the terminal and the EC2 console.

*Why:* `plan` shows what will happen before anything does.

**5. Resize the server.** In `main.tf`, change `t3.micro` to `t3.small`, then:
```bash
terraform apply
```
Expect `0 added, 1 changed, 0 destroyed`. 📸

*Why:* You change the code, and Terraform works out the difference. The server stops, changes size and starts again.

**6. Clean up.**
```bash
terraform destroy
```
Expect `2 destroyed`. 📸 the terminal and the EC2 console showing **Terminated**.

## Part 2: Three web servers, one playbook (60 min)

**7. Create a key pair.** EC2 console > **Key pairs** > **Create key pair**. Name it `ansible-lab-key` and choose `.pem`. Then lock the file down:
```bash
chmod 400 ~/Downloads/ansible-lab-key.pem
```
*Why:* SSH refuses a private key that other users on your computer can read.

**8. Find your public IP.**
```bash
curl -4 https://checkip.amazonaws.com
```

**9. Add your values.**
```bash
cd ../web-servers
cp terraform.tfvars.example terraform.tfvars
```
Fill in the AMI ID and your IP with `/32` on the end.

*Why:* `/32` means exactly one address. Terraform rejects anything wider.

**10. Build the three web servers.**
```bash
terraform init
terraform apply
```
Expect `4 added`. Terraform prints the three private IPs. Keep them for step 13. 📸 the terminal and the EC2 console.

| Piece | Why |
| --- | --- |
| SSH from your IP | Only you can sign in from outside |
| `self = true` | Servers in the group can reach each other, so Ansible can connect |
| No port 80 rule | The lab checks nginx from inside, so nothing public is needed |

**11. Launch the control server.** EC2 console > **Launch instances**:
- Name: `MainServer`
- AMI: Amazon Linux 2023. Size: `t3.micro`
- Key pair: `ansible-lab-key`
- Security group: the existing `ansible-lab-sg`

*Why:* It has to be in the same security group, or it can't reach the web servers.

**12. Copy the key to it, then sign in.** Run both from your laptop:
```bash
scp -i ~/Downloads/ansible-lab-key.pem ~/Downloads/ansible-lab-key.pem ec2-user@MAIN_SERVER_PUBLIC_IP:/home/ec2-user/
ssh -i ~/Downloads/ansible-lab-key.pem ec2-user@MAIN_SERVER_PUBLIC_IP
```
*Why:* Ansible signs in to the web servers with this key. This is fine for a lab you delete the same day. Don't do it in production.

**13. Write the inventory.** On MainServer:
```bash
vi inventory.ini
```
Paste [`ansible/inventory.ini.example`](ansible/inventory.ini.example) and put in the three private IPs from step 10. 📸

**14. Install Ansible.**
```bash
sudo dnf install -y ansible-core
ansible --version
```
📸

**15. Accept each server's host key.** Do this once for each private IP. Type `yes`, then leave:
```bash
ssh -i ansible-lab-key.pem ec2-user@WEB1_PRIVATE_IP
exit
```
*Why:* If you skip a server, Ansible reports it as `UNREACHABLE` with `Host key verification failed`.

**16. Write and run the playbook.**
```bash
vi playbook.yml
```
Paste [`ansible/playbook.yml`](ansible/playbook.yml), save, then:
```bash
ansible-playbook -i inventory.ini playbook.yml
```
Expect `failed=0` and `unreachable=0` on all three. 📸

**17. Run it again.**
```bash
ansible-playbook -i inventory.ini playbook.yml
```
Expect `changed=0`.

*Why it matters:* A playbook describes how the server should be. If it is already right, nothing happens, so it is safe to run any time.

**18. Prove nginx is running.**
```bash
ssh -i ansible-lab-key.pem ec2-user@WEB1_PRIVATE_IP
systemctl status nginx
```
Look for `active (running)`. 📸

**19. Clean up, in this order.**
1. EC2 console: terminate **MainServer** and wait for **Terminated**.
2. From your laptop, in `terraform/web-servers`:
```bash
terraform destroy
```
Expect `4 destroyed`. 📸
3. Delete the `ansible-lab-key` key pair in the console and the `.pem` file on your laptop.

*Why this order:* Terraform didn't create MainServer, and AWS won't delete a security group while a server is using it.

## If something breaks

| Error | Cause | Fix |
| --- | --- | --- |
| `Invalid value 'yes' for InstanceType` | You ran Terraform inside `modules/ec2` | Go back to `terraform/server-and-storage` |
| `InvalidClientTokenId` | Your access keys were deleted or are wrong | Sign in again, then run `aws sts get-caller-identity` |
| `Host key verification failed` | You haven't accepted that server's host key | Repeat step 15 for that server |
| `scp: No such file or directory` | You ran `scp` on the server, not your laptop | Open a terminal on your laptop |

## Interview talking points

- **"Why use both Terraform and Ansible?"** Terraform builds the servers. Ansible sets up what runs on them.
- **"What does idempotent mean?"** Running it again gives the same result. My second run changed only the server that was missing nginx.
- **"How did you secure SSH?"** One address from outside, and only members of the security group inside.
- **"What would you change for production?"** Session Manager instead of SSH, no keys on servers, `enabled: true` for nginx, remote state with locking, and a load balancer in front.
