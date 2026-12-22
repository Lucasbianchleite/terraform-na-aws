[🏠 Início](../README.md) / **Operação** · [🚀 Implantação](01-implantacao.md) · [💾 Backup](03-backup-e-atualizacao.md)

# 🛠️ Operação e diagnóstico

<a id="entrar-no-servidor"></a>

## 💻 Entrar no servidor

**No seu computador**, abra a pasta da implantação com o perfil AWS correto. Consulte o comando de sessão gravado pelo Terraform.

```bash
terraform output -raw ssm_command
```

Copie a linha exibida e execute-a no mesmo terminal. O comando usa o **Session Manager**, recurso do AWS Systems Manager que abre um terminal remoto usando as permissões da sua conta. Quando a sessão abrir, os comandos serão executados **na EC2**.

Se aparecer `TargetNotConnected`, confirme a região e aguarde o registro da máquina. Em caso de `AccessDenied`, confira as permissões do usuário que está tentando conectar.

<a id="conferir-a-instalação"></a>

## ✅ Conferir a instalação

Na EC2, consulte o andamento da configuração inicial e as últimas mensagens do instalador.

```bash
sudo cloud-init status --long
sudo journalctl -u minecraft-storage -u minecraft-setup -b -n 50 --no-pager
sudo findmnt --mountpoint /srv/minecraft
sudo tail -n 100 /var/log/minecraft-bootstrap.log
```

O cloud-init deve indicar `done`, a montagem deve exibir o disco XFS e o instalador deve registrar `Bootstrap concluído` na primeira instalação. O serviço `minecraft-setup` repete a preparação após 45 segundos em caso de falha. Confira o ID do EBS em `terraform output -raw world_volume_id` no computador local e compare com o número de série em `lsblk -o NAME,SERIAL,MOUNTPOINT` na EC2. O número de série NVMe omite o hífen do ID. Se o log terminar antes disso, procure erros de pacote, download ou verificação do arquivo. O instalador usa `set -euo pipefail` e interrompe a execução em caso de falha não tratada.

Para confirmar se o processo do jogo está ativo e se terminou de carregar o mundo, consulte o serviço e as mensagens do último boot.

```bash
sudo systemctl status minecraft --no-pager
sudo journalctl -u minecraft -b -n 100 --no-pager
```

Procure `active (running)` e uma mensagem do Minecraft com `Done`. Se houver reinícios repetidos, veja as mensagens que antecedem a primeira parada. O [serviço](../scripts/bootstrap.sh.tftpl) tenta reiniciar dez segundos depois de uma falha e limita as tentativas a quatro partidas em 300 segundos.

Para verificar se há um processo escutando na porta do jogo, filtre as conexões TCP locais.

```bash
sudo ss -lntp 'sport = :25565'
```

Uma linha em `LISTEN` confirma a escuta local. Se o cliente ainda não consegue entrar, confira o IP do jogador e o Security Group. A escuta local por si só não confirma o acesso pela internet.

<a id="arquivos-e-configurações-do-jogo"></a>

## 📁 Arquivos e configurações do jogo

| Local na EC2 | O que contém |
| --- | --- |
| `/srv/minecraft/pending/` | Pacotes completos que aguardam confirmação do S3. Acesso restrito ao administrador |
| `/opt/minecraft/server.jar` | Executável oficial do servidor Java |
| `/srv/minecraft/server/world/` | Dados persistidos do mundo. O backup exige `level.dat` com conteúdo |
| `/srv/minecraft/server/server.properties` | Configurações do jogo |
| `/srv/minecraft/server/eula.txt` | Registro de aceite da licença criado pelo instalador |
| `/etc/systemd/system/minecraft.service` | Serviço que executa o jogo com o usuário de sistema `minecraft` |
| `/var/log/minecraft-bootstrap.log` | Registro do instalador |
| `/usr/local/sbin/minecraft-backup` | Script instalado somente quando o backup está habilitado |

O [modelo de inicialização](../scripts/bootstrap.sh.tftpl) grava estes valores quando ainda não existe um `server.properties`.

```properties
server-port=25565
level-name=world
online-mode=true
enforce-secure-profile=true
enable-query=false
enable-rcon=false
motd=Minecraft na AWS | Lucas Bianchini
max-players=8
view-distance=8
simulation-distance=6
```

O valor de `max-players` limita as vagas configuradas. A distância de visão determina quanto do cenário o servidor envia aos jogadores. A de simulação controla o alcance em que partes do mundo continuam sendo processadas. O desempenho varia conforme atividade, recursos e tamanho do mundo.

<a id="alterar-as-regras"></a>

### ⚙️ Alterar as regras

Avise os jogadores e aguarde o fim de qualquer backup. Para alterar a mensagem de entrada ou as vagas, pare o serviço e abra o arquivo no editor.

```bash
sudo systemctl stop minecraft
sudoedit /srv/minecraft/server/server.properties
```

Se o editor falhar, confira a permissão e a presença do arquivo antes de voltar a iniciar o jogo. Preserve `level-name=world` para o backup continuar localizando o mundo. A porta 25565 também aparece na rede e na saída do Terraform.

Depois de salvar, inicie o serviço e acompanhe a leitura das configurações.

```bash
sudo systemctl start minecraft
sudo journalctl -u minecraft -f
```

Quando aparecer `Done`, saia do acompanhamento com **Ctrl+C** e teste o login. Se a inicialização falhar, reverta os valores editados e confira o registro do serviço. As edições locais duram enquanto esse disco existir.

<a id="liberar-um-novo-jogador"></a>

### 👤 Liberar um novo jogador

No computador local, acrescente o IPv4 público do jogador com `/32` a `player_cidrs` no `terraform.tfvars`. Confira as mudanças propostas.

```bash
terraform plan -out=jogadores.tfplan
```

Procure a nova regra `aws_vpc_security_group_ingress_rule.player`. Se o plano também substituir a EC2, confira se a imagem do sistema mudou e consulte o [guia de preservação do mundo](03-backup-e-atualizacao.md) antes de seguir.

Para aplicar exatamente o plano revisado, execute o arquivo salvo.

```bash
terraform apply jogadores.tfplan
```

Depois de `Apply complete!`, teste o acesso a partir da rede do novo jogador. Se o IP público mudar, a lista de origens também precisará mudar.

<a id="parar-e-voltar-a-iniciar-a-máquina"></a>

## ⏯️ Parar e voltar a iniciar a máquina

No console da AWS, selecione a região do projeto e abra **EC2 → Instâncias**. Escolha a máquina pelo `instance_id` do Terraform. Para uma pausa, use **Parar instância**. Para voltar a jogar, use **Iniciar instância** e espere o serviço carregar o mundo.

Parar apenas `minecraft.service` mantém a máquina ligada. **Encerrar instância** apaga o disco raiz neste projeto. O Elastic IP permanece reservado durante uma parada, e os recursos de armazenamento continuam alocados.

<a id="diagnóstico"></a>

## 🩺 Diagnóstico

| Sintoma | Verificação e ação |
| --- | --- |
| `TargetNotConnected` | Confira o ID, a região, a associação do Elastic IP e se o nó aparece conectado no Systems Manager. Verifique perfil IAM e saída HTTPS |
| `AccessDenied` ao iniciar sessão | Confirme a identidade local e a permissão para abrir uma sessão no destino |
| `Unit minecraft.service could not be found` | Consulte o log de bootstrap. O instalador pode ter parado antes de criar a unidade |
| Tempo de conexão esgotado | Confirme `minecraft_address`, regra do IP de origem, estado da EC2 e escuta na porta 25565 |
| Versão incompatível | Use o cliente Java na versão configurada em [compute.tf](../compute.tf) |
| Acesso recusado mesmo com a porta liberada | Verifique autenticação da conta, perfil do cliente e logs da tentativa de entrada |
| Jogo lento ou processo encerrado | Examine a memória disponível, o disco e os créditos de CPU da instância no console AWS |
| Falha no backup | Confira espaço livre no disco, `world/level.dat` e o registro do serviço de backup |

Para consultar a memória do sistema e o espaço no disco que guarda o mundo, execute dentro da sessão.

```bash
free -h
df -h /srv/minecraft
```

Compare a memória disponível em `available` e o espaço livre em `Avail` com a atividade do servidor. Para aumentar o disco de dados, eleve `world_size_gib`, revise o plano e aplique. Aguarde o novo tamanho aparecer em `lsblk` e reinicie a EC2 em uma janela de manutenção. O serviço de montagem expande o sistema de arquivos XFS a cada inicialização. Se a pasta não existir, revise o log de instalação.

<!-- Inserir aqui uma captura do serviço ativo, sem identificadores da conta. -->

[💾 Backup e atualização](03-backup-e-atualizacao.md) · [🧹 Remover o ambiente](limpeza.md) · [🏠 Voltar ao README](../README.md)
