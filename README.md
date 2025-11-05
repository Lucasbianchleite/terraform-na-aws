# 🌍 terraform-na-aws

Repositório para o projeto de **provisionamento de infraestrutura na AWS com Terraform**, com foco na criação de um **servidor Minecraft** automatizado.  
O ambiente será configurado utilizando **WSL (Windows Subsystem for Linux)** no Windows.

---

## 🚀 Tecnologias Utilizadas

| Tecnologia | Descrição |
|-------------|------------|
| 🐧 **Ubuntu 24.04.3 LTS** | Sistema operacional para configuração dos demais equipamentos |
| ☕ **Java (OpenJDK 17+)** | Linguagem e runtime necessários para o servidor Minecraft |
| 🧱 **Minecraft Server** | Servidor oficial (ou PaperMC / Spigot) |
| ☁️ **Amazon Web Services (AWS)** | Provedor de nuvem usado para hospedar a instância |
| ⚙️ **Terraform v1.13.4** | Ferramenta para provisionamento e gerenciamento da infraestrutura |











---
## 📘 Sumário
- [Pré-requisitos](#-pré-requisitos)
- [Configuração do ambiente no WSL](#-configuração-do-ambiente-no-wsl)
- [Instalação e configuração do ambiente AWS com Terraform](#-instalação-e-configuração-do-ambiente-aws-com-terraform)
- [Instalação e configuração da instância EC2 para o servidor Minecraft](#-instalação-e-configuração-da-instância-ec2-para-o-servidor-minecraft)

---

## ⚙️ Pré-requisitos

Antes de iniciar, verifique se você possui os seguintes itens instalados e configurados:

### 🧰 Ferramentas necessárias
- **Windows 10/11** com suporte ao WSL2
- **WSL2** com uma distribuição Linux (recomendado: *Ubuntu 22.04 LTS*) 
- **[Terraform](https://developer.hashicorp.com/terraform/downloads)** (versão 1.5+)  para saber mais, clique aqui (aqui)[aqui]
- **[AWS CLI](https://aws.amazon.com/cli/)** configurada com suas credenciais
- **[Git](https://git-scm.com/)** para clonar o repositório
- **Chave SSH** para acesso à instância EC2
