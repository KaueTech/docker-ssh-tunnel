FROM alpine:latest

RUN apk add --no-cache openssh-client bash autossh

# Diretórios
RUN mkdir -p /root/.ssh /pubkey

# Copia o entrypoint
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
