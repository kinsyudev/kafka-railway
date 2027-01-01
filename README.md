# Deploy and Host Kafka + Kafka UI on Railway

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/MYUVJg?referralCode=o-PWL9&utm_medium=integration&utm_source=template&utm_campaign=generic)

Apache Kafka (single-broker, KRaft mode) plus Kafka UI, pre-configured for Railway. Kafka runs on Private Networking for secure, internal traffic; Kafka UI is exposed via HTTP for convenient topic and consumer inspection. Ideal for prototypes, tutorials, and staging environments that need event streaming without operational overhead.

## About Hosting Kafka + Kafka UI

This template deploys a single Kafka broker using Confluent's cp-kafka (KRaft, no ZooKeeper) and Kafka UI for observability. Your apps communicate with Kafka over Railway's Private Networking; only the UI is public. Use Kafka UI to browse topics, create partitions, inspect messages, and view consumer groups. The setup prioritizes simplicity over high availability, making it great for development, demos, and lightweight staging. Scale vertically by increasing service resources. For persistence across restarts, attach a Railway Volume to the Kafka service. Run client services in the same Railway project to reach the broker over its internal address and port.

## Common Use Cases

- Prototype and test event-driven microservices
- Demos, workshops, and learning Kafka basics
- Staging environments mirroring production topics

## Dependencies for Kafka + Kafka UI Hosting

- Railway project with Private Networking enabled
- Client services deployed in the same Railway project/network
- Optional Railway Volume for Kafka data persistence
- Recommended resources: ≥1 GB RAM for Kafka, ≥512 MB for Kafka UI

### Deployment Dependencies

- Confluent Kafka image: https://hub.docker.com/r/confluentinc/cp-kafka
- Kafka UI docs: https://ui.docs.kafbat.io/
- Railway Private Networking: https://docs.railway.app/guides/private-networking
- Railway Volumes: https://docs.railway.app/guides/volumes

### Implementation Details

- Broker address: use the internal hostname/port shown in Railway service details.
- Kafka UI is preconfigured to connect over Private Networking, and its public URL requires a login.
- Single-broker KRaft is not HA; add brokers/partitions for resilience if needed.

## Why Deploy Kafka + Kafka UI on Railway?

Railway is a singular platform to deploy your infrastructure stack. Railway will host your infrastructure so you don't have to deal with configuration, while allowing you to vertically and horizontally scale it.

By deploying Kafka + Kafka UI on Railway, you are one step closer to supporting a complete full-stack application with minimal burden. Host your servers, databases, AI agents, and more on Railway.

## Services

- **Kafka** (single-broker, KRaft mode) via `confluentinc/cp-kafka:7.6.1`
- **Kafka UI** via `ghcr.io/kafbat/kafka-ui:v1.5.1`

## Signing in to Kafka UI

Open the Kafka UI service's public URL and sign in as `admin`. The password is in the service's `SPRING_SECURITY_USER_PASSWORD` variable, which Railway generates when you deploy the template.

### Updating an existing deployment

Earlier versions of this template deployed Kafka UI without a login, and its connection settings did not match the broker. To update your Kafka UI service, first go to **Settings > Healthcheck Path** and change it from `/` to `/actuator/health`. With a login, `/` redirects to the sign-in page, which Railway counts as a failed health check.

Then set these variables on the same service and redeploy it:

```bash
KAFKA_CLUSTERS_0_PROPERTIES_SECURITY_PROTOCOL=SASL_PLAINTEXT
KAFKA_CLUSTERS_0_PROPERTIES_SASL_MECHANISM=PLAIN
KAFKA_CLUSTERS_0_PROPERTIES_SASL_JAAS_CONFIG=org.apache.kafka.common.security.plain.PlainLoginModule required username='kafka' password='${{kafka.KAFKA_PASSWORD}}';
AUTH_TYPE=LOGIN_FORM
SPRING_SECURITY_USER_NAME=admin
SPRING_SECURITY_USER_PASSWORD=<a long random password>
```

Setting the variables does not replace the Kafka UI image. To leave the unmaintained `provectuslabs/kafka-ui` image, the service must also be rebuilt from the current version of this repository.

Earlier versions also couldn't run consumer groups or transactions. Rebuilding the Kafka service from the current version of this repository fixes consumer groups. For transactions, also set this variable on the Kafka service and redeploy it:

```bash
KAFKA_LISTENER_NAME_INTERNAL_PLAIN_SASL_JAAS_CONFIG=org.apache.kafka.common.security.plain.PlainLoginModule required username='kafka' password='${{KAFKA_PASSWORD}}' user_kafka='${{KAFKA_PASSWORD}}';
```

## Connecting to Kafka

### Environment Variables

Add these to your consumer/producer service on Railway:

```bash
KAFKA_BOOTSTRAP_SERVERS=${{ kafka.KAFKA_INTERNAL_URL }}
KAFKA_SECURITY_PROTOCOL=SASL_PLAINTEXT
KAFKA_SASL_MECHANISM=PLAIN
KAFKA_SASL_USERNAME=kafka
KAFKA_SASL_PASSWORD=${{ kafka.KAFKA_PASSWORD }}
```

For external access with TLS encryption (requires TCP proxy enabled + PKCS12 keystore):

```bash
KAFKA_BOOTSTRAP_SERVERS=${{ kafka.KAFKA_URL }}
KAFKA_SECURITY_PROTOCOL=SASL_SSL
KAFKA_SASL_MECHANISM=PLAIN
KAFKA_SASL_USERNAME=kafka
KAFKA_SASL_PASSWORD=${{ kafka.KAFKA_PASSWORD }}
```

**Enabling TLS for External Clients:**

Set these variables in your Kafka service to enable SSL/TLS:

- `KAFKA_P12_B64`: Base64-encoded PKCS12 keystore (e.g., `cat server.p12 | base64`)
- `KAFKA_SSL_KEYSTORE_PASSWORD`: Password used to create the PKCS12 keystore

The entrypoint automatically upgrades the `EXTERNAL` listener from `SASL_PLAINTEXT` to `SASL_SSL` when `KAFKA_P12_B64` is present. Your certificate's SAN must match the `RAILWAY_TCP_PROXY_DOMAIN` for clients to trust it.

To generate a self-signed PKCS12 keystore:

```bash
openssl req -new -x509 -days 365 -nodes -keyout server.key -out server.crt -subj "/CN=your-domain.railway.app"
openssl pkcs12 -export -in server.crt -inkey server.key -out server.p12 -name kafka -passout pass:yourpassword
cat server.p12 | base64
```

### KafkaJS Example (Node.js/TypeScript)

```typescript
import { Kafka } from 'kafkajs';

const kafka = new Kafka({
  clientId: 'my-app',
  brokers: [process.env.KAFKA_BOOTSTRAP_SERVERS!],
  sasl: {
    mechanism: 'plain',
    username: process.env.KAFKA_SASL_USERNAME!,
    password: process.env.KAFKA_SASL_PASSWORD!,
  },
  ssl: process.env.KAFKA_SECURITY_PROTOCOL === 'SASL_SSL',
});

const producer = kafka.producer();
await producer.connect();
await producer.send({
  topic: 'test-topic',
  messages: [{ value: 'Hello Kafka!' }],
});
await producer.disconnect();

const consumer = kafka.consumer({ groupId: 'test-group' });
await consumer.connect();
await consumer.subscribe({ topic: 'test-topic', fromBeginning: true });
await consumer.run({
  eachMessage: async ({ topic, partition, message }) => {
    console.log({
      value: message.value?.toString(),
    });
  },
});
```
