# 🧰 Instalação da AWS CLI no Linux

Este guia mostra como instalar a **AWS Command Line Interface (CLI)** no Linux, conforme a documentação oficial da AWS:  
👉 [Documentação AWS CLI - Getting Started Install](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)

---

## 📦 Passo 1: Baixar e instalar a AWS CLI

No terminal, execute os comandos abaixo:

```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
```

> ⚠️ **DICA:** e o comando unzip não estiver instalado, use:
 ```bash
sudo apt install unzip -y
```


## ⬇️ Passo 2: Verificando a instalação da AWS CLI


No terminal, execute o comando abaixo:

```bash
aws --version
```
A saída esperada será algo semelhante a:
```bash
aws-cli/2.31.30 Python/3.13.9 Linux/6.14.0-34-generic exe/x86_64.ubuntu.24

```

## ⚙️ Passo 3 (opcional): Atualizar a AWS CLI

Caso já tenha uma versão instalada e queira atualizar para a mais recente:
```bash
sudo ./aws/install --bin-dir /usr/local/bin --install-dir /usr/local/aws-cli --update
```

## Com isso, concluímos a etapa de instalação da AWS CLI, ferramenta essencial para permitir a comunicação entre o Terraform e a Cloud da Amazon (AWS).
