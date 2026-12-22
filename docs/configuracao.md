[🏠 Início](../README.md) / **Configuração** · [🏗️ Arquitetura](arquitetura.md) · [🛠️ Operação](02-operacao.md)

# ⚙️ Configuração e validação

Os arquivos `.tf` descrevem o ambiente que o Terraform deve manter. Para personalizar o seu servidor, use `terraform.tfvars` na raiz. O [modelo](../terraform.tfvars.example) contém valores de exemplo. O arquivo [variables.tf](../variables.tf) define os padrões e as validações.

<a id="variáveis"></a>

## 🎛️ Variáveis

| Nome | Padrão do código | Como escolher |
| --- | --- | --- |
| `aws_region` | `"us-east-1"` | Região da conta onde os recursos serão criados |
| `project_name` | `"minecraft-lab"` | De 4 a 28 caracteres. Comece com letra minúscula, use letras minúsculas, números e hífen. Termine com letra ou número |
| `player_cidrs` | Obrigatório | De 1 a 30 redes IPv4 distintas em formato canônico, de `/24` a `/32`. Prefira `/32` para liberar um endereço por vez |
| `accept_minecraft_eula` | `false` | O plano exige `true`. Leia o [contrato de licença](https://www.minecraft.net/eula) antes de aceitar |
| `instance_type` | `"t3.medium"` | Tipo da máquina, conforme a tabela de memória |
| `java_heap_mib` | `2048` | Inteiro a partir de 1024 MiB, limitado pelo tipo de máquina |
| `volume_size_gib` | `25` | Capacidade do disco raiz. Inteiro de 20 a 128 GiB |
| `world_size_gib` | `25` | Disco de dados separado. Inteiro de 10 a 512 GiB. Planeje espaço para o mundo e um pacote de backup. O volume pode crescer, mas não encolher no local |
| `ami_id` | `null` | Consulta a imagem atual na região. Para fixar, use `ami-` seguido de 17 dígitos hexadecimais minúsculos. Escolha Amazon Linux 2023 x86_64 compatível com o instalador |
| `enable_backups` | `false` | Ativa o bucket, as permissões de envio e o agendamento no servidor |
| `backup_retention_days` | `14` | Número inteiro de 1 a 365 dias para expiração de arquivos em `world/` quando o backup está ativo |

Use `203.0.113.0/24` para a rede inteira. `203.0.113.10/24` é rejeitado porque há bits de host ativos. Para liberar apenas aquele endereço, use `/32`.

O valor `203.0.113.10/32` do modelo é ilustrativo. Mesmo passando na validação de formato, ele não identifica a conexão da sua casa. O Terraform verifica a faixa e a quantidade de endereços. Ele não consulta a origem real dos jogadores.

<a id="limites-do-java"></a>

## ☕ Limites do Java

A **JVM** é o processo que executa o programa Java. O *heap* é a parte da memória que ela usa para manter objetos do jogo. O [instalador](../scripts/bootstrap.sh.tftpl) define o início em `-Xms1024M` e o máximo em `-Xmx${java_heap_mib}M`. O sistema operacional e outras partes da JVM também precisam de memória.

| Tipo EC2 | Máximo de `java_heap_mib` aceito pelo projeto |
| --- | ---: |
| `t3.medium` | 3.072 MiB |
| `t3.large` | 6.144 MiB |
| `t3.xlarge` | 12.288 MiB |

Esses limites vêm de `local.max_heap_mib` em [compute.tf](../compute.tf). Se o valor exceder o limite, a pré-condição da instância interrompe o plano. A máquina usa créditos de CPU no modo `standard`. O desempenho sustentado depende da carga e do saldo disponível.

<a id="mudanças-que-pedem-atenção"></a>

## ⚠️ Mudanças que pedem atenção

| O que mudou | Efeito a conferir no plano |
| --- | --- |
| Endereço de um jogador | A regra correspondente em `aws_vpc_security_group_ingress_rule.player` deve acompanhar o novo CIDR. Confira também possíveis alterações independentes, como uma nova imagem da EC2 |
| Limite do Java, versão do jogo ou conteúdo do instalador | Se o texto final do `user_data` mudar, `user_data_replace_on_change = true` determina a substituição da instância |
| Ativação ou desativação dos backups | Muda o conteúdo entregue à máquina. Também adiciona ou remove o bucket e a política de escrita |
| AMI detectada automaticamente | A consulta pode devolver outra imagem em um plano posterior. Uma nova AMI pode provocar a substituição da EC2 |
| Retenção do backup | Com backup ativo, a duração faz parte da regra de expiração do S3. A redução do prazo pode atingir arquivos que já estão no bucket |

> [!WARNING]
> Procure `aws_instance.minecraft` no plano. Se houver indicação de substituição, exporte e teste a cópia do mundo antes de aplicar. Confira também `aws_ebs_volume.world`. Se o plano remover ou substituir esse recurso, os dados serão perdidos sem uma cópia externa. A substituição isolada da instância preserva o disco de dados. [Procedimento de backup](03-backup-e-atualizacao.md).

<a id="saídas-após-a-criação"></a>

## 📤 Saídas após a criação

O arquivo [outputs.tf](../outputs.tf) define os valores que você pode consultar depois da implantação. Para exibir as saídas registradas no estado atual, execute na raiz do projeto.

```bash
terraform output
```

| Saída | Resultado |
| --- | --- |
| `minecraft_address` | IPv4 do Elastic IP e porta `25565` para o cliente Java |
| `world_volume_id` | ID do EBS persistente para conferir a montagem após uma substituição |
| `instance_id` | Identificador da máquina EC2 para comandos de administração |
| `ssm_command` | Comando que abre a sessão remota na região configurada |
| `backup_bucket` | Nome do bucket quando o backup está ativo. Quando desativado, o valor é nulo e a saída pode não aparecer |

Se nenhuma saída aparecer, verifique se o Terraform terminou de criar os recursos e se a pasta contém o estado correto.

<a id="estado-local"></a>

## 📂 Estado local

O **estado** (*state*) associa cada endereço do código, como `aws_instance.minecraft`, ao identificador real que a AWS forneceu. Este repositório usa armazenamento local de estado. O bucket de backup é exclusivo dos arquivos do jogo.

| Arquivo ou pasta | Tratamento |
| --- | --- |
| `terraform.tfstate` e cópias | Guarde de forma protegida. Ao mudar de máquina, preserve o estado antes de voltar a administrar a infraestrutura |
| `terraform.tfvars` | Configuração local, incluindo os endereços liberados |
| `*.tfplan` | Plano salvo, que pode conter valores da configuração e do estado. Gere um plano novo após mudanças |
| `.terraform/` | Diretório local de inicialização com os provedores instalados |
| `.terraform.lock.hcl` | Arquivo versionado com a seleção do provedor e suas somas de verificação |

Confira as exclusões em [.gitignore](../.gitignore). Clonar o repositório em outro computador recupera o código e o arquivo de versões. Para administrar uma implantação existente, recupere também o estado correspondente. [Como o Terraform usa o estado](https://developer.hashicorp.com/terraform/language/state).

<a id="testes-sem-criar-recursos"></a>

## 🧪 Testes sem criar recursos

Para conferir a formatação e baixar as dependências travadas, execute os comandos abaixo a partir da raiz. A opção `-backend=false` pula a inicialização do armazenamento de estado nessa verificação.

```bash
terraform fmt -check -recursive
terraform init -backend=false -lockfile=readonly
```

A formatação passa sem listar arquivos. Se aparecerem caminhos, esses arquivos divergem do formato esperado. Depois de uma inicialização bem-sucedida, valide a configuração e rode os testes.

```bash
terraform validate
terraform test
```

A [suíte](../tests/infra.tftest.hcl) usa um provedor AWS simulado. Espere sete testes aprovados. Um erro mostra o nome do cenário e a condição que falhou.

| Cenário | O que confere |
| --- | --- |
| `default_plan` | Regras de entrada da porta 25565, disco criptografado, token de metadados obrigatório e ausência de bucket no padrão |
| `backup_plan` | Restrições de acesso público selecionadas e proteção contra esvaziamento automático do bucket |
| `reject_eula_not_accepted` | Rejeição de plano sem aceite da licença |
| `reject_open_firewall` | Rejeição de entrada a partir de `0.0.0.0/0` |
| `reject_host_in_network` | Rejeição de um endereço de host com prefixo de rede `/24` |
| `persistent_world` | Aceitação da rede canônica, tamanho e criptografia do EBS e parâmetros seguros de desconexão |
| `reject_heap_above_instance_capacity` | Rejeição de heap acima do limite da instância |

O [GitHub Actions](../.github/workflows/validate.yml) simula falta de espaço, indisponibilidade do S3 e reenvio com o [teste de backup](../tests/backup.sh). Também verifica a sintaxe Bash do backup e do instalador gerado com e sem bucket. A conectividade, a inicialização e a restauração do mundo exigem verificação no ambiente real.

[🚀 Implantação](01-implantacao.md) · [🛠️ Operação](02-operacao.md) · [🏠 Voltar ao README](../README.md)
