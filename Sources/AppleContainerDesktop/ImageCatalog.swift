import Foundation

struct PopularContainerImage: Identifiable, Hashable {
    var id: String { reference }
    var name: String
    var reference: String
    var category: String
    var summary: String
    var defaultPorts: String
    var defaultEnv: String
    var defaultCommand: String
    var preferredPlatform: String
    var enableRosetta: Bool
    var macWarning: String?

    var isRecommendedForMac: Bool {
        macWarning == nil
    }
}

enum PopularImageCatalog {
    static let all: [PopularContainerImage] = [
        item("Alpine", "alpine:latest", "Base", "Tiny Linux base"),
        item("Ubuntu", "ubuntu:latest", "Base", "General Linux base"),
        item("Debian", "debian:latest", "Base", "Stable Linux base"),
        item("BusyBox", "busybox:latest", "Base", "Tiny shell toolbox"),
        item("Fedora", "fedora:latest", "Base", "Current Fedora base"),
        item("Rocky Linux", "rockylinux:9", "Base", "RHEL-compatible base"),
        item("AlmaLinux", "almalinux:9", "Base", "RHEL-compatible base"),
        item("Oracle Linux", "oraclelinux:9", "Base", "Oracle Linux base"),
        item("Amazon Linux", "amazonlinux:2023", "Base", "AWS base image"),
        item("Arch Linux", "archlinux:latest", "Base", "Rolling Linux base"),
        item("openSUSE Leap", "opensuse/leap:latest", "Base", "SUSE base image"),
        item("Nix", "nixos/nix:latest", "Base", "Nix package manager"),

        item("NGINX", "nginx:latest", "Web", "HTTP reverse proxy", ports: "8080:80"),
        item("Apache HTTPD", "httpd:latest", "Web", "Apache web server", ports: "8080:80"),
        item("Caddy", "caddy:latest", "Web", "Automatic HTTPS web server", ports: "8080:80"),
        item("Traefik", "traefik:latest", "Web", "Cloud-native proxy", ports: "8080:80\n8081:8080"),
        item("HAProxy", "haproxy:latest", "Web", "High-performance load balancer", ports: "8080:80"),
        item("Envoy", "envoyproxy/envoy:v1.31-latest", "Web", "Service proxy", ports: "10000:10000"),
        item("Varnish", "varnish:latest", "Web", "HTTP cache", ports: "8080:80"),

        item("Node.js", "node:lts-alpine", "Language", "JavaScript runtime"),
        item("Python", "python:3.12-slim", "Language", "Python runtime"),
        item("Go", "golang:1.23-alpine", "Language", "Go toolchain"),
        item("Rust", "rust:1.83-slim", "Language", "Rust toolchain"),
        item("Temurin JRE", "eclipse-temurin:21-jre", "Language", "Java runtime"),
        item("Maven", "maven:3-eclipse-temurin-21", "Language", "Java build tool"),
        item("Gradle", "gradle:8-jdk21", "Language", "Gradle build tool"),
        item("PHP Apache", "php:8.3-apache", "Language", "PHP web runtime", ports: "8080:80"),
        item("Ruby", "ruby:3.3-slim", "Language", "Ruby runtime"),
        item("Perl", "perl:5.40-slim", "Language", "Perl runtime"),
        item("Swift", "swift:6.0", "Language", "Swift toolchain"),
        item("GCC", "gcc:14", "Language", "C/C++ compiler"),
        item("Deno", "denoland/deno:alpine", "Language", "TypeScript runtime"),
        item("Bun", "oven/bun:alpine", "Language", "JavaScript runtime"),
        item("NGINX Unit", "nginx/unit:latest", "Language", "Polyglot app server", ports: "8080:80"),

        item("Redis", "redis:7-alpine", "Data", "In-memory data store", ports: "6379:6379"),
        item("Valkey", "valkey/valkey:8-alpine", "Data", "Redis-compatible store", ports: "6379:6379"),
        item("Memcached", "memcached:alpine", "Data", "Memory object cache", ports: "11211:11211"),
        item("Postgres", "postgres:16-alpine", "Data", "Relational database", ports: "5432:5432", env: "POSTGRES_PASSWORD=postgres"),
        item("MySQL", "mysql:8", "Data", "Relational database", ports: "3306:3306", env: "MYSQL_ROOT_PASSWORD=mysql"),
        item("MariaDB", "mariadb:11", "Data", "Relational database", ports: "3306:3306", env: "MARIADB_ROOT_PASSWORD=mariadb"),
        item("MongoDB", "mongo:7", "Data", "Document database", ports: "27017:27017"),
        item("CouchDB", "couchdb:3", "Data", "Document database", ports: "5984:5984", env: "COUCHDB_USER=admin\nCOUCHDB_PASSWORD=password"),
        item("Neo4j", "neo4j:5", "Data", "Graph database", ports: "7474:7474\n7687:7687", env: "NEO4J_AUTH=none"),
        item("InfluxDB", "influxdb:2", "Data", "Time-series database", ports: "8086:8086"),
        item("TimescaleDB", "timescale/timescaledb:latest-pg16", "Data", "Time-series Postgres", ports: "5432:5432", env: "POSTGRES_PASSWORD=postgres"),
        item("Cassandra", "cassandra:5", "Data", "Wide-column database", ports: "9042:9042", warning: "Heavy JVM database; laptop memory pressure is common."),
        item("ClickHouse", "clickhouse/clickhouse-server:latest", "Data", "Analytical database", ports: "8123:8123\n9000:9000"),
        item("QuestDB", "questdb/questdb:latest", "Data", "Time-series database", ports: "9000:9000\n8812:8812"),
        item("Adminer", "adminer:latest", "Data", "Database web admin", ports: "8080:8080"),
        item("pgAdmin", "dpage/pgadmin4:latest", "Data", "Postgres admin UI", ports: "8080:80", env: "PGADMIN_DEFAULT_EMAIL=admin@example.com\nPGADMIN_DEFAULT_PASSWORD=password"),

        item("RabbitMQ", "rabbitmq:3-management", "Messaging", "Message broker", ports: "5672:5672\n15672:15672"),
        item("Mosquitto", "eclipse-mosquitto:2", "Messaging", "MQTT broker", ports: "1883:1883"),
        item("NATS", "nats:2", "Messaging", "Lightweight messaging", ports: "4222:4222\n8222:8222"),
        item("Kafka", "apache/kafka:latest", "Messaging", "Event streaming", ports: "9092:9092"),
        item("Redpanda", "redpanda/redpanda:latest", "Messaging", "Kafka-compatible streaming", ports: "9092:9092\n9644:9644", command: "redpanda start --overprovisioned --smp 1 --memory 1G --reserve-memory 0M --node-id 0 --check=false"),
        item("Pulsar", "apache/pulsar:latest", "Messaging", "Pub/sub streaming", ports: "6650:6650\n8080:8080", command: "bin/pulsar standalone", warning: "Standalone Pulsar is resource-heavy on laptops."),

        item("MinIO", "minio/minio:latest", "Storage", "S3-compatible object store", ports: "9000:9000\n9001:9001", env: "MINIO_ROOT_USER=minioadmin\nMINIO_ROOT_PASSWORD=minioadmin", command: "server /data --console-address :9001"),
        item("Registry", "registry:2", "Storage", "Docker registry", ports: "5000:5000"),
        item("Portainer", "portainer/portainer-ce:latest", "Ops", "Container management UI", ports: "9443:9443", warning: "Designed around Docker-compatible daemon access; Apple container integration may be limited."),
        item("Gitea", "gitea/gitea:latest", "Ops", "Lightweight Git service", ports: "3000:3000\n2222:22"),
        item("Drone", "drone/drone:2", "Ops", "CI server", ports: "8080:80"),
        item("Jenkins", "jenkins/jenkins:lts", "Ops", "CI automation", ports: "8080:8080\n50000:50000", warning: "Runs well but is heavyweight for quick local Mac checks."),
        item("GitLab CE", "gitlab/gitlab-ce:latest", "Ops", "GitLab all-in-one", ports: "8080:80\n2222:22", warning: "Very heavy all-in-one stack; high memory and startup time on laptops."),
        item("SonarQube", "sonarqube:community", "Ops", "Code quality server", ports: "9000:9000", warning: "Heavy JVM service; best with explicit memory limits."),

        item("Grafana", "grafana/grafana:latest", "Observability", "Metrics dashboard", ports: "3000:3000"),
        item("Prometheus", "prom/prometheus:latest", "Observability", "Metrics database", ports: "9090:9090"),
        item("Node Exporter", "prom/node-exporter:latest", "Observability", "Host metrics exporter", ports: "9100:9100", warning: "Host-level metrics may be limited inside a macOS VM/container boundary."),
        item("Loki", "grafana/loki:latest", "Observability", "Log aggregation", ports: "3100:3100"),
        item("Promtail", "grafana/promtail:latest", "Observability", "Log collector", warning: "Needs host log mounts to be useful on macOS."),
        item("Jaeger", "jaegertracing/all-in-one:latest", "Observability", "Distributed tracing", ports: "16686:16686\n4317:4317\n4318:4318"),
        item("OTel Collector", "otel/opentelemetry-collector-contrib:latest", "Observability", "Telemetry collector", ports: "4317:4317\n4318:4318"),
        item("Fluent Bit", "fluent/fluent-bit:latest", "Observability", "Log processor"),
        item("Elasticsearch", "elasticsearch:8.15.0", "Observability", "Search engine", ports: "9200:9200", env: "discovery.type=single-node\nxpack.security.enabled=false", warning: "High memory JVM workload; not ideal as a quick Mac preset."),
        item("Kibana", "kibana:8.15.0", "Observability", "Elastic dashboard", ports: "5601:5601", warning: "Usually needs Elasticsearch and more memory than a small local preset."),
        item("Logstash", "logstash:8.15.0", "Observability", "Data pipeline", ports: "5044:5044", warning: "Heavy JVM pipeline service; tune memory before long runs."),
        item("Vector", "vectorim/vector:latest-alpine", "Observability", "Telemetry pipeline"),
        item("Tempo", "grafana/tempo:latest", "Observability", "Trace storage", ports: "3200:3200\n4317:4317\n4318:4318"),

        item("curl", "curlimages/curl:latest", "Tools", "HTTP CLI"),
        item("Restic", "restic/restic:latest", "Tools", "Backup CLI"),
        item("Git", "alpine/git:latest", "Tools", "Git CLI"),
        item("kubectl", "bitnami/kubectl:latest", "Tools", "Kubernetes CLI"),
        item("Helm", "alpine/helm:latest", "Tools", "Kubernetes package CLI"),
        item("Terraform", "hashicorp/terraform:latest", "Tools", "Infrastructure CLI"),
        item("Vault", "hashicorp/vault:latest", "Tools", "Secrets service", ports: "8200:8200", env: "VAULT_DEV_ROOT_TOKEN_ID=root", command: "server -dev -dev-listen-address=0.0.0.0:8200"),
        item("Consul", "hashicorp/consul:latest", "Tools", "Service discovery", ports: "8500:8500", command: "agent -dev -client=0.0.0.0"),
        item("Podman", "quay.io/podman/stable:latest", "Tools", "Container CLI image", warning: "Nested container engines usually need privileges unavailable in Apple container."),
        item("Docker CLI", "docker:27-cli", "Tools", "Docker client CLI", warning: "Needs access to a Docker-compatible daemon socket."),
        item("Docker in Docker", "docker:27-dind", "Tools", "Nested Docker daemon", warning: "Requires privileged daemon behavior and is not a good Apple container default."),
        item("Code Server", "ghcr.io/coder/code-server:latest", "Dev", "VS Code in browser", ports: "8080:8080"),
        item("Jupyter", "jupyter/base-notebook:latest", "Dev", "Notebook environment", ports: "8888:8888"),

        item("TensorFlow", "tensorflow/tensorflow:latest", "AI", "ML runtime", warning: "Large image and CPU-only on typical Mac container runs; no native Metal acceleration."),
        item("PyTorch", "pytorch/pytorch:latest", "AI", "ML runtime", warning: "Large image and CPU-only on typical Mac container runs; no native Metal acceleration."),
        item("Ollama", "ollama/ollama:latest", "AI", "Local model server", ports: "11434:11434", warning: "Containerized Ollama usually cannot use native Apple Metal acceleration."),
        item("Open WebUI", "ghcr.io/open-webui/open-webui:main", "AI", "LLM web UI", ports: "8080:8080"),
        item("Qdrant", "qdrant/qdrant:latest", "AI", "Vector database", ports: "6333:6333\n6334:6334"),
        item("Chroma", "chromadb/chroma:latest", "AI", "Vector database", ports: "8000:8000"),
        item("Milvus", "milvusdb/milvus:latest", "AI", "Vector database", ports: "19530:19530\n9091:9091", warning: "Full Milvus is a multi-service, high-memory stack for local Mac use."),
        item("SQL Server", "mcr.microsoft.com/mssql/server:2022-latest", "Data", "Microsoft SQL Server", ports: "1433:1433", env: "ACCEPT_EULA=Y\nMSSQL_SA_PASSWORD=Passw0rd!Passw0rd!", platform: "linux/amd64", rosetta: true, warning: "Published primarily for amd64 Linux; Apple Silicon Macs need emulation and extra memory."),
        item("Keycloak", "quay.io/keycloak/keycloak:latest", "Auth", "Identity server", ports: "8080:8080", env: "KEYCLOAK_ADMIN=admin\nKEYCLOAK_ADMIN_PASSWORD=password", command: "start-dev"),
        item("Hasura", "hasura/graphql-engine:v2.43.0", "API", "GraphQL engine", ports: "8080:8080", warning: "Needs an external Postgres connection before it is useful.")
    ]

    private static func item(
        _ name: String,
        _ reference: String,
        _ category: String,
        _ summary: String,
        ports: String = "",
        env: String = "",
        command: String = "",
        platform: String = "",
        rosetta: Bool = false,
        warning: String? = nil
    ) -> PopularContainerImage {
        let effectiveCommand = command.isEmpty && category == "Base" ? "sleep infinity" : command
        return PopularContainerImage(
            name: name,
            reference: reference,
            category: category,
            summary: summary,
            defaultPorts: ports,
            defaultEnv: env,
            defaultCommand: effectiveCommand,
            preferredPlatform: platform,
            enableRosetta: rosetta,
            macWarning: warning
        )
    }
}
