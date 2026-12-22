[🏠 Início](../README.md) / **Implantação** · [⚙️ Configuração](configuracao.md) · [🛠️ Operação](02-operacao.md)

# 🚀 Implantação e primeiro acesso

![A configuração passa por um plano antes da aplicação. A associação do endereço e a inicialização da máquina podem ocorrer em paralelo. O último passo é testar o login.](assets/implantacao.svg)

<a id="ferramentas"></a>

## 🧰 Ferramentas

Os exemplos usam **Bash**, o interpretador de comandos do Linux. No Windows, o Windows Subsystem for Linux (WSL) permite usar o Ubuntu. Se precisar instalá-lo, abra o PowerShell como administrador e solicite a distribuição Ubuntu.

```powershell
wsl --install -d Ubuntu
```

Reinicie o Windows se solicitado e crie o usuário local ao abrir o Ubuntu. A partir daqui, use o terminal Ubuntu para todos os comandos. Instale as ferramentas no mesmo ambiente em que vai executar o Terraform.

| Ferramenta | Para que serve | Instalação |
| --- | --- | --- |
| Git | Baixa o projeto e mantém o histórico de arquivos | [Git para Linux](https://git-scm.com/downloads/linux) |
| Terraform | Lê os arquivos `.tf` e calcula as mudanças na infraestrutura | [Binários da versão usada na automação](https://releases.hashicorp.com/terraform/1.17.3/) |
| AWS CLI v2 | Interface de linha de comando da AWS para autenticação e operação | [Guia da AWS](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) |
| Plugin Session Manager | Abre o terminal remoto pelo serviço da AWS | [Instalação por sistema](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) |

Confira, na ordem, as versões do Git, Terraform, AWS CLI e plugin.

```bash
git --version
terraform version
aws --version
session-manager-plugin --version
```

Cada linha deve imprimir uma versão. Se vir `command not found`, confirme se instalou a ferramenta no Linux e se o diretório do executável está no `PATH`, a lista de locais em que o terminal procura programas. O projeto aceita Terraform a partir de 1.17.3 e abaixo de 1.18.0.

<a id="conta-e-permissões"></a>

## 🔐 Conta e permissões

Use uma conta AWS em que você possa criar recursos de laboratório. Um **perfil** identifica as configurações de acesso usadas pela AWS CLI. O Terraform pode usar o mesmo perfil. A região padrão deste projeto é `us-east-1`, definida em [variables.tf](../variables.tf).

Se sua organização usa **IAM Identity Center**, o serviço de login centralizado da AWS, obtenha com o administrador o endereço de acesso e a região do serviço. Para cadastrar um perfil local, execute o assistente e selecione a conta e a função autorizadas.

```bash
aws configure sso --profile minecraft-lab
```

O assistente deve gravar o perfil após a autorização no navegador. Se a conta não aparecer, confira a atribuição de acesso com o administrador. Para quem já tem acesso configurado por outro método, basta usar o nome do próprio perfil. [Configuração oficial do Identity Center](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html).

Para iniciar ou renovar uma sessão do Identity Center, faça o login abaixo.

```bash
aws sso login --profile minecraft-lab
```

Após o navegador confirmar o login, selecione o perfil neste terminal. A segunda linha consulta a identidade ativa.

```bash
export AWS_PROFILE=minecraft-lab
aws sts get-caller-identity
```

Confira se `Account` identifica a conta esperada e se `Arn` corresponde à identidade escolhida. Repita a seleção de perfil em um terminal novo. A região do login pode ser diferente da região dos recursos.

**Antes de aplicar**, confirme que a identidade pode gerenciar a rede, EC2, volumes, endereço público e os recursos de IAM do projeto. IAM controla identidades e permissões na AWS. O operador precisa poder passar a função à EC2 (`iam:PassRole`), consultar o parâmetro da imagem pelo Systems Manager e abrir sessões. Com backup ativo, também precisa gerenciar o bucket S3. [Permissões por identidade](arquitetura.md#quem-pode-fazer-o-quê).

<a id="baixar-e-configurar"></a>

## 📥 Baixar e configurar

O primeiro comando baixa o repositório. O segundo entra na pasta que contém `versions.tf`. Se já tiver essa pasta, abra-a diretamente.

```bash
git clone https://github.com/Lucasbianchleite/terraform-na-aws.git
cd terraform-na-aws
```

Se o Git avisar que a pasta já existe, abra-a e procure `versions.tf` e `terraform.tfvars.example`. Se aparecer `Repository not found`, confira a URL do repositório.

Para preparar os valores locais sem sobrescrever um arquivo existente, copie o modelo.

```bash
cp -n terraform.tfvars.example terraform.tfvars
```

Abra `terraform.tfvars` no editor. O Terraform lê esse arquivo automaticamente. Os valores abaixo aparecem no [modelo](../terraform.tfvars.example).

```hcl
player_cidrs = ["203.0.113.10/32"]
```

Troque o endereço reservado pelo IPv4 público de saída da sua conexão. O sufixo `/32` seleciona um endereço específico. Para mais jogadores, inclua os demais endereços entre aspas, separados por vírgulas. Um endereço da rede doméstica, como `192.168.1.10`, não identifica o jogador na internet.

Leia o [contrato de licença do Minecraft](https://www.minecraft.net/eula). A variável `accept_minecraft_eula` precisa ser `true` para o plano passar. Se desejar o agendamento diário, configure também `enable_backups = true` antes da primeira implantação. [Todas as variáveis](configuracao.md).

Se já usou a versão que gravava no disco raiz, siga a [migração](03-backup-e-atualizacao.md#migração-do-layout-antigo) antes de aplicar qualquer plano.

<a id="plano-e-criação"></a>

## 📋 Plano e criação

O Terraform baixa o provedor, o componente que conversa com a AWS. A opção `-lockfile=readonly` conserva a seleção de versão registrada no repositório. A validação seguinte confere se os arquivos são compatíveis entre si.

```bash
terraform init -lockfile=readonly
terraform validate
```

Após as confirmações de inicialização e configuração válida, gere o plano e abra o arquivo salvo para revisar as ações.

```bash
terraform plan -out=minecraft.tfplan
terraform show minecraft.tfplan
```

Leia a legenda do plano. `+` indica criação, `~` indica atualização, `-` indica remoção e `-/+` indica substituição com remoção primeiro. Confira a região escolhida no arquivo de variáveis, as origens da porta 25565, o volume raiz, `aws_ebs_volume.world`, `aws_volume_attachment.world` e os recursos opcionais. Se mudou qualquer valor depois da revisão, gere um novo plano.

> [!WARNING]
> Aplicar o plano cria recursos cobrados pela AWS. Um plano salvo já representa sua aprovação. Revise-o antes de executar a próxima linha. [Comportamento do Terraform](https://developer.hashicorp.com/terraform/cli/commands/apply).

Aplique apenas o plano que acabou de conferir.

```bash
terraform apply minecraft.tfplan
```

Procure `Apply complete!` e as saídas do projeto. O Terraform registra localmente em `terraform.tfstate` a relação entre os nomes no código e os recursos da AWS. Guarde esse arquivo para as próximas operações. [Estado e arquivos locais](configuracao.md#estado-local).

<a id="primeiro-login"></a>

## 🎮 Primeiro login

Para consultar o endereço do jogo, o identificador da máquina e o comando de sessão administrativa, liste as saídas do Terraform.

```bash
terraform output
```

Copie o conteúdo de `ssm_command` sem as aspas externas e execute-o no terminal local. Ele abre uma sessão na EC2. Se o destino ainda não estiver conectado, consulte o [diagnóstico do Session Manager](02-operacao.md#diagnóstico).

Dentro da EC2, espere o **cloud-init**, programa que executa o instalador da máquina na primeira inicialização, terminar.

```bash
sudo cloud-init status --wait
```

O estado `done` indica que o cloud-init registrou o instalador. A preparação continua em segundo plano. Confira a montagem do volume, o instalador e o jogo. Se o serviço do jogo ainda não existir, veja as mensagens de `minecraft-setup` e `minecraft-storage`.

```bash
sudo systemctl status minecraft-storage minecraft-setup minecraft --no-pager
sudo journalctl -u minecraft-storage -u minecraft-setup -u minecraft -f
```

O serviço deve estar `active (running)`. Aguarde a mensagem `Done` no registro do Minecraft. Use **Ctrl+C** para sair do acompanhamento dos registros. No cliente Minecraft **Java 26.4.1**, abra **Multijogador → Conexão direta**, cole `minecraft_address` e entre no mundo. Esse teste confirma a conexão a partir do IP autorizado.

<!-- Inserir aqui a captura do primeiro acesso, com os identificadores pessoais ocultos. -->

<a id="problemas-na-implantação"></a>

## 🩺 Problemas na implantação

| Sintoma | Onde verificar |
| --- | --- |
| Versão do Terraform incompatível | Compare a versão instalada com `required_version` em [versions.tf](../versions.tf) |
| Falha ao instalar o provedor | Verifique a conectividade com o registro da HashiCorp e a presença de `.terraform.lock.hcl` |
| Perfil ausente ou sessão expirada | Confira `AWS_PROFILE` e renove o login do perfil |
| Erro de variável | Confira se `terraform.tfvars` está na raiz, os prefixos de rede e o aceite da licença |
| `AccessDenied` ou `UnauthorizedOperation` | Localize a ação negada na mensagem e confira as permissões da identidade ativa |
| Criação interrompida | Preserve o estado. Corrija a causa e gere um novo plano na mesma pasta para identificar o que ainda falta |
| Jogo indisponível após o término do plano | Examine o cloud-init, o serviço e as regras de entrada nessa ordem |

[🏠 Voltar ao README](../README.md) · [🛠️ Operar o servidor](02-operacao.md)
