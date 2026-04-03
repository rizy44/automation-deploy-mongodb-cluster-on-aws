# AWS Infrastructure Setup Guide - Terraform + Ansible

## Prerequisites

- Terraform installed
- AWS CLI configured (`aws configure`)
- Ansible available on Linux/WSL

---

## Step 1: Provision AWS with Terraform

From repo root, run in PowerShell:

```powershell
cd .\infrastructure
terraform init
terraform plan
terraform apply -auto-approve
```

Terraform will create:
- VPC, subnet, route table, internet gateway
- Security group
- 5 EC2 instances (`mongo1..mongo5`)
- SSH key file: `./infrastructure/mongodb-key.pem`
- Ansible inventory: `./ansible/inventory.ini`

Check outputs:

```powershell
terraform output
```

---

## Step 2: Test SSH

```powershell
cd .\infrastructure
terraform output ssh_command_example
# or manual:
ssh -i .\mongodb-key.pem -o StrictHostKeyChecking=no ubuntu@<PUBLIC_IP>
```

---

## Step 3: Run Ansible (from WSL/Linux)

```bash
cd ./ansible
ansible-playbook -i inventory.ini playbooks/deploy-mongodb.yml
ansible-playbook -i inventory.ini playbooks/verify-cluster.yml
ansible-playbook -i inventory.ini playbooks/upgrade-mongodb.yml
ansible-playbook -i inventory.ini playbooks/verify-cluster.yml
```

---

## Step 4: Cleanup

From repo root in PowerShell:

```powershell
cd .\infrastructure
terraform destroy -auto-approve
```

---

## Customization

Edit `infrastructure/terraform.tfvars`:

```hcl
aws_region    = "ap-southeast-1"
instance_type = "t3.medium"
node_count    = 5
key_name      = "mongodb-key"
project_tag   = "mongodb-rs0"
```

---

## Important

- Keep all commands using relative paths so project is portable between machines.
- Do not commit generated private key, terraform state, or generated inventory.
