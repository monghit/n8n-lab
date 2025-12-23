#!/bin/bash
# ============================================
# n8n Lab - Backup Script
# ============================================
# Creates comprehensive backups of all data
# ============================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="$PROJECT_DIR/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="n8n-lab-backup-${TIMESTAMP}"

cd "$PROJECT_DIR"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}"
echo "╔════════════════════════════════════════╗"
echo "║         n8n Lab - Backup               ║"
echo "╚════════════════════════════════════════╝"
echo -e "${NC}"

# Check if .env exists
if [ ! -f .env ]; then
    echo -e "${RED}[!] Error: .env file not found${NC}"
    exit 1
fi

# Load environment variables
set -a
source .env
set +a

# Create backup directory
mkdir -p "$BACKUP_DIR/$BACKUP_NAME"

# Check if PostgreSQL is running
if ! docker compose ps postgres --status running | grep -q "running"; then
    echo -e "${RED}[!] PostgreSQL is not running. Start services first.${NC}"
    exit 1
fi

echo -e "${BLUE}[*] Starting backup process...${NC}"
echo ""

# ==========================================
# PostgreSQL Backup
# ==========================================
echo -e "${GREEN}[1/5] Backing up PostgreSQL database...${NC}"
docker compose exec -T postgres pg_dump \
    -U "$POSTGRES_USER" \
    -d "$POSTGRES_DB" \
    --format=custom \
    --compress=9 \
    > "$BACKUP_DIR/$BACKUP_NAME/postgres.dump" 2>/dev/null

if [ $? -eq 0 ]; then
    echo -e "      ${GREEN}✓${NC} PostgreSQL backup completed"
else
    echo -e "      ${RED}✗${NC} PostgreSQL backup failed"
fi

# ==========================================
# Redis Backup (RDB snapshot)
# ==========================================
echo -e "${GREEN}[2/5] Backing up Redis data...${NC}"
if docker compose ps redis --status running | grep -q "running"; then
    # Trigger a BGSAVE
    docker compose exec -T redis redis-cli -a "$REDIS_PASSWORD" BGSAVE 2>/dev/null
    sleep 2
    # Copy the dump file
    docker compose cp redis:/data/dump.rdb "$BACKUP_DIR/$BACKUP_NAME/redis-dump.rdb" 2>/dev/null || true
    echo -e "      ${GREEN}✓${NC} Redis backup completed"
else
    echo -e "      ${YELLOW}⚠${NC} Redis not running, skipping"
fi

# ==========================================
# n8n Data Backup (from volume)
# ==========================================
echo -e "${GREEN}[3/5] Backing up n8n data...${NC}"
docker run --rm \
    -v n8n_lab_n8n_data:/source:ro \
    -v "$BACKUP_DIR/$BACKUP_NAME":/backup \
    alpine tar czf /backup/n8n-data.tar.gz -C /source . 2>/dev/null

if [ $? -eq 0 ]; then
    echo -e "      ${GREEN}✓${NC} n8n data backup completed"
else
    echo -e "      ${RED}✗${NC} n8n data backup failed"
fi

# ==========================================
# Workflows Backup
# ==========================================
echo -e "${GREEN}[4/5] Backing up exported workflows...${NC}"
if [ -d "$PROJECT_DIR/workflows" ] && [ "$(ls -A $PROJECT_DIR/workflows 2>/dev/null)" ]; then
    tar -czf "$BACKUP_DIR/$BACKUP_NAME/workflows.tar.gz" -C "$PROJECT_DIR" workflows
    echo -e "      ${GREEN}✓${NC} Workflows backup completed"
else
    echo -e "      ${YELLOW}⚠${NC} No exported workflows found"
fi

# ==========================================
# Configuration Backup
# ==========================================
echo -e "${GREEN}[5/5] Backing up configuration...${NC}"
tar -czf "$BACKUP_DIR/$BACKUP_NAME/config.tar.gz" \
    -C "$PROJECT_DIR" \
    --exclude='config/traefik/certs/*.key' \
    --exclude='config/traefik/certs/*.crt' \
    config .env.example 2>/dev/null

if [ $? -eq 0 ]; then
    echo -e "      ${GREEN}✓${NC} Configuration backup completed"
else
    echo -e "      ${YELLOW}⚠${NC} Configuration backup partial"
fi

# ==========================================
# Create final archive
# ==========================================
echo ""
echo -e "${BLUE}[*] Creating final archive...${NC}"
cd "$BACKUP_DIR"
tar -czf "${BACKUP_NAME}.tar.gz" "$BACKUP_NAME"
rm -rf "$BACKUP_NAME"

# Calculate size
BACKUP_SIZE=$(du -h "${BACKUP_NAME}.tar.gz" | cut -f1)

# ==========================================
# Cleanup old backups
# ==========================================
echo -e "${BLUE}[*] Cleaning up old backups (keeping last 7 days)...${NC}"
find "$BACKUP_DIR" -name "n8n-lab-backup-*.tar.gz" -type f -mtime +7 -delete 2>/dev/null
find "$BACKUP_DIR/postgres" -name "*.sql" -type f -mtime +7 -delete 2>/dev/null || true

# Count remaining backups
BACKUP_COUNT=$(find "$BACKUP_DIR" -name "n8n-lab-backup-*.tar.gz" -type f | wc -l)

echo ""
echo -e "${GREEN}╔════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║        Backup Complete                 ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════╝${NC}"
echo ""
echo -e "${BLUE}Backup Details:${NC}"
echo -e "  File:       ${CYAN}$BACKUP_DIR/${BACKUP_NAME}.tar.gz${NC}"
echo -e "  Size:       ${CYAN}${BACKUP_SIZE}${NC}"
echo -e "  Timestamp:  ${CYAN}${TIMESTAMP}${NC}"
echo -e "  Total:      ${CYAN}${BACKUP_COUNT} backup(s)${NC}"
echo ""
echo -e "${BLUE}To restore:${NC}"
echo -e "  ${CYAN}tar -xzf ${BACKUP_NAME}.tar.gz${NC}"
echo -e "  ${CYAN}docker compose exec -T postgres pg_restore -U n8n -d n8n < postgres.dump${NC}"
echo ""
