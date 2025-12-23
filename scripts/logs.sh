#!/bin/bash
# ============================================
# n8n Lab - Logs Script
# ============================================
# View container logs
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_DIR"

# Colors
CYAN='\033[0;36m'
NC='\033[0m'

SERVICE="${1:-n8n}"
LINES="${2:-100}"

print_usage() {
    echo ""
    echo -e "${CYAN}Usage:${NC} $0 [SERVICE] [LINES]"
    echo ""
    echo -e "${CYAN}Available services:${NC}"
    echo "  n8n, n8n-worker, postgres, redis, traefik"
    echo "  pgadmin, redis-commander, portainer"
    echo "  mailhog, webhook-tester, minio"
    echo "  mongodb, mysql, rabbitmq"
    echo "  prometheus, grafana"
    echo "  redis-exporter, postgres-exporter"
    echo ""
    echo -e "${CYAN}Examples:${NC}"
    echo "  $0              # Show last 100 lines of n8n logs"
    echo "  $0 postgres 50  # Show last 50 lines of postgres logs"
    echo "  $0 all          # Show logs from all services"
    echo ""
}

if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    print_usage
    exit 0
fi

if [ "$SERVICE" = "all" ]; then
    docker compose --profile tools --profile proxy --profile mail --profile testing --profile storage --profile databases --profile messaging --profile monitoring --profile worker logs -f --tail="$LINES"
else
    docker compose logs -f --tail="$LINES" "$SERVICE"
fi
