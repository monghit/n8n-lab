#!/bin/bash
# ===========================================
# n8n Lab - Reset Script (CAUTION!)
# ===========================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_DIR"

# Colors
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m'

echo -e "${RED}========================================${NC}"
echo -e "${RED}       WARNING: DESTRUCTIVE ACTION      ${NC}"
echo -e "${RED}========================================${NC}"
echo ""
echo -e "${YELLOW}This will:${NC}"
echo "  - Stop all containers"
echo "  - Remove all containers"
echo "  - Delete ALL data in ./data directory"
echo "  - Delete all volumes"
echo ""
echo -e "${RED}ALL YOUR DATA WILL BE LOST!${NC}"
echo ""

read -p "Are you sure you want to continue? (type 'yes' to confirm): " confirm

if [ "$confirm" != "yes" ]; then
    echo "Aborted."
    exit 0
fi

echo ""
echo -e "${YELLOW}Stopping and removing containers...${NC}"
docker compose --profile tools --profile proxy --profile mail --profile testing --profile storage --profile databases --profile messaging --profile monitoring --profile worker down -v

echo -e "${YELLOW}Removing data directory...${NC}"
sudo rm -rf "$PROJECT_DIR/data"/*

echo -e "${YELLOW}Recreating data directories...${NC}"
mkdir -p "$PROJECT_DIR/data"/{n8n,postgres,redis,traefik,pgadmin,portainer,minio,mongodb,mysql,rabbitmq,prometheus,grafana}

echo ""
echo -e "${GREEN}Reset complete. Run ./scripts/start.sh to start fresh.${NC}"
