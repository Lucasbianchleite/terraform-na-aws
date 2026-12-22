
# ================================================================
# 🌍 BLOCO PRINCIPAL DO TERRAFORM
# ================================================================
# Sempre que trabalharmos com Terraform, começamos com o bloco
# 'terraform { }', que define as configurações globais do projeto.
# Aqui informamos a versão requerida, os provedores utilizados e,
# futuramente, a configuração do backend (onde o estado será salvo).
# ================================================================

terraform {
  
  # ------------------------------------------------------------
  # 🔹 Versão requerida do Terraform
  # ------------------------------------------------------------
  # Define qual versão mínima do Terraform é necessária para
  # interpretar e aplicar este código. Isso evita incompatibilidades.
  required_version = "1.3.0"
   


 # ------------------------------------------------------------
 # 🔹 Operadores suportados:
 # ------------------------------------------------------------
  #    =   → igual a
  #    !=  → diferente de
  #    >   → maior que
  #    >=  → maior ou igual
  #    <   → menor que
  #    <=  → menor ou igual
  #    ~>  → "compatível com" (pessimistic constraint)
  #
  # 🔹 Exemplos práticos:
  #    ">= 1.5.0"      → permite 1.5.0 ou superior
  #    "< 1.7.0"       → permite até 1.6.x
  #    "~> 1.6.0"      → permite >=1.6.0 e <1.7.0
  #    ">= 1.5.0, < 2.0.0" → faixa específica
  #
  # Pode ser usado em todo o codigo

  # ------------------------------------------------------------
  # 🔹 Provedores necessários (Required Providers)
  # ------------------------------------------------------------
  # Aqui informamos quais provedores o Terraform precisa baixar.
  # É possível usar vários provedores (multicloud).
  # Exemplo: AWS, Azure, GCP, etc.
  required_providers {

    # ----- Provedor AWS -----
    aws = {
      version = "1.0"          # Versão mínima do provedor AWS
      source  = "hashicorp/aws" # Fonte oficial da HashiCorp
    }

    # ----- Provedor Azure (azurerm) -----
    azurerm = {
      version = "2.0"             # Versão mínima do provedor Azure
      source  = "hashicorp/azurerm" # Fonte oficial da HashiCorp
    }
  }

  # ------------------------------------------------------------
  # 🔹 Backend (armazenamento do estado)
  # ------------------------------------------------------------
 # proximas aulas
}
