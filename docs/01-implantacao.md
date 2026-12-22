# 01 · Do zero ao primeiro acesso

[Início](../README.md) · [Operação →](02-operacao.md)

## 1. Preparar o ambiente

No Windows, use PowerShell para instalar o WSL se ainda precisar dele.

```powershell
wsl --install -d Ubuntu
```

Abra o terminal Ubuntu após concluir a instalação. Instale o Git, o Terraform **1.17.3**, a AWS CLI **v2** e o plugin **Session Manager** na distribuição Linux. Se você já usa Linux, siga os mesmos passos no seu terminal. [Instalar Terraform](https://developer.hashicorp.com/terraform/install) · [Instalar AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) · [Instalar plugin Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html).

```bash
git --version
terraform version
aws --version
session-manager-plugin --version
```

## 2. Autenticar e conferir a conta

Se sua conta usa IAM Identity Center, configure o perfil uma vez. Use o perfil e a região habilitados na sua conta.

```bash
aws configure sso --profile minecraft-lab
aws sso login --profile minecraft-lab
export AWS_PROFILE=minecraft-lab
aws sts get-caller-identity
```

O perfil que provisiona recursos precisa de acesso a VPC/EC2 e EBS, leitura do parâmetro público da AMI no SSM, criação de função e perfil IAM e `iam:PassRole` para passar essa função à EC2. Com backup ativo, também precisa de permissões de provisionamento S3. A identidade que abre a sessão precisa das permissões do Session Manager. Use uma conta ou perfil autorizado para laboratório. [Configurar AWS CLI com SSO](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html).

## 3. Configurar o laboratório

```bash
git clone https://github.com/Lucasbianchleite/terraform-na-aws.git
cd terraform-na-aws
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars
```

| Variável | O que preencher |
| --- | --- |
| `aws_region` | A região em que sua conta vai criar a EC2. O exemplo usa `us-east-1` |
| `player_cidrs` | O IPv4 **público de saída** de cada jogador com `/32`. Substitua os endereços reservados do exemplo |
| `accept_minecraft_eula` | Leia os termos e altere para `true` se aceitar |
| `instance_type`, `java_heap_mib` | Comece com `t3.medium` e `2048` MiB |
| `enable_backups` | Decida antes do primeiro deploy. Ativar depois modifica o bootstrap e pode substituir a instância |

[Leia o EULA do Minecraft](https://www.minecraft.net/eula).

## 4. Revisar e aplicar

```bash
terraform init
terraform validate
terraform plan -out=minecraft.tfplan
terraform show minecraft.tfplan
terraform apply minecraft.tfplan
```

Confira no plano as portas, os CIDRs, o tipo de EC2 e os recursos de armazenamento. Em uma nova implantação, são esperados uma VPC, uma instância, um Elastic IP e o perfil IAM. Com backups ativos aparecem também os recursos S3. Se aparecer uma substituição da EC2 em uma instalação existente, preserve o mundo antes de aplicar.

<!-- Adicionar captura do resumo do terraform plan. -->

## 5. Verificar o servidor

```bash
terraform output -raw minecraft_address
terraform output -raw ssm_command
```

Execute o comando SSM exibido. O registro da EC2 no SSM pode demorar na primeira inicialização. Dentro da sessão, veja o resultado do cloud-init e acompanhe o Minecraft.

```bash
sudo cloud-init status --wait
sudo systemctl status minecraft --no-pager
sudo journalctl -u minecraft -f
```

Quando aparecer `Done` no log, abra **Minecraft Java 26.4.1 → Multiplayer → Direct Connection** e cole o endereço de `minecraft_address`. Teste a partir de um IP que consta em `player_cidrs`.

<!-- Adicionar capturas de Multiplayer, endereço e primeiro login. -->
