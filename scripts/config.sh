#!/bin/bash
#==============================================================================
# CONFIGURATION FILE - Metasploitable2 Penetration Testing Suite
# Target: Metasploitable2 Lab Environment
# Author: Authorized Penetration Tester
# Date: $(date +%Y-%m-%d)
#==============================================================================

# Target Configuration
export TARGET_IP="192.168.81.129"
export TARGET_NAME="Metasploitable2"

# Project Paths
export PROJECT_ROOT="$HOME/pentest-metasploitable2"
export RECON_DIR="$PROJECT_ROOT/recon"
export VULNS_DIR="$PROJECT_ROOT/vulns"
export EXPLOITS_DIR="$PROJECT_ROOT/exploits"
export REPORTS_DIR="$PROJECT_ROOT/reports"
export SCRIPTS_DIR="$PROJECT_ROOT/scripts"
export LOGS_DIR="$PROJECT_ROOT/logs"

# Timestamps
export TIMESTAMP=$(date +%Y%m%d_%H%M%S)
export DATE_HUMAN=$(date '+%Y-%m-%d %H:%M:%S')

# Logging Configuration
export LOG_FILE="$LOGS_DIR/pentest_${TIMESTAMP}.log"
export AUDIT_LOG="$LOGS_DIR/audit_${TIMESTAMP}.log"

# Color Codes for Output
export RED='\033[0;31m'
export GREEN='\033[0;32m'
export YELLOW='\033[1;33m'
export BLUE='\033[0;34m'
export PURPLE='\033[0;35m'
export CYAN='\033[0;36m'
export WHITE='\033[1;37m'
export NC='\033[0m' # No Color

# Logging Functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $(date '+%H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $(date '+%H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $(date '+%H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $(date '+%H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

log_phase() {
    echo -e "\n${PURPLE}========================================${NC}" | tee -a "$LOG_FILE"
    echo -e "${PURPLE}  PHASE: $1${NC}" | tee -a "$LOG_FILE"
    echo -e "${PURPLE}========================================${NC}\n" | tee -a "$LOG_FILE"
}

log_audit() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$AUDIT_LOG"
}

# Confirmation Prompt
confirm_action() {
    local prompt="$1"
    echo -e "${YELLOW}[CONFIRM]${NC} $prompt"
    read -p "Proceed? (yes/no): " response
    case "$response" in
        [Yy]|[Yy][Ee][Ss]) return 0 ;;
        *) return 1 ;;
    esac
}

# Banner
print_banner() {
    echo -e "${CYAN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     METASPLOITABLE2 PENETRATION TESTING AUTOMATION SUITE     ║"
    echo "║                    Authorized Testing Only                    ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo -e "Target: ${GREEN}$TARGET_IP${NC} ($TARGET_NAME)"
    echo -e "Started: ${GREEN}$DATE_HUMAN${NC}"
    echo ""
}

# Check if target is reachable
check_target() {
    log_info "Checking target connectivity..."
    if ping -c 1 -W 2 "$TARGET_IP" &> /dev/null; then
        log_success "Target $TARGET_IP is reachable"
        return 0
    else
        log_error "Target $TARGET_IP is not reachable"
        return 1
    fi
}
