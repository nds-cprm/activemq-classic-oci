# ActiveMQ Classic

ActiveMQ Classic sem root, com suporte a JDBC do PostgreSQL.

* Referência: https://github.com/apache/activemq/tree/main/assembly/src/docker

Imagem baseada na oficial [`apache/activemq-classic`](https://hub.docker.com/r/apache/activemq-classic), com o driver JDBC do PostgreSQL e preparada para rodar sem root:

* roda como o usuário `activemq` (UID 1000, grupo primário 0);
* funciona com UID arbitrário do grupo 0, como na SCC `restricted-v2` do OpenShift/OKD: `conf`, `data` e `tmp` são graváveis pelo grupo 0;
* corrige o usuário do console web no `groups.properties` (ver [Variáveis de ambiente](#variáveis-de-ambiente));
* se receber credenciais e `conf` não for gravável, falha ao iniciar com uma mensagem clara. A imagem oficial subiria com as credenciais padrão.

## Build args

| Arg | Padrão |
|-----|--------|
| `ACTIVEMQ_VERSION` | 6.1.2 |
| `POSTGRES_JDBC_VERSION` | 42.7.8 |

## Portas

* WebConsole: `8161`
* JMX MBean server: `1099`
* Conector TCP (OpenWire): `61616`
* AMQP: `5672`
* STOMP: `61613`
* MQTT: `1883`
* WS: `61614`

## Variáveis de ambiente

| Variável | Descrição |
|----------|-----------|
| `ACTIVEMQ_CONNECTION_USER` | Usuário dos conectores de transporte (JMS etc.). Sem ele, as conexões não pedem usuário nem senha. |
| `ACTIVEMQ_CONNECTION_PASSWORD` | Senha dos conectores de transporte. Usar com `ACTIVEMQ_CONNECTION_USER`. |
| `ACTIVEMQ_JMX_USER` | Usuário do JMX. Com ele, o broker aceita conexões JMX remotas; sem ele, só locais. |
| `ACTIVEMQ_JMX_PASSWORD` | Senha do JMX. Usar com `ACTIVEMQ_JMX_USER`. |
| `ACTIVEMQ_WEB_USER` | Usuário do WebConsole (padrão da imagem: `admin`). |
| `ACTIVEMQ_WEB_PASSWORD` | Senha do WebConsole (padrão da imagem: `admin`). |
| `ACTIVEMQ_OPTS_MEMORY` | Memória da JVM (padrão `-Xms64M -Xmx1G`). |

O entrypoint da imagem oficial aplica as credenciais com `sed -i` nos arquivos de `conf` a cada início. Por isso:

* **Senhas** não podem ter `/`, `&`, `\` nem espaços, que quebram o `sed`.
* **Usuário do console:** a imagem oficial troca o usuário só no `users.properties`. Com um `ACTIVEMQ_WEB_USER` diferente de `admin`, o login funciona, mas o console responde 403. O `nonroot-entrypoint.sh` desta imagem troca também o `admins=admin` do `groups.properties`.

## Usuário e permissões

| Caminho | Conteúdo |
|---------|----------|
| `/opt/apache-activemq/conf` | Configuração. O entrypoint altera os arquivos quando há credenciais. |
| `/opt/apache-activemq/data` | KahaDB (mensagens persistentes), `activemq.log` e `audit.log`. |
| `/opt/apache-activemq/tmp` | Diretórios de trabalho do Jetty (`java.io.tmpdir`). |

Os três pertencem ao grupo 0, com as mesmas permissões do dono (`chmod g=u`).

```bash
# usuário padrão (activemq, 1000:0)
docker run -d -p 8161:8161 -p 61616:61616 ndscprm/activemq-classic:6.1.2

# UID arbitrário do grupo 0, como no OpenShift
docker run -d --user 1000680000:0 -p 8161:8161 -p 61616:61616 ndscprm/activemq-classic:6.1.2
```

Um volume em `data` precisa ser gravável pelo UID do container ou pelo grupo 0. No Kubernetes, use `fsGroup: 0`; no OpenShift, a SCC atribui o `fsGroup`.

## Filesystem somente leitura

Com `--read-only` (ou `readOnlyRootFilesystem: true` no Kubernetes), monte um volume em cada caminho gravável. Sem credenciais, `conf` não precisa ser gravável. Com credenciais, `conf` precisa de um volume com uma cópia da configuração da imagem, porque um volume vazio esconderia os arquivos.

No docker, um volume nomeado novo é preenchido com o conteúdo da imagem na primeira montagem:

```bash
docker run -d --read-only \
  --tmpfs /tmp --tmpfs /opt/apache-activemq/tmp \
  -v amq-conf:/opt/apache-activemq/conf \
  -v amq-data:/opt/apache-activemq/data \
  -e ACTIVEMQ_WEB_USER=console -e ACTIVEMQ_WEB_PASSWORD=segredo \
  -p 8161:8161 -p 61616:61616 ndscprm/activemq-classic:6.1.2
```

Se as credenciais forem passadas e `conf` estiver somente leitura, o container termina com erro, em vez de subir com as credenciais padrão (console `admin`/`admin` e conexões sem senha).

No Kubernetes, o chart [`activemq-classic`](https://github.com/nds-cprm/helm-charts/tree/main/charts/activemq-classic) monta um `emptyDir` em `conf` e o preenche com um init container.
