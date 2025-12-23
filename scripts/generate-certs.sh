#!/bin/bash
# ===========================================
# n8n Lab - Generate Self-Signed Certificates
# ===========================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
CERTS_DIR="$PROJECT_DIR/config/traefik/certs"

mkdir -p "$CERTS_DIR"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}Generating self-signed certificates...${NC}"

# Generate private key
openssl genrsa -out "$CERTS_DIR/local.key" 2048

# Generate certificate
openssl req -new -x509 \
    -key "$CERTS_DIR/local.key" \
    -out "$CERTS_DIR/local.crt" \
    -days 365 \
    -subj "/C=ES/ST=Madrid/L=Madrid/O=n8n-lab/OU=Development/CN=localhost" \
    -addext "subjectAltName=DNS:localhost,DNS:*.localhost,DNS:n8n.local,DNS:*.n8n.local,IP:127.0.0.1"

echo -e "${GREEN}Certificates generated successfully!${NC}"
echo ""
echo "Files created:"
echo "  - $CERTS_DIR/local.key"
echo "  - $CERTS_DIR/local.crt"
