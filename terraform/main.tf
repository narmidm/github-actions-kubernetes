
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
