## 🧰 Instalação do Terraform no Ubuntu 24.04.3 LTS (Desktop)

Antes de iniciarmos a configuração da infraestrutura, precisamos instalar o **Terraform** — a ferramenta responsável por provisionar e gerenciar nossos recursos na **AWS**.

Neste projeto, utilizaremos o **Ubuntu 24.04.3 LTS (Desktop)** como sistema operacional base.  
📦 [Clique aqui para baixar o Ubuntu Desktop](https://ubuntu.com/download/desktop).

Além disso, utilizaremos o **Terraform v1.13.4**, conforme a versão estável mais recente no momento da criação deste projeto.

---

### 🪜 Passos de Instalação do Terraform

Todos os comandos abaixo foram retirados diretamente da [documentação oficial do Terraform](https://developer.hashicorp.com/terraform/downloads).

---
 ### Primeiramente, instale o terraform com a sequencia de comandos abaixo:
```bash
# Adiciona a chave GPG oficial da HashiCorp
wget -O - https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg

# Adiciona o repositório oficial do Terraform ao APT
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] \
https://apt.releases.hashicorp.com $(grep -oP '(?<=UBUNTU_CODENAME=).*' /etc/os-release || lsb_release -cs) main" \
| sudo tee /etc/apt/sources.list.d/hashicorp.list

# Atualiza os pacotes e instala o Terraform
sudo apt update && sudo apt install terraform -y
```

após execultar os comandos abaixo, certifique-se de que o terraform esta instalado com o comando
```bash

terraform -version

```

A saida esperada deve ser
```bash

Terraform v1.13.4
on linux_amd64

```
