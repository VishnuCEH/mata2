#!/bin/bash
#==============================================================================
# PHASE 1 - RECONNAISSANCE
#
# Description: Comprehensive network reconnaissance of the target
# Actions:
#   - Full port scan (all 65535 ports)
#   - Service version detection
#   - OS detection
#   - NSE vulnerability scripts
#   - Output in multiple formats
#   - Parse and summarize findings
#==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

log_phase "1 - RECONNAISSANCE"

#------------------------------------------------------------------------------
# Quick Host Discovery
#------------------------------------------------------------------------------
log_info "Starting host discovery..."
if ! ping -c 3 "$TARGET_IP" &> /dev/null; then
    log_error "Target $TARGET_IP is not responding to ping"
    log_info "Attempting scan anyway (host may block ICMP)..."
fi

#------------------------------------------------------------------------------
# Fast Initial Scan (Top Ports)
#------------------------------------------------------------------------------
log_info "Running quick scan of top 1000 ports..."
nmap -T4 -F "$TARGET_IP" -oN "$RECON_DIR/nmap_quick.txt" 2>&1 | tee -a "$LOG_FILE"
log_success "Quick scan complete"

#------------------------------------------------------------------------------
# Full Port Scan
#------------------------------------------------------------------------------
log_info "Running comprehensive port scan (all 65535 ports)..."
log_info "This may take several minutes..."

nmap -p- -T4 --min-rate=1000 "$TARGET_IP" \
    -oN "$RECON_DIR/nmap_allports.txt" \
    -oG "$RECON_DIR/nmap_allports.gnmap" 2>&1 | tee -a "$LOG_FILE"

log_success "Full port scan complete"

#------------------------------------------------------------------------------
# Extract Open Ports
#------------------------------------------------------------------------------
log_info "Extracting open ports..."
OPEN_PORTS=$(grep -oP '\d+/open' "$RECON_DIR/nmap_allports.gnmap" | cut -d'/' -f1 | tr '\n' ',' | sed 's/,$//')
echo "Open ports: $OPEN_PORTS" | tee -a "$LOG_FILE"
echo "$OPEN_PORTS" > "$RECON_DIR/open_ports.txt"

#------------------------------------------------------------------------------
# Detailed Service/Version Scan
#------------------------------------------------------------------------------
log_info "Running detailed service detection on open ports..."
nmap -sV -sC -O -p"$OPEN_PORTS" "$TARGET_IP" \
    -oN "$RECON_DIR/nmap_services.txt" \
    -oX "$RECON_DIR/nmap_full.xml" \
    -oG "$RECON_DIR/nmap_services.gnmap" 2>&1 | tee -a "$LOG_FILE"

log_success "Service detection complete"

#------------------------------------------------------------------------------
# NSE Vulnerability Scripts
#------------------------------------------------------------------------------
log_info "Running NSE vulnerability scripts..."
nmap --script=vuln -p"$OPEN_PORTS" "$TARGET_IP" \
    -oN "$RECON_DIR/nmap_vuln.txt" 2>&1 | tee -a "$LOG_FILE"

log_success "Vulnerability scripts complete"

#------------------------------------------------------------------------------
# Additional NSE Scripts for Common Services
#------------------------------------------------------------------------------
log_info "Running service-specific NSE scripts..."

# Check for common services and run appropriate scripts
if echo "$OPEN_PORTS" | grep -q "21"; then
    log_info "FTP detected - running FTP scripts..."
    nmap --script=ftp-anon,ftp-bounce,ftp-libopie,ftp-proftpd-backdoor,ftp-vsftpd-backdoor,ftp-vuln-cve2010-4221 \
        -p 21 "$TARGET_IP" -oN "$RECON_DIR/nmap_ftp.txt" 2>&1 | tee -a "$LOG_FILE"
fi

if echo "$OPEN_PORTS" | grep -q "22"; then
    log_info "SSH detected - running SSH scripts..."
    nmap --script=ssh-hostkey,ssh-auth-methods,ssh2-enum-algos \
        -p 22 "$TARGET_IP" -oN "$RECON_DIR/nmap_ssh.txt" 2>&1 | tee -a "$LOG_FILE"
fi

if echo "$OPEN_PORTS" | grep -qE "80|8080|443"; then
    log_info "HTTP detected - running HTTP scripts..."
    nmap --script=http-title,http-headers,http-methods,http-enum,http-robots.txt,http-shellshock \
        -p 80,443,8080 "$TARGET_IP" -oN "$RECON_DIR/nmap_http.txt" 2>&1 | tee -a "$LOG_FILE"
fi

if echo "$OPEN_PORTS" | grep -qE "139|445"; then
    log_info "SMB detected - running SMB scripts..."
    nmap --script=smb-enum-shares,smb-enum-users,smb-os-discovery,smb-security-mode,smb-vuln-* \
        -p 139,445 "$TARGET_IP" -oN "$RECON_DIR/nmap_smb.txt" 2>&1 | tee -a "$LOG_FILE"
fi

if echo "$OPEN_PORTS" | grep -q "3306"; then
    log_info "MySQL detected - running MySQL scripts..."
    nmap --script=mysql-info,mysql-enum,mysql-empty-password,mysql-vuln-cve2012-2122 \
        -p 3306 "$TARGET_IP" -oN "$RECON_DIR/nmap_mysql.txt" 2>&1 | tee -a "$LOG_FILE"
fi

if echo "$OPEN_PORTS" | grep -q "5432"; then
    log_info "PostgreSQL detected - running PostgreSQL scripts..."
    nmap --script=pgsql-brute \
        -p 5432 "$TARGET_IP" -oN "$RECON_DIR/nmap_pgsql.txt" 2>&1 | tee -a "$LOG_FILE"
fi

if echo "$OPEN_PORTS" | grep -q "6667"; then
    log_info "IRC detected - running IRC scripts..."
    nmap --script=irc-info,irc-unrealircd-backdoor \
        -p 6667 "$TARGET_IP" -oN "$RECON_DIR/nmap_irc.txt" 2>&1 | tee -a "$LOG_FILE"
fi

log_success "Service-specific scripts complete"

#------------------------------------------------------------------------------
# Generate Summary Report
#------------------------------------------------------------------------------
log_info "Generating reconnaissance summary..."

cat > "$RECON_DIR/recon_summary.txt" << EOF
================================================================================
RECONNAISSANCE SUMMARY - $TARGET_IP ($TARGET_NAME)
Scan Date: $(date)
================================================================================

OPEN PORTS:
$(cat "$RECON_DIR/open_ports.txt")

--------------------------------------------------------------------------------
SERVICE DETAILS:
--------------------------------------------------------------------------------
$(grep -E "^[0-9]+/" "$RECON_DIR/nmap_services.txt" | head -50)

--------------------------------------------------------------------------------
OS DETECTION:
--------------------------------------------------------------------------------
$(grep -A 5 "OS details:" "$RECON_DIR/nmap_services.txt" 2>/dev/null || echo "OS detection inconclusive")

--------------------------------------------------------------------------------
POTENTIAL VULNERABILITIES (from NSE):
--------------------------------------------------------------------------------
$(grep -E "VULNERABLE|CVE-|EXPLOITABLE" "$RECON_DIR/nmap_vuln.txt" 2>/dev/null | head -30 || echo "Review nmap_vuln.txt for details")

================================================================================
FILES GENERATED:
================================================================================
- nmap_quick.txt      : Quick top-port scan
- nmap_allports.txt   : Full port scan results
- nmap_services.txt   : Service version detection
- nmap_full.xml       : XML format (for parsing)
- nmap_vuln.txt       : NSE vulnerability scan
- open_ports.txt      : List of open ports
- Service-specific scans in individual files

================================================================================
EOF

log_success "Reconnaissance summary saved to $RECON_DIR/recon_summary.txt"

#------------------------------------------------------------------------------
# Display Summary
#------------------------------------------------------------------------------
echo ""
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  RECONNAISSANCE SUMMARY${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""
echo -e "${WHITE}Target:${NC} $TARGET_IP"
echo -e "${WHITE}Open Ports:${NC} $OPEN_PORTS"
echo ""
echo -e "${WHITE}Quick Overview:${NC}"
grep -E "^[0-9]+/tcp" "$RECON_DIR/nmap_services.txt" | head -20
echo ""
echo -e "${GREEN}Full results in: $RECON_DIR${NC}"

log_audit "RECON COMPLETE - Found ports: $OPEN_PORTS"

exit 0
