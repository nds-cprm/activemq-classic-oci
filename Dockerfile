# https://github.com/apache/activemq/tree/main/assembly/src/docker
ARG ACTIVEMQ_VERSION=6.1.2

FROM apache/activemq-classic:${ACTIVEMQ_VERSION}

ARG POSTGRES_JDBC_VERSION=42.7.8

COPY nonroot-entrypoint.sh /usr/local/bin/nonroot-entrypoint.sh

# Não-root: usuário activemq (UID 1000) com grupo primário 0, e os diretórios
# em que o broker grava (conf, data, tmp) graváveis pelo grupo 0. Assim a
# imagem roda com o UID padrão ou com um UID arbitrário do grupo 0
# (OpenShift). O grupo primário 0 também fica no /etc/passwd: alguns runtimes
# usam o grupo de lá em vez do declarado no USER.
RUN wget -qO /opt/apache-activemq/lib/postgresql-${POSTGRES_JDBC_VERSION}.jar \
        https://jdbc.postgresql.org/download/postgresql-${POSTGRES_JDBC_VERSION}.jar && \
    mkdir -p $ACTIVEMQ_HOME/tmp && \
    useradd --uid 1000 --gid 0 --home-dir $ACTIVEMQ_HOME --no-create-home \
        --shell /usr/sbin/nologin activemq && \
    chgrp -R 0 $ACTIVEMQ_HOME/conf $ACTIVEMQ_HOME/data $ACTIVEMQ_HOME/tmp && \
    chmod -R g=u $ACTIVEMQ_HOME/conf $ACTIVEMQ_HOME/data $ACTIVEMQ_HOME/tmp && \
    chmod 0755 /usr/local/bin/nonroot-entrypoint.sh

USER 1000:0

ENTRYPOINT ["/usr/local/bin/nonroot-entrypoint.sh"]
CMD ["activemq", "console"]
