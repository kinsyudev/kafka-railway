FROM confluentinc/cp-kafka:7.6.1

USER root
RUN mkdir -p /etc/kafka/secrets && chown -R appuser:appuser /etc/kafka/secrets
COPY ssl-secrets-entrypoint.sh /usr/local/bin/ssl-secrets-entrypoint.sh
RUN chmod +x /usr/local/bin/ssl-secrets-entrypoint.sh
USER appuser
ENTRYPOINT ["/usr/local/bin/ssl-secrets-entrypoint.sh"]
