#!/bin/bash
# ============================================
# n8n Lab - Configuration Validator
# ============================================
# Validates configuration before starting
# ============================================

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
echo "║    n8n Lab - Configuration Validator   ║"
echo "╚════════════════════════════════════════╝"
echo -e "${NC}"

ERRORS=0
WARNINGS=0

# ==========================================
# Check .env file
# ==========================================
echo -e "${CYAN}[1/6] Checking .env file...${NC}"

if [ ! -f .env ]; then
    echo -e "  ${RED}✗${NC} .env file not found"
    echo -e "    Run: ${CYAN}cp .env.example .env${NC}"
    ERRORS=$((ERRORS + 1))
else
    echo -e "  ${GREEN}✓${NC} .env file exists"

    # Load environment variables
    set -a
    source .env
    set +a

    # Check for CHANGE_ME values
    CHANGE_ME_COUNT=$(grep -c "CHANGE_ME" .env 2>/dev/null || echo "0")
    if [ "$CHANGE_ME_COUNT" -gt 0 ]; then
        echo -e "  ${RED}✗${NC} Found $CHANGE_ME_COUNT unconfigured values (CHANGE_ME)"
        echo -e "    Edit .env and replace all CHANGE_ME values"
        ERRORS=$((ERRORS + 1))
    else
        echo -e "  ${GREEN}✓${NC} All passwords configured"
    fi

    # Check encryption key
    if [ "$N8N_ENCRYPTION_KEY" = "CHANGE_ME_GENERATE_WITH_openssl_rand_hex_32" ] || [ -z "$N8N_ENCRYPTION_KEY" ]; then
        echo -e "  ${RED}✗${NC} N8N_ENCRYPTION_KEY not set"
        echo -e "    Generate with: ${CYAN}openssl rand -hex 32${NC}"
        ERRORS=$((ERRORS + 1))
    elif [ ${#N8N_ENCRYPTION_KEY} -lt 32 ]; then
        echo -e "  ${YELLOW}⚠${NC} N8N_ENCRYPTION_KEY seems too short (< 32 chars)"
        WARNINGS=$((WARNINGS + 1))
    else
        echo -e "  ${GREEN}✓${NC} N8N_ENCRYPTION_KEY configured"
    fi
fi

# ==========================================
# Check Docker
# ==========================================
echo ""
echo -e "${CYAN}[2/6] Checking Docker...${NC}"

if ! command -v docker &> /dev/null; then
    echo -e "  ${RED}✗${NC} Docker not found"
    ERRORS=$((ERRORS + 1))
else
    echo -e "  ${GREEN}✓${NC} Docker installed: $(docker --version | cut -d' ' -f3 | tr -d ',')"

    if ! docker info &> /dev/null; then
        echo -e "  ${RED}✗${NC} Docker daemon not running or permission denied"
        ERRORS=$((ERRORS + 1))
    else
        echo -e "  ${GREEN}✓${NC} Docker daemon running"
    fi
fi

if ! command -v docker compose &> /dev/null; then
    echo -e "  ${RED}✗${NC} Docker Compose not found"
    ERRORS=$((ERRORS + 1))
else
    echo -e "  ${GREEN}✓${NC} Docker Compose installed"
fi

# ==========================================
# Check ports
# ==========================================
echo ""
echo -e "${CYAN}[3/6] Checking port availability...${NC}"

check_port() {
    local port=$1
    local service=$2
    if command -v ss &> /dev/null; then
        if ss -tuln | grep -q ":$port "; then
            echo -e "  ${YELLOW}⚠${NC} Port $port ($service) is already in use"
            WARNINGS=$((WARNINGS + 1))
        fi
    elif command -v netstat &> /dev/null; then
        if netstat -tuln | grep -q ":$port "; then
            echo -e "  ${YELLOW}⚠${NC} Port $port ($service) is already in use"
            WARNINGS=$((WARNINGS + 1))
        fi
    fi
}

# Core ports
check_port "${N8N_PORT:-5678}" "n8n"
check_port "${POSTGRES_PORT:-5432}" "PostgreSQL"
check_port "${REDIS_PORT:-6379}" "Redis"

echo -e "  ${GREEN}✓${NC} Port check completed"

# ==========================================
# Check directory structure
# ==========================================
echo ""
echo -e "${CYAN}[4/6] Checking directory structure...${NC}"

DIRS_OK=true
for dir in config config/traefik config/prometheus config/grafana workflows backups; do
    if [ ! -d "$PROJECT_DIR/$dir" ]; then
        echo -e "  ${YELLOW}⚠${NC} Missing directory: $dir"
        mkdir -p "$PROJECT_DIR/$dir"
        echo -e "    Created: $dir"
        WARNINGS=$((WARNINGS + 1))
    fi
done

if [ "$DIRS_OK" = true ]; then
    echo -e "  ${GREEN}✓${NC} Directory structure OK"
fi

# ==========================================
# Check SSL certificates (if proxy enabled)
# ==========================================
echo ""
echo -e "${CYAN}[5/6] Checking SSL certificates...${NC}"

CERT_DIR="$PROJECT_DIR/config/traefik/certs"
if [ -f "$CERT_DIR/local.crt" ] && [ -f "$CERT_DIR/local.key" ]; then
    echo -e "  ${GREEN}✓${NC} SSL certificates found"

    # Check expiration
    if command -v openssl &> /dev/null; then
        EXPIRY=$(openssl x509 -enddate -noout -in "$CERT_DIR/local.crt" 2>/dev/null | cut -d= -f2)
        if [ -n "$EXPIRY" ]; then
            echo -e "  ${GREEN}✓${NC} Certificate expires: $EXPIRY"
        fi
    fi
else
    echo -e "  ${YELLOW}⚠${NC} SSL certificates not found"
    echo -e "    Run: ${CYAN}./scripts/generate-certs.sh${NC}"
    WARNINGS=$((WARNINGS + 1))
fi

# ==========================================
# Check disk space
# ==========================================
echo ""
echo -e "${CYAN}[6/6] Checking disk space...${NC}"

AVAILABLE=$(df -BG "$PROJECT_DIR" | tail -1 | awk '{print $4}' | tr -d 'G')
if [ "$AVAILABLE" -lt 5 ]; then
    echo -e "  ${RED}✗${NC} Low disk space: ${AVAILABLE}GB available"
    ERRORS=$((ERRORS + 1))
elif [ "$AVAILABLE" -lt 10 ]; then
    echo -e "  ${YELLOW}⚠${NC} Disk space warning: ${AVAILABLE}GB available"
    WARNINGS=$((WARNINGS + 1))
else
    echo -e "  ${GREEN}✓${NC} Disk space OK: ${AVAILABLE}GB available"
fi

# ==========================================
# Summary
# ==========================================
echo ""
echo "════════════════════════════════════════"
echo ""

if [ $ERRORS -eq 0 ] && [ $WARNINGS -eq 0 ]; then
    echo -e "${GREEN}╔════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║     All checks passed successfully!    ║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "You can now start n8n Lab with: ${CYAN}./scripts/start.sh${NC}"
elif [ $ERRORS -eq 0 ]; then
    echo -e "${YELLOW}╔════════════════════════════════════════╗${NC}"
    echo -e "${YELLOW}║  Validation passed with $WARNINGS warning(s)  ║${NC}"
    echo -e "${YELLOW}╚════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "You can start n8n Lab, but consider fixing the warnings."
    echo -e "Run: ${CYAN}./scripts/start.sh${NC}"
else
    echo -e "${RED}╔════════════════════════════════════════╗${NC}"
    echo -e "${RED}║     Validation failed: $ERRORS error(s)      ║${NC}"
    echo -e "${RED}╚════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "Please fix the errors before starting n8n Lab."
    exit 1
fi

echo ""
