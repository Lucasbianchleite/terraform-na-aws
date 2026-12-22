<div align="center">

<h1>⛏️ Minecraft Java na AWS</h1>
<p><strong>Da primeira linha de Terraform ao primeiro login no mundo.</strong></p>

[![Terraform 1.17.3](https://img.shields.io/badge/Terraform-1.17.3-623CE4?style=flat-square&logo=terraform&logoColor=white)](https://github.com/hashicorp/terraform/releases/tag/v1.17.3)
[![AWS Provider 6.75.0](https://img.shields.io/badge/AWS%20Provider-6.75.0-FF9900?style=flat-square)](https://github.com/hashicorp/terraform-provider-aws/releases/tag/v6.75.0)
[![Minecraft Java 26.4.1](https://img.shields.io/badge/Minecraft%20Java-26.4.1-388E3C?style=flat-square)](https://www.minecraft.net/en-us/article/minecraft-java-edition-26-4-1)
[![Corretto 25](https://img.shields.io/badge/Corretto-25-007B92?style=flat-square)](https://docs.aws.amazon.com/corretto/latest/corretto-25-ug/amazon-linux-install.html)

**Lucas Bianchini Leite** · Laboratório de infraestrutura como código

[Implantação](docs/01-implantacao.md) · [Arquitetura](#-arquitetura) · [Operação](docs/02-operacao.md) · [Backup e atualização](docs/03-backup-e-atualizacao.md)

</div>

---

O Terraform provisiona um servidor vanilla em Amazon Linux com Elastic IP. Os jogadores acessam pela porta do Minecraft e a administração é feita pelo AWS Systems Manager. O mundo fica em um volume EBS criptografado, com opção de backup diário em S3.

## 📘 Sumário

| Etapa | O que você vai fazer |
| --- | --- |
| [01 · Do zero ao primeiro acesso](docs/01-implantacao.md) | Preparar Windows/WSL, autenticar na AWS, revisar o plano e entrar no servidor |
| [02 · Arquitetura e operação](docs/02-operacao.md) | Entender a rede, administrar por SSM e diagnosticar falhas |
| [03 · Backup, atualização e limpeza](docs/03-backup-e-atualizacao.md) | Proteger o mundo, testar a restauração, atualizar versões e remover recursos |

## 🧱 Arquitetura

```mermaid
flowchart LR
    Player["Jogador · Minecraft Java"] -->|TCP 25565| EIP["Elastic IP"]
    Admin["Administrador · AWS CLI"] --> SSM["AWS Systems Manager"]
    subgraph VPC["VPC · uma sub-rede pública"]
        IGW["Internet Gateway"]
        EC2["Amazon EC2 · AL2023"]
        EBS["EBS gp3 · mundo e configurações"]
        IGW --> EC2
        EC2 --- EBS
    end
    EIP --> IGW
    EC2 -->|HTTPS| SSM
    EC2 -. Backup opcional .-> S3["S3 privado"]
    classDef game fill:#dff2d8,stroke:#477c39,color:#182716
    classDef aws fill:#fff0d9,stroke:#ad6816,color:#382005
    classDef data fill:#ebe5fc,stroke:#7353b5,color:#241747
    class Player game
    class EIP,IGW,EC2,SSM aws
    class EBS,S3 data
```

| Componente | Versão ou configuração |
| --- | --- |
| Terraform | [1.17.3](https://github.com/hashicorp/terraform/releases/tag/v1.17.3) |
| Provedor AWS | [6.75.0](https://github.com/hashicorp/terraform-provider-aws/releases/tag/v6.75.0), registrado no lock file |
| Minecraft Java | [26.4.1](https://www.minecraft.net/en-us/article/minecraft-java-edition-26-4-1), servidor vanilla oficial |
| Java | [Amazon Corretto 25 Headless](https://docs.aws.amazon.com/corretto/latest/corretto-25-ug/amazon-linux-install.html) |
| EC2 | `t3.medium` por padrão, [Amazon Linux 2023](https://docs.aws.amazon.com/linux/al2023/ug/ec2.html), 2 GiB de heap Java |
| Armazenamento | EBS gp3 criptografado de 25 GiB. Backup diário em S3 se habilitado |

## 🚀 Começo rápido

Instale Terraform, AWS CLI v2 e o plugin Session Manager no mesmo ambiente. Com credenciais AWS ativas, abra a raiz do projeto.

```bash
cp terraform.tfvars.example terraform.tfvars
# Leia o EULA e configure a aceitação e os IPv4 dos jogadores no tfvars.
terraform init
terraform plan -out=minecraft.tfplan
terraform apply minecraft.tfplan
terraform output -raw minecraft_address
terraform output -raw ssm_command
```

> [!TIP]
> O `apply` termina antes de o Minecraft gerar o mundo. Abra a sessão SSM e confira a mensagem `Done` no log antes de conectar. [Passo a passo completo](docs/01-implantacao.md).

## 💰 Custo e duração

Confira o preço da EC2, do EBS, do IPv4 público, da transferência e do S3 opcional na sua região. Pausar a EC2 evita a cobrança de computação enquanto parada, mas o volume e o Elastic IP continuam alocados. Exporte o mundo antes de destruir a infraestrutura. [Preços do IPv4 na AWS](https://aws.amazon.com/vpc/pricing/) · [Guia de limpeza](docs/03-backup-e-atualizacao.md#remover-o-laboratório).

## ✅ Validação local

```bash
terraform fmt -check -recursive
terraform init -backend=false
terraform validate
terraform test
```

Os testes de plano usam um provedor simulado e não criam recursos. A infraestrutura é de um servidor em uma zona: serve para laboratório e pequenos grupos. Uma substituição da EC2 também substitui o volume raiz, por isso a exportação do mundo faz parte do procedimento de atualização.

## 📁 Estrutura do repositório

| Caminho | Conteúdo |
| --- | --- |
| [network.tf](network.tf) | VPC, sub-rede, rotas, Security Group e Elastic IP |
| [compute.tf](compute.tf) | Amazon Linux, EC2, EBS e versões do Minecraft |
| [iam.tf](iam.tf) | Perfil da EC2 com acesso SSM e escrita no prefixo de backup |
| [backups.tf](backups.tf) | S3 privado, criptografia e retenção |
| [scripts/](scripts/) | Bootstrap da instância e backup do mundo |
| [tests/](tests/) | Validação dos planos e das entradas |

<!-- Adicionar aqui uma foto do servidor após a implantação. -->

---

<div align="center">

**Lucas Bianchini Leite** · [GitHub](https://github.com/Lucasbianchleite) · [LinkedIn](https://www.linkedin.com/in/lucasbianchini01/)

</div>
