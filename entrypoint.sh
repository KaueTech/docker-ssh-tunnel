#!/bin/bash
set -e

PUBKEY_DIR="/pubkey"
mkdir -p "$PUBKEY_DIR"

# Gera chave RSA apenas se não existir
if [ ! -f /root/.ssh/id_rsa ]; then
    echo "Gerando nova chave RSA..."
    ssh-keygen -t rsa -b 4096 -f /root/.ssh/id_rsa -N "" -C "docker-reverse-ssh"
fi

# Exibe chave pública
cat /root/.ssh/id_rsa.pub > "$PUBKEY_DIR/id_rsa.pub"

# Variáveis obrigatórias
: "${SSH_USER:?Falta SSH_USER}"
: "${SSH_HOST:?Falta SSH_HOST}"
: "${EXPOSE_PORTS:?Falta EXPOSE_PORTS}"  # ex: nginx:80:50001;electrs:50001;cloudflared:50003;

# Remove espaços, quebras de linha e possíveis ;; extras
EXPOSE_PORTS=$(echo "$EXPOSE_PORTS" | tr -d '[:space:]' | sed 's/;;*/;/g' | sed 's/;$//')

# Monta parâmetros -R dinamicamente
SSH_R_FLAGS=""
IFS=';' read -ra PORT_PAIRS <<< "$EXPOSE_PORTS"
for PAIR in "${PORT_PAIRS[@]}"; do
    [ -z "$PAIR" ] && continue

    # Divide pelo ":"
    IFS=':' read -ra PARTS <<< "$PAIR"
    LOCAL_HOST="${PARTS[0]}"
    LOCAL_PORT="${PARTS[1]}"
    VPS_PORT="${PARTS[2]:-$LOCAL_PORT}"  # se não definir, usa mesma porta local

    SSH_R_FLAGS="$SSH_R_FLAGS -R ${VPS_PORT}:${LOCAL_HOST}:${LOCAL_PORT}"
done

echo "Criando reverse SSH tunnels para VPS $SSH_HOST:"
echo "$SSH_R_FLAGS"

# Mantém túnel vivo usando autossh
exec autossh -M 0 -N $SSH_R_FLAGS ${SSH_USER}@${SSH_HOST} \
    -o ExitOnForwardFailure=yes \
    -o ServerAliveInterval=60 \
    -o ServerAliveCountMax=3 \
    -o StrictHostKeyChecking=no
