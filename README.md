# n8n Lab

> Entorno de laboratorio Docker completo para n8n - Plataforma de automatización de flujos de trabajo

[![n8n](https://img.shields.io/badge/n8n-1.70.1-orange)](https://n8n.io)
[![Docker](https://img.shields.io/badge/Docker-Compose-blue)](https://docs.docker.com/compose/)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)

## Descripción

**n8n Lab** es un entorno de pruebas profesional basado en Docker que replica una infraestructura de producción para n8n. Incluye bases de datos, monitorización, herramientas de administración y servicios auxiliares para desarrollo y testing.

---

## Arquitectura

### Diagrama General de Infraestructura

```mermaid
flowchart TB
    subgraph Internet["Internet / Cliente"]
        User[("Usuario")]
        Webhook["Webhooks Externos"]
    end

    subgraph Proxy["Capa de Proxy"]
        Traefik["Traefik v3.2
        (Reverse Proxy)
        :80, :443, :8090"]
    end

    subgraph Core["Servicios Core"]
        n8n["n8n v1.70.1
        (Workflow Engine)
        :5678"]
        Worker["n8n Worker
        (Queue Mode)"]
    end

    subgraph Data["Capa de Datos"]
        PostgreSQL[("PostgreSQL 16
        Base de datos principal
        :5432")]
        Redis[("Redis 7
        Cache & Queue
        :6379")]
    end

    subgraph ExtDB["Bases de Datos Adicionales"]
        MongoDB[("MongoDB 7
        NoSQL
        :27017")]
        MySQL[("MySQL 8
        Relacional
        :3306")]
    end

    subgraph Storage["Almacenamiento"]
        MinIO["MinIO
        S3 Compatible
        :9002, :9003"]
    end

    subgraph Messaging["Mensajería"]
        RabbitMQ["RabbitMQ 3.13
        Message Broker
        :5672, :15672"]
    end

    subgraph Monitoring["Monitorización"]
        Prometheus["Prometheus
        Métricas
        :9091"]
        Grafana["Grafana
        Dashboards
        :3000"]
        RedisExp["Redis Exporter
        :9121"]
        PgExp["PostgreSQL Exporter
        :9187"]
    end

    subgraph Tools["Herramientas Admin"]
        pgAdmin["pgAdmin 4
        :5050"]
        RedisCmd["Redis Commander
        :8081"]
        Portainer["Portainer CE
        :9443"]
    end

    subgraph Testing["Testing"]
        Mailhog["Mailhog
        SMTP Testing
        :1025, :8025"]
        WebhookTest["Webhook Tester
        :8888"]
    end

    User --> Traefik
    Webhook --> Traefik
    Traefik --> n8n

    n8n --> PostgreSQL
    n8n --> Redis
    Worker --> PostgreSQL
    Worker --> Redis
    n8n -.-> MongoDB
    n8n -.-> MySQL
    n8n -.-> MinIO
    n8n -.-> RabbitMQ
    n8n -.-> Mailhog

    Prometheus --> n8n
    Prometheus --> RedisExp
    Prometheus --> PgExp
    Prometheus --> Traefik
    RedisExp --> Redis
    PgExp --> PostgreSQL
    Grafana --> Prometheus

    pgAdmin --> PostgreSQL
    RedisCmd --> Redis

    style Core fill:#ff6d00,stroke:#ff6d00,color:#fff
    style Data fill:#0277bd,stroke:#0277bd,color:#fff
    style Monitoring fill:#7b1fa2,stroke:#7b1fa2,color:#fff
    style Tools fill:#388e3c,stroke:#388e3c,color:#fff
```

### Flujo de Datos

```mermaid
sequenceDiagram
    participant U as Usuario/Webhook
    participant T as Traefik
    participant N as n8n
    participant P as PostgreSQL
    participant R as Redis
    participant W as n8n Worker

    U->>T: Request HTTP/HTTPS
    T->>T: SSL Termination
    T->>T: Rate Limiting
    T->>N: Forward Request

    N->>P: Guardar Workflow/Ejecución
    N->>R: Encolar Tarea (Queue Mode)

    R-->>W: Dequeue Tarea
    W->>P: Actualizar Estado
    W->>N: Notificar Completado

    N-->>T: Response
    T-->>U: Response
```

### Modo Queue - Arquitectura de Ejecución

```mermaid
flowchart LR
    subgraph Main["n8n Principal"]
        API["API Server"]
        UI["Web UI"]
        Scheduler["Scheduler"]
    end

    subgraph Queue["Cola de Trabajos"]
        Redis[("Redis
        Bull Queue")]
    end

    subgraph Workers["Workers"]
        W1["Worker 1"]
        W2["Worker 2"]
        W3["Worker N"]
    end

    subgraph DB["Persistencia"]
        PG[("PostgreSQL")]
    end

    API --> Redis
    Scheduler --> Redis
    Redis --> W1
    Redis --> W2
    Redis --> W3
    W1 --> PG
    W2 --> PG
    W3 --> PG
    Main --> PG

    style Queue fill:#d32f2f,stroke:#d32f2f,color:#fff
```

---

## Stack Tecnológico

### Servicios Core

| Servicio | Versión | Descripción | Puerto |
|----------|---------|-------------|--------|
| **n8n** | 1.70.1 | Plataforma de automatización | 5678 |
| **n8n Worker** | 1.70.1 | Worker para modo queue | - |
| **PostgreSQL** | 16.4-alpine | Base de datos principal | 5432 |
| **Redis** | 7.4-alpine | Cache y cola de trabajos | 6379 |

### Proxy y Red

| Servicio | Versión | Descripción | Puerto |
|----------|---------|-------------|--------|
| **Traefik** | v3.2.3 | Reverse proxy con SSL | 80, 443, 8090 |

### Herramientas de Administración

| Servicio | Versión | Descripción | Puerto |
|----------|---------|-------------|--------|
| **pgAdmin** | 8.13 | GUI para PostgreSQL | 5050 |
| **Redis Commander** | latest | GUI para Redis | 8081 |
| **Portainer** | 2.21.4 | Gestión de Docker | 9443 |

### Monitorización

| Servicio | Versión | Descripción | Puerto |
|----------|---------|-------------|--------|
| **Prometheus** | v2.55.1 | Recolección de métricas | 9091 |
| **Grafana** | 11.3.1 | Visualización de métricas | 3000 |
| **Redis Exporter** | v1.66.0 | Métricas de Redis | 9121 |
| **PostgreSQL Exporter** | v0.16.0 | Métricas de PostgreSQL | 9187 |

### Bases de Datos Adicionales

| Servicio | Versión | Descripción | Puerto |
|----------|---------|-------------|--------|
| **MongoDB** | 7.0.14 | Base de datos NoSQL | 27017 |
| **MySQL** | 8.0.40 | Base de datos relacional | 3306 |

### Almacenamiento y Mensajería

| Servicio | Versión | Descripción | Puerto |
|----------|---------|-------------|--------|
| **MinIO** | RELEASE.2024-11-07 | Almacenamiento S3 | 9002, 9003 |
| **RabbitMQ** | 3.13-management | Message broker | 5672, 15672 |

### Testing

| Servicio | Versión | Descripción | Puerto |
|----------|---------|-------------|--------|
| **Mailhog** | v1.0.1 | Servidor SMTP de pruebas | 1025, 8025 |
| **Webhook Tester** | 1.1.0 | Testing de webhooks | 8888 |

---

## Requisitos

- **Docker** >= 24.0
- **Docker Compose** >= 2.20
- **RAM** >= 4GB (8GB recomendado para stack completo)
- **Disco** >= 10GB libres
- **Puertos disponibles**: Ver tabla de servicios

---

## Instalación

### 1. Clonar el repositorio

```bash
git clone https://github.com/tu-usuario/n8n-lab.git
cd n8n-lab
```

### 2. Configurar variables de entorno

```bash
# Copiar plantilla de configuración
cp .env.example .env

# Generar clave de encriptación para n8n
echo "N8N_ENCRYPTION_KEY=$(openssl rand -hex 32)" >> .env

# Editar y cambiar todos los valores CHANGE_ME
nano .env
```

### 3. Validar configuración

```bash
./scripts/validate.sh
```

### 4. Generar certificados SSL (opcional)

```bash
./scripts/generate-certs.sh
```

### 5. Iniciar servicios

```bash
# Solo servicios core (n8n + PostgreSQL + Redis)
./scripts/start.sh

# Con herramientas de administración
./scripts/start.sh --tools

# Con monitorización
./scripts/start.sh --monitoring

# Stack completo
./scripts/start.sh --all
```

---

## Uso

### Perfiles de Docker Compose

```mermaid
flowchart TD
    Core["Core
    (siempre activo)"]

    subgraph Profiles["Perfiles Opcionales"]
        tools["--tools
        pgAdmin, Redis Commander,
        Portainer"]
        proxy["--proxy
        Traefik"]
        mail["--mail
        Mailhog"]
        testing["--testing
        Webhook Tester"]
        storage["--storage
        MinIO"]
        databases["--databases
        MongoDB, MySQL"]
        messaging["--messaging
        RabbitMQ"]
        monitoring["--monitoring
        Prometheus, Grafana,
        Exporters"]
        worker["--worker
        n8n Worker"]
    end

    Core --> Profiles

    style Core fill:#ff6d00,stroke:#ff6d00,color:#fff
```

### Comandos Principales

```bash
# Iniciar servicios
./scripts/start.sh [--opciones]

# Detener servicios
./scripts/stop.sh

# Ver logs
./scripts/logs.sh [servicio] [lineas]

# Crear backup
./scripts/backup.sh

# Validar configuración
./scripts/validate.sh

# Reset completo (DESTRUCTIVO)
./scripts/reset.sh
```

### Ejemplos de Uso

```bash
# Desarrollo básico
./scripts/start.sh --tools --mail

# Testing de integraciones
./scripts/start.sh --tools --databases --storage

# Entorno completo de pruebas
./scripts/start.sh --all

# Ver logs de n8n
./scripts/logs.sh n8n

# Ver logs de todos los servicios
./scripts/logs.sh all 50
```

---

## Estructura del Proyecto

```
n8n-lab/
├── docker-compose.yml          # Definición de servicios
├── .env.example                 # Plantilla de configuración
├── .env                         # Configuración (no versionado)
├── README.md                    # Esta documentación
│
├── scripts/                     # Scripts de utilidad
│   ├── start.sh                 # Iniciar servicios
│   ├── stop.sh                  # Detener servicios
│   ├── logs.sh                  # Ver logs
│   ├── backup.sh                # Crear backups
│   ├── reset.sh                 # Reset destructivo
│   ├── validate.sh              # Validar configuración
│   └── generate-certs.sh        # Generar certificados SSL
│
├── config/                      # Configuraciones
│   ├── traefik/
│   │   ├── dynamic/
│   │   │   ├── tls.yml          # Configuración TLS
│   │   │   └── middlewares.yml  # Middlewares (rate limit, headers)
│   │   └── certs/               # Certificados SSL
│   │
│   ├── prometheus/
│   │   ├── prometheus.yml       # Configuración de scraping
│   │   └── rules/
│   │       └── alerts.yml       # Reglas de alertas
│   │
│   ├── grafana/
│   │   ├── provisioning/
│   │   │   ├── datasources/     # Fuentes de datos
│   │   │   └── dashboards/      # Configuración de dashboards
│   │   └── dashboards/
│   │       └── n8n-lab-overview.json
│   │
│   ├── pgadmin/
│   │   └── servers.json         # Servidores pre-configurados
│   │
│   └── n8n/                     # Configuración adicional de n8n
│
├── workflows/                   # Workflows exportados
│
└── backups/                     # Directorio de backups
    └── postgres/                # Backups de PostgreSQL
```

---

## Monitorización

### Diagrama del Stack de Monitorización

```mermaid
flowchart LR
    subgraph Targets["Servicios Monitorizados"]
        n8n["n8n
        /metrics"]
        Redis["Redis
        via Exporter"]
        PG["PostgreSQL
        via Exporter"]
        Traefik["Traefik
        /metrics"]
    end

    subgraph Exporters["Exporters"]
        RE["Redis Exporter
        :9121"]
        PE["PostgreSQL Exporter
        :9187"]
    end

    subgraph Collection["Recolección"]
        Prometheus["Prometheus
        :9091"]
    end

    subgraph Visualization["Visualización"]
        Grafana["Grafana
        :3000"]
    end

    Redis --> RE
    PG --> PE

    n8n --> Prometheus
    RE --> Prometheus
    PE --> Prometheus
    Traefik --> Prometheus

    Prometheus --> Grafana

    style Prometheus fill:#e65100,stroke:#e65100,color:#fff
    style Grafana fill:#f57c00,stroke:#f57c00,color:#fff
```

### Métricas Disponibles

#### n8n
- `n8n_workflow_success_total` - Ejecuciones exitosas
- `n8n_workflow_failed_total` - Ejecuciones fallidas
- `n8n_workflow_execution_duration_seconds` - Duración de ejecución

#### Redis
- `redis_up` - Estado del servidor
- `redis_connected_clients` - Clientes conectados
- `redis_memory_used_bytes` - Uso de memoria
- `redis_blocked_clients` - Clientes bloqueados

#### PostgreSQL
- `pg_up` - Estado del servidor
- `pg_stat_activity_count` - Conexiones activas
- `pg_database_size_bytes` - Tamaño de base de datos

### Alertas Pre-configuradas

| Alerta | Condición | Severidad |
|--------|-----------|-----------|
| N8nDown | n8n no responde por 1 min | Critical |
| PostgresDown | PostgreSQL no disponible | Critical |
| RedisDown | Redis no disponible | Critical |
| HighMemoryUsage | Memoria > 80% | Warning |
| HighErrorRate | Errores HTTP > 5% | Warning |

### Dashboard de Grafana

El proyecto incluye un dashboard pre-configurado (`n8n-lab-overview.json`) con:

- Estado de servicios (UP/DOWN)
- Uso de memoria de n8n y Redis
- Ejecuciones de workflows (éxitos/fallos)
- Duración de ejecuciones (p50, p95)
- Uso de conexiones PostgreSQL
- Uso de memoria Redis
- Requests por segundo (Traefik)
- Tasa de errores HTTP

---

## Seguridad

### Diagrama de Seguridad

```mermaid
flowchart TB
    subgraph External["Zona Externa"]
        User["Usuario"]
    end

    subgraph DMZ["DMZ - Traefik"]
        TLS["TLS 1.2+
        Cifrado"]
        RL["Rate Limiting
        100 req/s"]
        Headers["Security Headers
        HSTS, XSS, CSP"]
    end

    subgraph Internal["Zona Interna"]
        subgraph Auth["Autenticación"]
            n8nAuth["n8n
            User Management"]
            BasicAuth["Basic Auth
            Admin Tools"]
        end

        subgraph Encryption["Encriptación"]
            EncKey["N8N_ENCRYPTION_KEY
            Credenciales cifradas"]
            DBPass["Contraseñas
            en .env"]
        end

        subgraph Network["Red Aislada"]
            DockerNet["n8n-network
            Bridge aislado
            172.28.0.0/16"]
        end
    end

    User --> TLS
    TLS --> RL
    RL --> Headers
    Headers --> Auth
    Auth --> Encryption
    Encryption --> Network

    style DMZ fill:#c62828,stroke:#c62828,color:#fff
    style Internal fill:#1565c0,stroke:#1565c0,color:#fff
```

### Características de Seguridad

1. **TLS/SSL**
   - Mínimo TLS 1.2
   - Cifrados fuertes (ECDHE, AES-GCM, ChaCha20)
   - Certificados auto-firmados incluidos

2. **Autenticación**
   - n8n: Sistema de usuarios integrado
   - Admin tools: Basic Auth configurable
   - Credenciales en variables de entorno

3. **Red**
   - Red Docker aislada (172.28.0.0/16)
   - Solo puertos necesarios expuestos
   - Comunicación interna sin exposición

4. **Headers de Seguridad**
   - HSTS habilitado
   - X-Frame-Options: SAMEORIGIN
   - X-Content-Type-Options: nosniff
   - XSS Protection habilitado

5. **Rate Limiting**
   - 100 requests/segundo promedio
   - Burst de 50 requests
   - Protección contra DDoS básica

6. **Límites de Recursos**
   - CPU y memoria limitados por contenedor
   - Prevención de resource exhaustion

---

## Backups

### Estrategia de Backup

```mermaid
flowchart LR
    subgraph Sources["Fuentes"]
        PG["PostgreSQL
        pg_dump"]
        Redis["Redis
        RDB Snapshot"]
        n8nData["n8n Data
        Volume"]
        WF["Workflows
        Exportados"]
        Config["Configuración"]
    end

    subgraph Process["Proceso"]
        Script["backup.sh"]
    end

    subgraph Output["Salida"]
        Archive["n8n-lab-backup-
        YYYYMMDD_HHMMSS.tar.gz"]
    end

    subgraph Retention["Retención"]
        Cleanup["Limpieza automática
        > 7 días"]
    end

    Sources --> Script
    Script --> Archive
    Archive --> Retention

    style Script fill:#4caf50,stroke:#4caf50,color:#fff
```

### Contenido del Backup

| Componente | Archivo | Descripción |
|------------|---------|-------------|
| PostgreSQL | `postgres.dump` | Dump comprimido formato custom |
| Redis | `redis-dump.rdb` | Snapshot RDB |
| n8n Data | `n8n-data.tar.gz` | Datos del volumen |
| Workflows | `workflows.tar.gz` | Workflows exportados |
| Config | `config.tar.gz` | Archivos de configuración |

### Restauración

```bash
# Extraer backup
tar -xzf n8n-lab-backup-YYYYMMDD_HHMMSS.tar.gz
cd n8n-lab-backup-YYYYMMDD_HHMMSS

# Restaurar PostgreSQL
docker compose exec -T postgres pg_restore \
    -U n8n -d n8n --clean --if-exists \
    < postgres.dump

# Restaurar datos de n8n (detener n8n primero)
docker compose stop n8n
docker run --rm \
    -v n8n_lab_n8n_data:/target \
    -v $(pwd):/backup \
    alpine tar xzf /backup/n8n-data.tar.gz -C /target
docker compose start n8n
```

---

## Configuración de Servicios

### n8n - Automatización

```yaml
# Configurar SMTP con Mailhog
SMTP Host: mailhog
SMTP Port: 1025
SSL: No
```

### MinIO - Almacenamiento S3

```yaml
# En nodo S3 de n8n
Endpoint: http://minio:9000
Access Key: minioadmin
Secret Key: (ver .env)
Region: us-east-1
Force Path Style: Yes
```

### Bases de Datos

#### PostgreSQL (principal)
```yaml
Host: postgres
Port: 5432
Database: n8n
User: n8n
Password: (ver .env)
```

#### MongoDB
```yaml
Host: mongodb
Port: 27017
User: admin
Password: (ver .env)
Auth Database: admin
```

#### MySQL
```yaml
Host: mysql
Port: 3306
Database: n8n_data
User: n8n
Password: (ver .env)
```

### RabbitMQ - Mensajería

```yaml
AMQP URL: amqp://admin:password@rabbitmq:5672
Management: http://localhost:15672
```

---

## Troubleshooting

### Problemas Comunes

#### n8n no inicia

```bash
# Verificar logs
./scripts/logs.sh n8n

# Verificar conexión a PostgreSQL
docker compose exec postgres pg_isready -U n8n

# Verificar conexión a Redis
docker compose exec redis redis-cli -a $REDIS_PASSWORD ping
```

#### Error de conexión a base de datos

```bash
# Verificar que PostgreSQL esté healthy
docker compose ps postgres

# Verificar credenciales en .env
grep POSTGRES .env

# Reiniciar PostgreSQL
docker compose restart postgres
```

#### Webhooks no funcionan

1. Verificar `WEBHOOK_URL` en `.env`
2. Si usas Traefik, verificar certificados SSL
3. Verificar que el puerto esté accesible

#### Métricas no aparecen en Grafana

```bash
# Verificar targets en Prometheus
curl http://localhost:9091/api/v1/targets

# Verificar exporters
docker compose ps redis-exporter postgres-exporter

# Reiniciar stack de monitorización
docker compose --profile monitoring restart
```

#### Permisos en volúmenes

```bash
# n8n corre como usuario 1000
sudo chown -R 1000:1000 data/n8n
```

### Logs Útiles

```bash
# n8n completo
./scripts/logs.sh n8n 500

# Solo errores de n8n
docker compose logs n8n 2>&1 | grep -i error

# PostgreSQL
./scripts/logs.sh postgres

# Traefik access logs
docker compose exec traefik cat /var/log/traefik/access.log
```

### Comandos de Diagnóstico

```bash
# Estado de todos los servicios
docker compose ps -a

# Uso de recursos
docker stats --no-stream

# Volúmenes
docker volume ls | grep n8n_lab

# Red
docker network inspect n8n-network

# Validar configuración
./scripts/validate.sh
```

---

## Configuración Avanzada

### Variables de Entorno Principales

```bash
# n8n
N8N_ENCRYPTION_KEY=          # REQUERIDO - Clave de encriptación
N8N_LOG_LEVEL=info           # debug, info, warn, error
N8N_MEMORY_LIMIT=2G          # Límite de memoria
N8N_CPU_LIMIT=2              # Límite de CPU

# PostgreSQL
POSTGRES_MEMORY_LIMIT=1G     # Límite de memoria
POSTGRES_CPU_LIMIT=1         # Límite de CPU

# Redis
REDIS_MAXMEMORY=256mb        # Memoria máxima
REDIS_MEMORY_LIMIT=512M      # Límite del contenedor

# Prometheus
PROMETHEUS_RETENTION=15d     # Retención de datos
PROMETHEUS_RETENTION_SIZE=5GB
```

### Escalado de Workers

```bash
# Escalar a 3 workers
docker compose --profile worker up -d --scale n8n-worker=3
```

### Personalizar Dashboards de Grafana

1. Crear dashboard en Grafana UI
2. Exportar JSON desde Settings > JSON Model
3. Guardar en `config/grafana/dashboards/`
4. Reiniciar Grafana

---

## Desarrollo y Contribución

### Añadir Nuevo Servicio

1. Añadir definición en `docker-compose.yml`
2. Crear perfil si es opcional (`profiles:`)
3. Actualizar `.env.example` con variables necesarias
4. Actualizar scripts si es necesario
5. Documentar en README

### Contribuir

1. Fork del repositorio
2. Crear rama feature (`git checkout -b feature/nueva-funcionalidad`)
3. Commit cambios (`git commit -am 'Añadir funcionalidad'`)
4. Push a la rama (`git push origin feature/nueva-funcionalidad`)
5. Crear Pull Request

---

## Licencia

Este proyecto está bajo la Licencia MIT. Ver [LICENSE](LICENSE) para más detalles.

---

## Referencias

- [n8n Documentation](https://docs.n8n.io/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Traefik Documentation](https://doc.traefik.io/traefik/)
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/)

---

**n8n Lab v2.0** - Entorno profesional para desarrollo y testing con n8n
