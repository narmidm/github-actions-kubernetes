# ================================================
# 🎯 GitHub Actions CI/CD Pipeline - Part I
# ================================================
# Save as: .github/workflows/ci-cd.yml
name: CI-CD-Pipeline

on:
  push:
    branches:
      - main
  pull_request:

env:
  IMAGE_NAME: ${{ secrets.DOCKER_USERNAME }}/sample-app:latest

jobs:
  build-deploy:
    runs-on: ubuntu-latest

    steps:
      # Step 1: Checkout the code
      - name: Checkout code
        uses: actions/checkout@v3

      # Step 2: SonarQube Code Review
      - name: SonarQube Scan
        uses: sonarsource/sonarqube-scan-action@v1.0.0
        env:
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
          SONAR_HOST_URL: ${{ secrets.SONAR_HOST_URL }}

      # Step 3: Docker Login
      - name: Docker Login
        uses: docker/login-action@v2
        with:
          username: ${{ secrets.DOCKER_USERNAME }}
          password: ${{ secrets.DOCKER_PASSWORD }}

      # Step 4: Docker Build and Push
      - name: Build and Push Docker Image
        uses: docker/build-push-action@v5
        with:
          context: .
          push: true
          tags: ${{ env.IMAGE_NAME }}

      # Step 5: Set up Terraform and deploy EC2
      - name: Set up Terraform
        uses: hashicorp/setup-terraform@v2

      - name: Terraform Init
        run: terraform init
        working-directory: ./terraform

      - name: Terraform Apply
        run: terraform apply -auto-approve
        working-directory: ./terraform

# ================================================
# ⚙️ Terraform Configuration - Part II
# ================================================
# Save as: terraform/main.tf
# This creates an EC2 instance and installs Minikube + kubectl

# --- terraform/main.tf ---
# provider block
provider "aws" {
  region     = "us-east-1"
  access_key = var.aws_access_key
  secret_key = var.aws_secret_key
}

# resource block
resource "aws_instance" "minikube_ec2" {
  ami           = "ami-0c02fb55956c7d316"  # Ubuntu 22.04 AMI (Update as needed)
  instance_type = "t2.medium"
  key_name      = var.key_name

  provisioner "remote-exec" {
    inline = [
      # Install Docker
      "sudo apt-get update -y",
      "sudo apt-get install -y docker.io",

      # Install Minikube
      "curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64",
      "sudo install minikube-linux-amd64 /usr/local/bin/minikube",
      "minikube start --driver=none",

      # Install kubectl
      "curl -LO https://dl.k8s.io/release/$(curl -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl",
      "chmod +x kubectl",
      "sudo mv kubectl /usr/local/bin/"
    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file(var.private_key_path)
      host        = self.public_ip
    }
  }

  tags = {
    Name = "minikube-ec2"
  }
}

# --- terraform/variables.tf ---
variable "aws_access_key" {}
variable "aws_secret_key" {}
variable "key_name" {}
variable "private_key_path" {}

# ================================================
# ☸️ Kubernetes Deployment - Part II
# ================================================
# Save as: k8s/deployment.yaml

# --- k8s/deployment.yaml ---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: sample-app-deployment
spec:
  replicas: 3  # As requested
  selector:
    matchLabels:
      app: sample-app
  template:
    metadata:
      labels:
        app: sample-app
    spec:
      containers:
        - name: sample-app
          image: your-dockerhub-username/sample-app:latest
          ports:
            - containerPort: 3000

---
apiVersion: v1
kind: Service
metadata:
  name: sample-app-service
spec:
  selector:
    app: sample-app
  type: LoadBalancer  # Or NodePort for Minikube
  ports:
    - protocol: TCP
      port: 80
      targetPort: 3000

# ================================================
# ✅ End of Unified Configuration
# ================================================

