#!/bin/bash
# Roda antes do entrypoint da imagem oficial (/usr/local/bin/entrypoint.sh),
# que aplica as credenciais ACTIVEMQ_* com "sed -i" nos arquivos de conf/.
set -euo pipefail

conf="${ACTIVEMQ_HOME}/conf"

# O entrypoint oficial ignora erros de gravação: sem conf/ gravável (por
# exemplo, com o filesystem da imagem somente leitura), o broker subiria com
# as credenciais padrão (console admin/admin, conexões sem senha). Falha
# antes, com uma mensagem clara.
if [ -n "${ACTIVEMQ_CONNECTION_USER:-}${ACTIVEMQ_JMX_USER:-}${ACTIVEMQ_WEB_USER:-}" ] && [ ! -w "$conf" ]; then
  echo "ERRO: ${conf} não é gravável, e as credenciais ACTIVEMQ_*_USER não seriam aplicadas." >&2
  echo "Com o filesystem somente leitura, monte em ${conf} um volume com uma cópia da configuração da imagem." >&2
  exit 1
fi

# O entrypoint oficial troca o usuário do console só no users.properties. O
# groups.properties continuaria dando o papel "admins" ao usuário admin, e um
# ACTIVEMQ_WEB_USER diferente autenticaria, mas receberia 403.
if [ -n "${ACTIVEMQ_WEB_USER:-}" ]; then
  sed -i "s/^admins=admin\$/admins=${ACTIVEMQ_WEB_USER}/" "${conf}/groups.properties"
fi

exec /usr/local/bin/entrypoint.sh "$@"
