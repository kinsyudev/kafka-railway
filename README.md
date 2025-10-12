# Kafka + Kafka UI on Railway

Deploy and host Apache Kafka (Confluent image) with Kafka UI on Railway using Private Networking for internal traffic and HTTP for the UI.

## Services
- **Kafka** (single-broker, KRaft mode) via `confluentinc/cp-kafka:7.6.1`
- **Kafka UI** via `provectuslabs/kafka-ui:latest`

## Railway Template Setup

### 1. Create Template
- Railway → Workspace → Templates → New Template
- Add Service → Source: GitHub → point Kafka service to `services/kafka`
- Name it exactly: `kafka`
- Add Service → Source: GitHub → point Kafka UI service to `services/kafka-ui`
- Name it: `kafka-ui`

### 2. Kafka Service Configuration

**Service Name:** `kafka`

**Source:** Dockerfile from repo (`services/kafka`)

**Variables:**
```
KAFKA_PROCESS_ROLES=broker,controller
KAFKA_NODE_ID=1
KAFKA_LISTENERS=PLAINTEXT://0.0.0.0:9092,CONTROLLER://0.0.0.0:9093
KAFKA_ADVERTISED_LISTENERS=PLAINTEXT://${{ RAILWAY_PRIVATE_DOMAIN }}:9092
KAFKA_LISTENER_SECURITY_PROTOCOL_MAP=CONTROLLER:PLAINTEXT,PLAINTEXT:PLAINTEXT
KAFKA_INTER_BROKER_LISTENER_NAME=PLAINTEXT
KAFKA_CONTROLLER_LISTENER_NAMES=CONTROLLER
KAFKA_CONTROLLER_QUORUM_VOTERS=1@127.0.0.1:9093
KAFKA_LOG_DIRS=/var/lib/kafka/data
KAFKA_CLUSTER_ID=${{ secret(22, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_") }}
```

**Volume:**
- Mount path: `/var/lib/kafka/data`

**Networking:**
- Private Networking: Enabled (default)
- Public Networking: Disabled

### 3. Kafka UI Service Configuration

**Service Name:** `kafka-ui`

**Source:** Dockerfile from repo (`services/kafka-ui`)

**Variables:**
```
SERVER_PORT=8080
KAFKA_CLUSTERS_0_NAME=Local
KAFKA_CLUSTERS_0_BOOTSTRAPSERVERS=${{ kafka.RAILWAY_PRIVATE_DOMAIN }}:9092
KAFKA_CLUSTERS_0_PROPERTIES_SECURITY_PROTOCOL=PLAINTEXT
```

**Networking:**
- Public Networking: HTTP
- Healthcheck path: `/`

### 4. Finalize
- Click **Create Template**
- Test the deployment
- (Optional) Publish to marketplace
- Add "Deploy on Railway" button once you have the template URL

## Architecture Notes

- **KRaft Mode:** No ZooKeeper dependency for simplified single-broker setup
- **Cluster ID:** Generated once at first deploy using Railway's template variable function
- **Private Networking:** Kafka UI connects to Kafka broker internally over Railway's private network
- **Persistence:** Volume attached to Kafka for data durability across deployments
- **Security:** Kafka is not publicly exposed; only Kafka UI has a public endpoint

## Local Development

If you want to test locally:

```bash
docker compose up -d
```

(Note: Add a `docker-compose.yml` file for local testing if needed)

## Common Use Cases

- Event streaming platform for microservices
- Real-time data pipelines
- Message broker for distributed systems
- Stream processing with Kafka Streams
- Change data capture (CDC) pipelines

## Dependencies

- Docker (Confluent Platform Kafka image)
- Railway Private Networking
- Railway Volumes for persistence

## Why Deploy Kafka on Railway?

Railway provides a simple platform to deploy and scale Kafka without complex infrastructure management. With built-in private networking, persistent volumes, and horizontal scaling support, you can focus on building event-driven applications while Railway handles the infrastructure.
