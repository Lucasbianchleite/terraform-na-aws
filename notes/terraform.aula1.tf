# Exemplo inicial de configuração do Terraform.
# Nenhum recurso é criado por este arquivo.
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      version = ">= 5.0, < 7.0"
    }
  }
}

variable "aws_region" {
  description = "Região AWS usada no laboratório."
  type        = string
  default     = "us-east-1"
}

provider "aws" {
  region = var.aws_region
}
