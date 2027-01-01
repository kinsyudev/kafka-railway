FROM confluentinc/cp-kafka:7.6.1

# This template runs one broker. Kafka's defaults need three, so consumer groups
# and transactions can't start without these.
ENV KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR=1 \
    KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR=1 \
    KAFKA_TRANSACTION_STATE_LOG_MIN_ISR=1

USER root
RUN mkdir -p /etc/kafka/secrets && chown -R appuser:appuser /etc/kafka/secrets
COPY ssl-secrets-entrypoint.sh /usr/local/bin/ssl-secrets-entrypoint.sh
RUN chmod +x /usr/local/bin/ssl-secrets-entrypoint.sh
ENTRYPOINT ["/usr/local/bin/ssl-secrets-entrypoint.sh"]
