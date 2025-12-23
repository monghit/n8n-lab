#!/bin/bash
# ============================================
# n8n Lab - Stop Script
# ============================================
# Stops all n8n Lab services
# ============================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

cd "$PROJECT_DIR"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}"
echo "╔════════════════════════════════════════╗"
echo "║         n8n Lab - Stop Services        ║"
echo "╚════════════════════════════════════════╝"
echo -e "${NC}"

# Parse arguments
REMOVE_VOLUMES=false
REMOVE_ORPHANS=true

while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--volumes)
            REMOVE_VOLUMES=true
            shift
            ;;
        --keep-orphans)
            REMOVE_ORPHANS=false
            shift
            ;;
        -h|--help)
            echo ""
            echo -e "${CYAN}Usage:${NC} $0 [OPTIONS]"
            echo ""
            echo -e "${CYAN}Options:${NC}"
            echo "  -v, --volumes     Remove volumes (WARNING: deletes all data)"
            echo "  --keep-orphans    Don't remove orphan containers"
            echo "  -h, --help        Show this help"
            echo ""
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            exit 1
            ;;
    esac
done

echo -e "${YELLOW}[*] Stopping all services...${NC}"

# Build the command
CMD="docker compose --profile tools --profile proxy --profile mail --profile testing --profile storage --profile databases --profile messaging --profile monitoring --profile worker down"

if [ "$REMOVE_ORPHANS" = true ]; then
    CMD="$CMD --remove-orphans"
fi

if [ "$REMOVE_VOLUMES" = true ]; then
    echo -e "${RED}[!] WARNING: Removing volumes will delete all data!${NC}"
    read -p "Are you sure? (y/N): " confirm
    if [[ "$confirm" =~ ^[Yy]$ ]]; then
        CMD="$CMD -v"
    else
        echo -e "${YELLOW}[*] Keeping volumes...${NC}"
    fi
fi

eval $CMD

echo ""
echo -e "${GREEN}╔════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║      Services Stopped Successfully     ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════╝${NC}"
echo ""
echo -e "Run ${CYAN}./scripts/start.sh${NC} to start services again"
echo ""
