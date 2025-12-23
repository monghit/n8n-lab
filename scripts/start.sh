#!/bin/bash
# ============================================
# n8n Lab - Start Script
# ============================================
# Starts n8n Lab services with specified profiles
# ============================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_DIR"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# Banner
echo -e "${CYAN}"
echo "╔════════════════════════════════════════╗"
echo "║         n8n Lab - Start Services       ║"
echo "║              Version 2.0               ║"
echo "╚════════════════════════════════════════╝"
echo -e "${NC}"

# Check if .env exists
if [ ! -f .env ]; then
    echo -e "${YELLOW}[!] .env file not found. Creating from template...${NC}"
    cp .env.example .env
    echo -e "${RED}[!] IMPORTANT: Edit .env file and change all CHANGE_ME values!${NC}"
    echo -e "${YELLOW}    Run: ${CYAN}./scripts/validate.sh${YELLOW} to check configuration${NC}"
    echo ""
fi

# Load environment variables
set -a
source .env
set +a

# Parse arguments
PROFILES=""
ALL=false
DETACH="-d"

print_usage() {
    echo ""
    echo -e "${BLUE}Usage:${NC} $0 [OPTIONS]"
    echo ""
    echo -e "${BLUE}Options:${NC}"
    echo "  --all           Start all services"
    echo "  --tools         Include pgAdmin, Redis Commander, Portainer"
    echo "  --proxy         Include Traefik reverse proxy"
    echo "  --mail          Include Mailhog SMTP server"
    echo "  --testing       Include webhook tester"
    echo "  --storage       Include MinIO S3 storage"
    echo "  --databases     Include MongoDB and MySQL"
    echo "  --messaging     Include RabbitMQ"
    echo "  --monitoring    Include Prometheus, Grafana, and exporters"
    echo "  --worker        Include n8n worker (queue mode)"
    echo "  --foreground    Run in foreground (don't detach)"
    echo "  -h, --help      Show this help"
    echo ""
    echo -e "${BLUE}Examples:${NC}"
    echo "  $0                      # Start core services only"
    echo "  $0 --tools --mail       # Start with admin tools and mail"
    echo "  $0 --monitoring         # Start with monitoring stack"
    echo "  $0 --all                # Start all services"
    echo ""
}

while [[ $# -gt 0 ]]; do
    case $1 in
        --all)
            ALL=true
            shift
            ;;
        --tools)
            PROFILES="$PROFILES --profile tools"
            shift
            ;;
        --proxy)
            PROFILES="$PROFILES --profile proxy"
            shift
            ;;
        --mail)
            PROFILES="$PROFILES --profile mail"
            shift
            ;;
        --testing)
            PROFILES="$PROFILES --profile testing"
            shift
            ;;
        --storage)
            PROFILES="$PROFILES --profile storage"
            shift
            ;;
        --databases)
            PROFILES="$PROFILES --profile databases"
            shift
            ;;
        --messaging)
            PROFILES="$PROFILES --profile messaging"
            shift
            ;;
        --monitoring)
            PROFILES="$PROFILES --profile monitoring"
            shift
            ;;
        --worker)
            PROFILES="$PROFILES --profile worker"
            shift
            ;;
        --foreground)
            DETACH=""
            shift
            ;;
        -h|--help)
            print_usage
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            print_usage
            exit 1
            ;;
    esac
done

if [ "$ALL" = true ]; then
    PROFILES="--profile tools --profile proxy --profile mail --profile testing --profile storage --profile databases --profile messaging --profile monitoring --profile worker"
fi

# Start services
echo -e "${GREEN}[*] Starting core services (n8n, PostgreSQL, Redis)...${NC}"
echo ""

docker compose $PROFILES up $DETACH

if [ -n "$DETACH" ]; then
    echo ""
    echo -e "${GREEN}╔════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║      Services Started Successfully     ║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════╝${NC}"
    echo ""

    # Core services
    echo -e "${BLUE}Core Services:${NC}"
    echo -e "  n8n:              ${CYAN}http://localhost:${N8N_PORT:-5678}${NC}"

    # Tools
    if [[ "$PROFILES" == *"tools"* ]] || [ "$ALL" = true ]; then
        echo ""
        echo -e "${BLUE}Admin Tools:${NC}"
        echo -e "  pgAdmin:          ${CYAN}http://localhost:${PGADMIN_PORT:-5050}${NC}"
        echo -e "  Redis Commander:  ${CYAN}http://localhost:${REDIS_COMMANDER_PORT:-8081}${NC}"
        echo -e "  Portainer:        ${CYAN}https://localhost:${PORTAINER_PORT:-9443}${NC}"
    fi

    # Proxy
    if [[ "$PROFILES" == *"proxy"* ]] || [ "$ALL" = true ]; then
        echo ""
        echo -e "${BLUE}Reverse Proxy:${NC}"
        echo -e "  Traefik Dashboard: ${CYAN}http://localhost:${TRAEFIK_DASHBOARD_PORT:-8090}${NC}"
    fi

    # Mail
    if [[ "$PROFILES" == *"mail"* ]] || [ "$ALL" = true ]; then
        echo ""
        echo -e "${BLUE}Mail Testing:${NC}"
        echo -e "  Mailhog Web:      ${CYAN}http://localhost:${MAILHOG_WEB_PORT:-8025}${NC}"
        echo -e "  Mailhog SMTP:     ${CYAN}localhost:${MAILHOG_SMTP_PORT:-1025}${NC}"
    fi

    # Testing
    if [[ "$PROFILES" == *"testing"* ]] || [ "$ALL" = true ]; then
        echo ""
        echo -e "${BLUE}Testing Tools:${NC}"
        echo -e "  Webhook Tester:   ${CYAN}http://localhost:${WEBHOOK_TESTER_PORT:-8888}${NC}"
    fi

    # Storage
    if [[ "$PROFILES" == *"storage"* ]] || [ "$ALL" = true ]; then
        echo ""
        echo -e "${BLUE}Object Storage:${NC}"
        echo -e "  MinIO Console:    ${CYAN}http://localhost:${MINIO_CONSOLE_PORT:-9003}${NC}"
        echo -e "  MinIO API:        ${CYAN}http://localhost:${MINIO_API_PORT:-9002}${NC}"
    fi

    # Databases
    if [[ "$PROFILES" == *"databases"* ]] || [ "$ALL" = true ]; then
        echo ""
        echo -e "${BLUE}Additional Databases:${NC}"
        echo -e "  MongoDB:          ${CYAN}localhost:${MONGO_PORT:-27017}${NC}"
        echo -e "  MySQL:            ${CYAN}localhost:${MYSQL_PORT:-3306}${NC}"
    fi

    # Messaging
    if [[ "$PROFILES" == *"messaging"* ]] || [ "$ALL" = true ]; then
        echo ""
        echo -e "${BLUE}Message Broker:${NC}"
        echo -e "  RabbitMQ Mgmt:    ${CYAN}http://localhost:${RABBITMQ_MANAGEMENT_PORT:-15672}${NC}"
        echo -e "  RabbitMQ AMQP:    ${CYAN}localhost:${RABBITMQ_PORT:-5672}${NC}"
    fi

    # Monitoring
    if [[ "$PROFILES" == *"monitoring"* ]] || [ "$ALL" = true ]; then
        echo ""
        echo -e "${BLUE}Monitoring:${NC}"
        echo -e "  Prometheus:       ${CYAN}http://localhost:${PROMETHEUS_PORT:-9091}${NC}"
        echo -e "  Grafana:          ${CYAN}http://localhost:${GRAFANA_PORT:-3000}${NC}"
    fi

    echo ""
    echo -e "${YELLOW}Useful Commands:${NC}"
    echo -e "  Stop services:    ${CYAN}./scripts/stop.sh${NC}"
    echo -e "  View logs:        ${CYAN}./scripts/logs.sh [service]${NC}"
    echo -e "  Create backup:    ${CYAN}./scripts/backup.sh${NC}"
    echo -e "  Check status:     ${CYAN}docker compose ps${NC}"
    echo ""
fi
