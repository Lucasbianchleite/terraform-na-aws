![Minecraft na AWS com Terraform. Cabana iluminada entre pinheiros à beira de um lago em pixel art.](docs/assets/banner.svg)

# 🎮 Servidor Minecraft Java na AWS com Terraform

[🏗️ Arquitetura](#arquitetura) · [📚 Documentação](#documentação) · [⚠️ Limitações](#limitações) · [🧹 Remoção](#remoção)

O projeto cria um servidor **Minecraft Java Edition 26.4.1** em uma máquina virtual da Amazon Web Services (AWS). O Terraform configura a rede e a máquina. Na primeira inicialização, o próprio servidor instala o Java, baixa o jogo e registra um serviço que volta a subir após uma reinicialização.

Os jogadores se conectam pelo mesmo endereço público, inclusive depois de parar e iniciar a máquina. Você escolhe os IPs autorizados e administra o servidor pelo AWS Systems Manager.

| Por onde começar? | O que você vai encontrar |
| --- | --- |
| [**🧭 Passo a passo completo**](docs/01-implantacao.md) | Da instalação das ferramentas e do acesso à AWS até o primeiro login no Minecraft. |
| [**🚀 Começo rápido**](#começo-rápido) | Já tem o ambiente pronto? Clone o projeto, configure os jogadores e inicie o servidor. |

> [!IMPORTANT]
> **Já tem uma instalação antiga?** Antes do primeiro `apply` desta versão, [exporte o mundo do disco raiz](docs/03-backup-e-atualizacao.md#migração-do-layout-antigo). O novo disco começa vazio. Depois da migração, substituir somente a EC2 conserva o mundo. Destruir o ambiente exclui os dois volumes.

<a id="começo-rápido"></a>

## 🚀 Começo rápido

Para seguir pelo terminal Bash, você precisa de Git, Terraform, AWS CLI v2, plugin Session Manager e acesso à AWS. Se ainda falta configurar algo, [siga o passo a passo desde o início](docs/01-implantacao.md#ferramentas).

**1. Clone o projeto e entre na pasta.** Abra o terminal onde deseja salvar o projeto. O `git clone` baixa o repositório para a pasta `terraform-na-aws` e o `cd` entra nela.

```bash
git clone https://github.com/Lucasbianchleite/terraform-na-aws.git
cd terraform-na-aws
```

Se já clonou o projeto, abra a pasta existente. Confira se ela contém `versions.tf` e `terraform.tfvars.example` antes de continuar.

**2. Prepare o Terraform.** O primeiro comando instala o provedor AWS travado no projeto. O segundo verifica a configuração.

```bash
terraform init -lockfile=readonly
terraform validate
```

Procure a confirmação de que a configuração é válida. Se aparecer erro de versão, [confira os requisitos](docs/01-implantacao.md#ferramentas).

**3. Crie a configuração local.** O comando copia o exemplo e preserva um arquivo existente.

```bash
cp -n terraform.tfvars.example terraform.tfvars
```

Abra `terraform.tfvars` e substitua o IP de exemplo em `player_cidrs` pelo IPv4 público de cada jogador, com `/32`. Para usar backup diário, marque `enable_backups = true`. Leia o [EULA do Minecraft](https://www.minecraft.net/eula) e só marque `accept_minecraft_eula = true` se aceitar os termos.

**4. Confira a conta e as mudanças.** Consulte a identidade que a AWS vai usar.

```bash
aws sts get-caller-identity
```

Confira se `Account` corresponde à conta desejada. Se precisar trocar de perfil, veja [Conta e permissões](docs/01-implantacao.md#conta-e-permissões). Depois, gere o plano para revisar o que o Terraform pretende criar, alterar ou remover.

```bash
terraform plan -out=minecraft.tfplan
```

Na primeira implantação, espere criação de recursos. Se houver exclusão ou substituição, revise a pasta, a conta e o estado do Terraform antes de seguir. Para erros de autenticação ou de variáveis, veja o [diagnóstico da implantação](docs/01-implantacao.md#problemas-na-implantação).

**5. Aplique o plano aprovado.** Este comando cria recursos que podem gerar cobrança. Ao receber um plano salvo, o Terraform executa as ações sem pedir outra confirmação.

```bash
terraform apply minecraft.tfplan
```

Ao final, use o comando exibido em `ssm_command` para abrir a sessão administrativa. Dentro dela, acompanhe a inicialização do jogo.

```bash
sudo journalctl -u minecraft-setup -u minecraft-storage -u minecraft -f
```

Quando o registro mostrar `Done`, abra **Multijogador → Conexão direta** no Minecraft Java 26.4.1 e cole o valor de `minecraft_address`. Se a conexão falhar, consulte o [diagnóstico por sintoma](docs/02-operacao.md#diagnóstico).

<a id="arquitetura"></a>

## 🏗️ Arquitetura

![Os jogadores chegam pelo Elastic IP na porta 25565. A EC2 usa um disco EBS e inicia as conexões com o Systems Manager e o S3 opcional.](docs/assets/arquitetura.svg)

| Parte | Configuração do projeto |
| --- | --- |
| Jogo | Servidor oficial Java Edition, sem modificações. Autenticação de contas ativa e limite configurado de 8 jogadores |
| Máquina virtual | Amazon EC2 `t3.medium` com Amazon Linux 2023 e Corretto 25. Memória máxima do Java de 2.048 MiB por padrão |
| Acesso | IPv4 público reservado (Elastic IP), entrada TCP 25565 por origem e administração pelo Session Manager |
| Disco | Dois volumes Amazon EBS `gp3` criptografados, por padrão 25 GiB para o sistema e 25 GiB para os dados |
| Backup opcional | Desativado por padrão. Quando ativo, mantém localmente envios pendentes e guarda os backups no S3 por 14 dias por padrão |
| Ferramentas | Terraform 1.17.3 no fluxo de validação e provedor AWS 6.75.0 no [arquivo de versões travadas](.terraform.lock.hcl) |

[🏗️ Entenda os recursos e suas dependências](docs/arquitetura.md) · [⚙️ Consulte as variáveis e os limites](docs/configuracao.md)

<a id="documentação"></a>

## 📚 Documentação

| Objetivo | Guia |
| --- | --- |
| Preparar o ambiente e entrar no jogo | [🚀 Implantação e primeiro acesso](docs/01-implantacao.md) |
| Entender o caminho do tráfego e as permissões | [🏗️ Rede, segurança e servidor](docs/arquitetura.md) |
| Escolher a máquina, ajustar memória e entender o plano | [⚙️ Variáveis, saídas e testes](docs/configuracao.md) |
| Administrar o jogo e resolver falhas | [🛠️ Operação e diagnóstico](docs/02-operacao.md) |
| Salvar, restaurar ou atualizar o mundo | [💾 Backup e atualização](docs/03-backup-e-atualizacao.md) |
| Encerrar o ambiente | [🧹 Limpeza e verificação](docs/limpeza.md) |
| Consultar siglas e termos | [📖 Glossário](docs/glossario.md) |

<a id="limitações"></a>

## ⚠️ Limitações

- **Disponibilidade.** Há uma EC2 em uma única sub-rede. Durante a compactação do backup, o jogo fica parado. Se a máquina falhar, outra instância não assume automaticamente.
- **Atualizações.** A imagem do sistema é consultada na AWS por padrão. Uma imagem nova ou uma alteração no script de inicialização pode levar o Terraform a substituir a máquina. [O que observar no plano](docs/configuracao.md#mudanças-que-pedem-atenção).
- **Compatibilidade.** O servidor usa a edição Java. O código fixa a versão do jogo e o instalador espera a arquitetura x86_64 do Amazon Linux 2023.
- **Custos.** O volume de dados é um recurso adicional cobrado pela AWS. Parar a EC2 mantém os dois discos e o endereço público alocados. Confira os serviços alocados na região escolhida. [Preços da AWS](https://aws.amazon.com/pricing/).

<a id="remoção"></a>

## 🧹 Remoção

Depois de exportar o mundo e tratar o bucket opcional, gere o plano de remoção e confira cada recurso listado.

```bash
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
```

Se a lista corresponder ao ambiente que você quer encerrar, execute o plano salvo.

```bash
terraform apply destroy.tfplan
```

Confirme o resultado no Terraform e na AWS. Um bucket com objetos pode impedir a conclusão mesmo que a máquina já tenha sido removida. [Procedimento completo de limpeza](docs/limpeza.md).

---

**Lucas Bianchini Leite** · [GitHub](https://github.com/Lucasbianchleite) · [LinkedIn](https://www.linkedin.com/in/lucasbianchini01/)
