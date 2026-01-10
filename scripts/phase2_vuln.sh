#!/bin/bash
#==============================================================================
# PHASE 2 - VULNERABILITY ASSESSMENT
#
# Description: Analyze discovered services and identify vulnerabilities
# Actions:
#   - Parse reconnaissance results
#   - Identify vulnerable services
#   - Cross-reference with known Metasploitable2 vulnerabilities
#   - Generate prioritized vulnerability list
#==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

log_phase "2 - VULNERABILITY ASSESSMENT"

#------------------------------------------------------------------------------
# Verify Recon Data Exists
#------------------------------------------------------------------------------
if [[ ! -f "$RECON_DIR/nmap_services.txt" ]]; then
    log_error "Reconnaissance data not found. Run Phase 1 first."
    exit 1
fi

#------------------------------------------------------------------------------
# Known Metasploitable2 Vulnerabilities Database
#------------------------------------------------------------------------------
log_info "Loading known Metasploitable2 vulnerability database..."

cat > "$VULNS_DIR/known_vulns_db.txt" << 'EOF'
# Known Metasploitable2 Vulnerabilities Database
# Format: PORT|SERVICE|VULNERABILITY|CVE|SEVERITY|EXPLOIT_MODULE

21|vsftpd 2.3.4|Backdoor Command Execution|CVE-2011-2523|CRITICAL|exploit/unix/ftp/vsftpd_234_backdoor
22|OpenSSH|Weak SSH Keys (if applicable)|N/A|MEDIUM|auxiliary/scanner/ssh/ssh_login
23|telnet|Weak/Default Credentials|N/A|HIGH|auxiliary/scanner/telnet/telnet_login
25|Postfix smtpd|Open Relay (potential)|N/A|MEDIUM|auxiliary/scanner/smtp/smtp_relay
80|Apache httpd|Multiple Web Vulnerabilities|Various|HIGH|Various
111|rpcbind|RPC Service Enumeration|N/A|LOW|auxiliary/scanner/misc/sunrpc_portmapper
139|Samba smbd|Usermap Script RCE|CVE-2007-2447|CRITICAL|exploit/multi/samba/usermap_script
445|Samba smbd|Usermap Script RCE|CVE-2007-2447|CRITICAL|exploit/multi/samba/usermap_script
512|rexecd|R-Services (rexec)|N/A|HIGH|auxiliary/scanner/rservices/rexec_login
513|rlogind|R-Services (rlogin)|N/A|HIGH|auxiliary/scanner/rservices/rlogin_login
514|rshd|R-Services (rsh)|N/A|HIGH|exploit/unix/rservices/rsh_login
1099|java-rmi|Java RMI Registry|N/A|HIGH|exploit/multi/misc/java_rmi_server
1524|bindshell|Ingreslock Backdoor|N/A|CRITICAL|Direct netcat connection
2049|nfs|NFS Shares Accessible|N/A|HIGH|auxiliary/scanner/nfs/nfsmount
2121|ProFTPD|ProFTPD Default Install|N/A|MEDIUM|auxiliary/scanner/ftp/ftp_login
3306|MySQL|MySQL Weak Auth|N/A|HIGH|auxiliary/scanner/mysql/mysql_login
3632|distccd|DistCC Daemon RCE|CVE-2004-2687|CRITICAL|exploit/unix/misc/distcc_exec
5432|PostgreSQL|PostgreSQL Weak Auth|N/A|HIGH|auxiliary/scanner/postgres/postgres_login
5900|VNC|VNC Password Authentication|N/A|MEDIUM|auxiliary/scanner/vnc/vnc_login
6000|X11|X11 Open Access|N/A|HIGH|Direct X11 connection
6667|UnrealIRCd|Backdoor Command Execution|CVE-2010-2075|CRITICAL|exploit/unix/irc/unreal_ircd_3281_backdoor
8009|ajp13|Apache Tomcat AJP|N/A|MEDIUM|auxiliary/admin/http/tomcat_administration
8180|Apache Tomcat|Tomcat Manager Default Creds|N/A|HIGH|exploit/multi/http/tomcat_mgr_upload
EOF

log_success "Vulnerability database loaded"

#------------------------------------------------------------------------------
# Parse Nmap Results and Match Against Database
#------------------------------------------------------------------------------
log_info "Analyzing discovered services..."

# Create vulnerability analysis file
cat > "$VULNS_DIR/vulnerability_analysis.txt" << EOF
================================================================================
VULNERABILITY ANALYSIS REPORT - $TARGET_IP
Analysis Date: $(date)
================================================================================

EOF

# Initialize counters
CRITICAL_COUNT=0
HIGH_COUNT=0
MEDIUM_COUNT=0
LOW_COUNT=0

# Read services from nmap output and match against known vulns
declare -A FOUND_VULNS

while IFS= read -r line; do
    if [[ "$line" =~ ^([0-9]+)/tcp[[:space:]]+open[[:space:]]+(.+)$ ]]; then
        port="${BASH_REMATCH[1]}"
        service="${BASH_REMATCH[2]}"

        # Check against known vulnerabilities database
        while IFS='|' read -r db_port db_service db_vuln db_cve db_severity db_module; do
            [[ "$db_port" =~ ^# ]] && continue
            [[ -z "$db_port" ]] && continue

            if [[ "$port" == "$db_port" ]]; then
                FOUND_VULNS["$port"]="$db_service|$db_vuln|$db_cve|$db_severity|$db_module"

                case "$db_severity" in
                    CRITICAL) ((CRITICAL_COUNT++)) ;;
                    HIGH) ((HIGH_COUNT++)) ;;
                    MEDIUM) ((MEDIUM_COUNT++)) ;;
                    LOW) ((LOW_COUNT++)) ;;
                esac
            fi
        done < "$VULNS_DIR/known_vulns_db.txt"
    fi
done < "$RECON_DIR/nmap_services.txt"

#------------------------------------------------------------------------------
# Generate Prioritized Vulnerability List
#------------------------------------------------------------------------------
log_info "Generating prioritized vulnerability list..."

# CRITICAL Vulnerabilities
cat >> "$VULNS_DIR/vulnerability_analysis.txt" << EOF

[CRITICAL SEVERITY] - Immediate Exploitation Possible
--------------------------------------------------------------------------------
EOF

for port in "${!FOUND_VULNS[@]}"; do
    IFS='|' read -r service vuln cve severity module <<< "${FOUND_VULNS[$port]}"
    if [[ "$severity" == "CRITICAL" ]]; then
        cat >> "$VULNS_DIR/vulnerability_analysis.txt" << EOF
Port: $port
Service: $service
Vulnerability: $vuln
CVE: $cve
Metasploit Module: $module

EOF
    fi
done

# HIGH Vulnerabilities
cat >> "$VULNS_DIR/vulnerability_analysis.txt" << EOF

[HIGH SEVERITY] - Likely Exploitable
--------------------------------------------------------------------------------
EOF

for port in "${!FOUND_VULNS[@]}"; do
    IFS='|' read -r service vuln cve severity module <<< "${FOUND_VULNS[$port]}"
    if [[ "$severity" == "HIGH" ]]; then
        cat >> "$VULNS_DIR/vulnerability_analysis.txt" << EOF
Port: $port
Service: $service
Vulnerability: $vuln
CVE: $cve
Metasploit Module: $module

EOF
    fi
done

# MEDIUM Vulnerabilities
cat >> "$VULNS_DIR/vulnerability_analysis.txt" << EOF

[MEDIUM SEVERITY] - Potential Risk
--------------------------------------------------------------------------------
EOF

for port in "${!FOUND_VULNS[@]}"; do
    IFS='|' read -r service vuln cve severity module <<< "${FOUND_VULNS[$port]}"
    if [[ "$severity" == "MEDIUM" ]]; then
        cat >> "$VULNS_DIR/vulnerability_analysis.txt" << EOF
Port: $port
Service: $service
Vulnerability: $vuln
CVE: $cve
Metasploit Module: $module

EOF
    fi
done

#------------------------------------------------------------------------------
# Additional Vulnerability Scanning
#------------------------------------------------------------------------------
log_info "Running additional vulnerability checks..."

# Check for anonymous FTP
if grep -q "21/tcp" "$RECON_DIR/nmap_services.txt"; then
    log_info "Checking for anonymous FTP access..."
    echo "" >> "$VULNS_DIR/vulnerability_analysis.txt"
    echo "[FTP Anonymous Access Check]" >> "$VULNS_DIR/vulnerability_analysis.txt"
    timeout 10 ftp -n "$TARGET_IP" 21 << 'FTPEOF' 2>&1 | tee -a "$VULNS_DIR/vulnerability_analysis.txt"
user anonymous anonymous@test.com
ls
quit
FTPEOF
fi

# Check for SMB null session
if grep -qE "139/tcp|445/tcp" "$RECON_DIR/nmap_services.txt"; then
    log_info "Checking for SMB null session..."
    echo "" >> "$VULNS_DIR/vulnerability_analysis.txt"
    echo "[SMB Null Session Check]" >> "$VULNS_DIR/vulnerability_analysis.txt"
    if command -v smbclient &> /dev/null; then
        smbclient -N -L "//$TARGET_IP" 2>&1 | head -30 >> "$VULNS_DIR/vulnerability_analysis.txt"
    fi
fi

#------------------------------------------------------------------------------
# Generate Summary
#------------------------------------------------------------------------------
cat > "$VULNS_DIR/vulnerability_summary.txt" << EOF
================================================================================
VULNERABILITY SUMMARY - $TARGET_IP
Generated: $(date)
================================================================================

SEVERITY COUNTS:
----------------
CRITICAL: $CRITICAL_COUNT
HIGH:     $HIGH_COUNT
MEDIUM:   $MEDIUM_COUNT
LOW:      $LOW_COUNT
TOTAL:    $((CRITICAL_COUNT + HIGH_COUNT + MEDIUM_COUNT + LOW_COUNT))

================================================================================
TOP PRIORITY TARGETS (Recommended Exploitation Order):
================================================================================

EOF

# Priority order for exploitation
priority=1
for port in "${!FOUND_VULNS[@]}"; do
    IFS='|' read -r service vuln cve severity module <<< "${FOUND_VULNS[$port]}"
    if [[ "$severity" == "CRITICAL" ]]; then
        echo "$priority. Port $port - $service - $vuln" >> "$VULNS_DIR/vulnerability_summary.txt"
        echo "   Module: $module" >> "$VULNS_DIR/vulnerability_summary.txt"
        echo "" >> "$VULNS_DIR/vulnerability_summary.txt"
        ((priority++))
    fi
done

for port in "${!FOUND_VULNS[@]}"; do
    IFS='|' read -r service vuln cve severity module <<< "${FOUND_VULNS[$port]}"
    if [[ "$severity" == "HIGH" ]]; then
        echo "$priority. Port $port - $service - $vuln" >> "$VULNS_DIR/vulnerability_summary.txt"
        echo "   Module: $module" >> "$VULNS_DIR/vulnerability_summary.txt"
        echo "" >> "$VULNS_DIR/vulnerability_summary.txt"
        ((priority++))
    fi
done

log_success "Vulnerability analysis complete"

#------------------------------------------------------------------------------
# Display Summary
#------------------------------------------------------------------------------
echo ""
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  VULNERABILITY SUMMARY${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""
echo -e "${RED}CRITICAL: $CRITICAL_COUNT${NC}"
echo -e "${YELLOW}HIGH:     $HIGH_COUNT${NC}"
echo -e "${BLUE}MEDIUM:   $MEDIUM_COUNT${NC}"
echo -e "${WHITE}LOW:      $LOW_COUNT${NC}"
echo ""
echo -e "${GREEN}Full analysis in: $VULNS_DIR${NC}"
echo ""
cat "$VULNS_DIR/vulnerability_summary.txt"

log_audit "VULN ASSESSMENT COMPLETE - Critical: $CRITICAL_COUNT, High: $HIGH_COUNT, Medium: $MEDIUM_COUNT"

exit 0
