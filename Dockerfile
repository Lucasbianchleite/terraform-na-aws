# ===============================
# Minecraft Java Server Dockerfile
# ===============================

# Base oficial com Java (estável e leve)
FROM eclipse-temurin:21-jre

# Diretório de trabalho dentro do container
WORKDIR /data

# Variáveis de ambiente
# EULA precisa estar TRUE para o servidor subir
ENV EULA=TRUE
ENV MEMORY=2G
ENV VERSION=1.20.4

# Instala dependências básicas
RUN apt-get update && \
    apt-get install -y curl && \
    rm -rf /var/lib/apt/lists/*

# Baixa o server.jar oficial do Minecraft
RUN curl -o server.jar \
    https://piston-data.mojang.com/v1/objects/$( \
      curl -s https://launchermeta.mojang.com/mc/game/version_manifest.json \
      | grep -A 5 "\"id\": \"$VERSION\"" \
      | grep sha1 | head -n 1 | cut -d '"' -f 4 \
    )/server.jar

# Aceita o EULA automaticamente
RUN echo "eula=${EULA}" > eula.txt

# Porta padrão do Minecraft
EXPOSE 25565

# Volume para persistência (mundo, configs, plugins)
VOLUME ["/data"]

# Comando de inicialização
CMD java -Xms${MEMORY} -Xmx${MEMORY} -jar server.jar nogui
