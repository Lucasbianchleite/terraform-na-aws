[🏠 Início](../README.md) / **Glossário** · [🏗️ Arquitetura](arquitetura.md) · [⚙️ Configuração](configuracao.md)

# 📖 Glossário do projeto

<a id="terraform"></a>

## 🧱 Terraform

| Termo | Significado neste repositório |
| --- | --- |
| Infraestrutura como código | Descrição da infraestrutura em arquivos versionados. O Terraform calcula as mudanças necessárias para chegar à configuração desejada |
| Provedor (*provider*) | Componente que permite ao Terraform consultar e administrar recursos da AWS |
| Recurso | Objeto administrado, como uma instância ou uma regra de rede |
| Fonte de dados (*data*) | Consulta a uma informação existente, como o identificador de uma imagem Linux |
| Variável | Entrada que personaliza a configuração. Os valores locais ficam em `terraform.tfvars` |
| Plano | Lista de ações propostas para a infraestrutura. Pode ser salva para execução posterior |
| Aplicação (*apply*) | Execução das ações do plano na conta configurada |
| Estado (*state*) | Registro que relaciona os endereços do código aos recursos reais. Este projeto usa `terraform.tfstate` local |
| Saída (*output*) | Valor disponibilizado pelo Terraform, como o endereço para jogar |
| Arquivo de dependências | `.terraform.lock.hcl` registra a versão escolhida do provedor e dados para verificar os arquivos baixados |
| Provedor simulado | Substituto usado em [testes](../tests/infra.tftest.hcl) para verificar planos sem criar recursos reais |

<a id="aws-e-rede"></a>

## ☁️ AWS e rede

| Termo | Significado neste repositório |
| --- | --- |
| Região | Área geográfica da AWS onde os recursos regionais são criados. `us-east-1` é a região padrão do projeto |
| Zona de disponibilidade | Local de infraestrutura dentro de uma região. Uma sub-rede pertence a uma zona |
| VPC | Rede virtual privada que delimita os endereços e recursos de rede do laboratório |
| Sub-rede | Parte da VPC. A sub-rede do projeto é pública por ter uma rota para o Internet Gateway |
| CIDR | Forma de representar uma faixa de IPs. Em IPv4, `/32` seleciona um endereço e `/24` representa um bloco de 256 endereços |
| Internet Gateway | Componente que conecta a VPC à internet |
| Security Group | Conjunto de regras de tráfego associado à interface de rede da EC2 |
| TCP e porta | O TCP transporta a conexão entre jogador e máquina. A porta identifica o serviço, como `25565` para o jogo |
| HTTPS | Comunicação HTTP protegida por TLS. As conexões externas do instalador e do agente usam TCP 443 |
| Elastic IP | Endereço IPv4 público reservado na conta e associado à instância |
| IAM | Serviço que define quais identidades podem realizar cada ação na AWS |
| Função IAM | Identidade que a EC2 assume para obter permissões temporárias |
| ARN | Identificador de um recurso AWS, usado, por exemplo, para limitar o acesso ao prefixo de backups |
| AWS CLI | Programa de terminal usado para consultar a conta, abrir sessões e transferir objetos |
| SSM e Session Manager | AWS Systems Manager e seu recurso de acesso remoto à máquina por uma sessão autenticada |

<a id="servidor-e-dados"></a>

## 🗄️ Servidor e dados

| Termo | Significado neste repositório |
| --- | --- |
| EC2 | Serviço de máquinas virtuais da AWS. Uma máquina individual é chamada de instância |
| AMI | Imagem usada para criar a instância com o sistema operacional |
| EBS e gp3 | Serviço de discos da AWS e o tipo de volume de uso geral escolhido para os discos do sistema e do mundo |
| S3, bucket e prefixo | Armazenamento de objetos, contêiner que os reúne e começo do nome dos objetos. Os backups têm o prefixo `world/` |
| User data e cloud-init | Conteúdo de inicialização enviado à EC2 e programa Linux que o executa no primeiro boot |
| systemd e timer | Gerenciador de serviços do Linux e unidade que programa uma execução, como o backup diário |
| Java, JVM e heap | Java é a plataforma do servidor. A JVM executa o jogo e usa o heap como parte da memória do processo |
| MiB e GiB | Unidades de memória ou armazenamento. Um GiB equivale a 1.024 MiB |
| JAR | Arquivo que reúne o programa Java do servidor |
| EULA | Contrato de licença do usuário final. O plano exige que o operador confirme o aceite |
| UTC | Referência de horário do agendamento de backup, independente do fuso do jogador |

[🏠 Voltar ao README](../README.md)
