#!/bin/bash
#==============================================================================
# PHASE 5 - REPORT GENERATION
#
# Description: Generate comprehensive penetration testing reports
# Outputs:
#   - Executive Summary
#   - Technical Findings
#   - Remediation Recommendations
#   - Multiple formats (MD, HTML, PDF if available)
#==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

log_phase "5 - REPORT GENERATION"

REPORT_TIMESTAMP=$(date +%Y%m%d_%H%M%S)
REPORT_DATE=$(date '+%B %d, %Y')

#------------------------------------------------------------------------------
# Gather Data from Previous Phases
#------------------------------------------------------------------------------
log_info "Gathering data from previous phases..."

# Count open ports
if [[ -f "$RECON_DIR/open_ports.txt" ]]; then
    OPEN_PORTS=$(cat "$RECON_DIR/open_ports.txt")
    PORT_COUNT=$(echo "$OPEN_PORTS" | tr ',' '\n' | wc -l)
else
    OPEN_PORTS="Data not available"
    PORT_COUNT=0
fi

# Count vulnerabilities
CRITICAL_COUNT=0
HIGH_COUNT=0
MEDIUM_COUNT=0

if [[ -f "$VULNS_DIR/vulnerability_summary.txt" ]]; then
    CRITICAL_COUNT=$(grep -c "CRITICAL" "$VULNS_DIR/known_vulns_db.txt" 2>/dev/null || echo 0)
    HIGH_COUNT=$(grep -c "HIGH" "$VULNS_DIR/known_vulns_db.txt" 2>/dev/null || echo 0)
    MEDIUM_COUNT=$(grep -c "MEDIUM" "$VULNS_DIR/known_vulns_db.txt" 2>/dev/null || echo 0)
fi

# Get exploitation results
EXPLOIT_SUCCESS=0
EXPLOIT_FAILED=0
if [[ -f "$EXPLOITS_DIR/logs/exploitation_summary.txt" ]]; then
    EXPLOIT_SUCCESS=$(grep -c "SUCCESS" "$EXPLOITS_DIR/logs/exploitation_summary.txt" 2>/dev/null || echo 0)
    EXPLOIT_FAILED=$(grep -c "FAILED" "$EXPLOITS_DIR/logs/exploitation_summary.txt" 2>/dev/null || echo 0)
fi

#------------------------------------------------------------------------------
# Generate Markdown Report
#------------------------------------------------------------------------------
log_info "Generating Markdown report..."

cat > "$REPORTS_DIR/pentest_report_${REPORT_TIMESTAMP}.md" << EOF
# Penetration Test Report

## Metasploitable2 Security Assessment

---

**Target System:** $TARGET_IP (Metasploitable2)
**Assessment Date:** $REPORT_DATE
**Report Generated:** $(date)
**Classification:** CONFIDENTIAL - Authorized Personnel Only

---

## Executive Summary

This report presents the findings of a penetration test conducted against the Metasploitable2 system located at $TARGET_IP. The assessment was performed in an isolated lab environment for educational and training purposes.

### Key Findings

| Metric | Count |
|--------|-------|
| Open Ports Discovered | $PORT_COUNT |
| Critical Vulnerabilities | $CRITICAL_COUNT |
| High Severity Vulnerabilities | $HIGH_COUNT |
| Medium Severity Vulnerabilities | $MEDIUM_COUNT |
| Successful Exploits | $EXPLOIT_SUCCESS |

### Overall Risk Rating: **CRITICAL**

The target system contains multiple critical vulnerabilities that allow for immediate remote code execution without authentication. The system should be considered fully compromised.

---

## Scope

### In Scope
- IP Address: $TARGET_IP
- All TCP/UDP ports
- All running services
- Vulnerability assessment
- Exploitation attempts (authorized)

### Out of Scope
- Denial of Service attacks
- Physical security testing
- Social engineering

---

## Methodology

The assessment followed a structured approach:

1. **Reconnaissance** - Network scanning and service enumeration
2. **Vulnerability Assessment** - Identification of security weaknesses
3. **Exploitation** - Controlled exploitation of vulnerabilities
4. **Post-Exploitation** - System enumeration after access
5. **Reporting** - Documentation of findings

---

## Technical Findings

### Discovered Services

\`\`\`
$OPEN_PORTS
\`\`\`

### Critical Vulnerabilities

#### 1. vsftpd 2.3.4 Backdoor (CVE-2011-2523)
- **Port:** 21/tcp
- **Severity:** CRITICAL
- **Description:** The vsftpd 2.3.4 source code was compromised to include a backdoor. Sending a username containing ":)" triggers a shell listener on port 6200.
- **Impact:** Remote unauthenticated root access
- **Remediation:** Upgrade to vsftpd 3.0.0 or later

#### 2. Samba usermap_script (CVE-2007-2447)
- **Port:** 139/tcp, 445/tcp
- **Severity:** CRITICAL
- **Description:** Samba versions 3.0.20 through 3.0.25rc3 allow remote command execution through the username field when the "username map script" option is enabled.
- **Impact:** Remote unauthenticated root access
- **Remediation:** Upgrade Samba to version 3.0.25 or later

#### 3. UnrealIRCd Backdoor (CVE-2010-2075)
- **Port:** 6667/tcp
- **Severity:** CRITICAL
- **Description:** The UnrealIRCd 3.2.8.1 source archive was compromised to include a backdoor triggered by sending "AB" prefix.
- **Impact:** Remote unauthenticated root access
- **Remediation:** Replace with verified UnrealIRCd package

#### 4. DistCC Daemon (CVE-2004-2687)
- **Port:** 3632/tcp
- **Severity:** CRITICAL
- **Description:** The DistCC daemon allows command execution without authentication.
- **Impact:** Remote command execution as daemon user
- **Remediation:** Implement access controls or disable service

#### 5. Ingreslock Backdoor
- **Port:** 1524/tcp
- **Severity:** CRITICAL
- **Description:** A root shell is bound to port 1524.
- **Impact:** Immediate remote root access
- **Remediation:** Remove the ingreslock service and close port

### High Severity Vulnerabilities

#### 6. Apache Tomcat Manager Default Credentials
- **Port:** 8180/tcp
- **Severity:** HIGH
- **Description:** Tomcat Manager is accessible with default credentials (tomcat/tomcat), allowing WAR file deployment.
- **Impact:** Remote code execution via WAR upload
- **Remediation:** Change default credentials, restrict manager access

#### 7. Java RMI Registry
- **Port:** 1099/tcp
- **Severity:** HIGH
- **Description:** Insecure Java RMI configuration allows remote code execution.
- **Impact:** Remote code execution
- **Remediation:** Implement proper authentication and access controls

#### 8. Weak Database Credentials
- **Ports:** 3306/tcp (MySQL), 5432/tcp (PostgreSQL)
- **Severity:** HIGH
- **Description:** Databases are accessible with weak/default credentials.
- **Impact:** Data breach, potential privilege escalation
- **Remediation:** Implement strong passwords, restrict network access

#### 9. R-Services Enabled
- **Ports:** 512/tcp, 513/tcp, 514/tcp
- **Severity:** HIGH
- **Description:** Legacy R-services (rexec, rlogin, rsh) are enabled with weak trust relationships.
- **Impact:** Remote command execution
- **Remediation:** Disable R-services, use SSH instead

#### 10. NFS Shares Accessible
- **Port:** 2049/tcp
- **Severity:** HIGH
- **Description:** NFS shares may be mountable without authentication.
- **Impact:** File system access
- **Remediation:** Implement proper NFS access controls

### Medium Severity Vulnerabilities

#### 11. VNC Weak Password
- **Port:** 5900/tcp
- **Severity:** MEDIUM
- **Description:** VNC is protected with a weak password.
- **Impact:** Unauthorized desktop access
- **Remediation:** Implement strong VNC password or use SSH tunneling

---

## Exploitation Summary

$(if [[ -f "$EXPLOITS_DIR/logs/exploitation_summary.txt" ]]; then
    cat "$EXPLOITS_DIR/logs/exploitation_summary.txt"
else
    echo "No exploitation was performed or results are not available."
fi)

---

## Remediation Recommendations

### Immediate Actions (Critical)

1. **Disable or upgrade vsftpd** - Replace version 2.3.4 with current stable release
2. **Update Samba** - Upgrade to version 3.6 or later
3. **Remove UnrealIRCd** - Replace with verified package or remove if not needed
4. **Disable DistCC** - Remove or implement proper access controls
5. **Close port 1524** - Remove the ingreslock backdoor service

### Short-term Actions (High)

6. **Secure Tomcat** - Change default credentials, restrict manager access by IP
7. **Harden databases** - Implement strong authentication, network restrictions
8. **Disable R-services** - Replace with SSH for remote access
9. **Secure NFS** - Implement proper export restrictions

### Medium-term Actions

10. **Implement network segmentation** - Isolate vulnerable services
11. **Deploy intrusion detection** - Monitor for exploitation attempts
12. **Regular patching** - Implement patch management process
13. **Security hardening** - Apply CIS benchmarks

---

## Appendices

### Appendix A: Tools Used

- Nmap - Network scanning and enumeration
- Metasploit Framework - Exploitation
- Netcat - Manual verification
- Custom scripts - Automation

### Appendix B: References

- [CVE-2011-2523 - vsftpd Backdoor](https://nvd.nist.gov/vuln/detail/CVE-2011-2523)
- [CVE-2007-2447 - Samba Command Execution](https://nvd.nist.gov/vuln/detail/CVE-2007-2447)
- [CVE-2010-2075 - UnrealIRCd Backdoor](https://nvd.nist.gov/vuln/detail/CVE-2010-2075)
- [CVE-2004-2687 - DistCC Vulnerability](https://nvd.nist.gov/vuln/detail/CVE-2004-2687)

### Appendix C: Detailed Scan Results

Full scan results are available in:
- \`$RECON_DIR/\`
- \`$VULNS_DIR/\`
- \`$EXPLOITS_DIR/\`

---

## Disclaimer

This penetration test was conducted in an authorized lab environment for educational purposes. The Metasploitable2 virtual machine is intentionally vulnerable and designed for security training. The techniques and findings in this report should only be applied in authorized testing scenarios.

---

*Report generated by Metasploitable2 Pentest Automation Suite*
EOF

log_success "Markdown report generated"

#------------------------------------------------------------------------------
# Generate HTML Report
#------------------------------------------------------------------------------
log_info "Generating HTML report..."

cat > "$REPORTS_DIR/pentest_report_${REPORT_TIMESTAMP}.html" << 'HTMLEOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Penetration Test Report - Metasploitable2</title>
    <style>
        :root {
            --critical: #dc3545;
            --high: #fd7e14;
            --medium: #ffc107;
            --low: #28a745;
            --info: #17a2b8;
        }
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            line-height: 1.6;
            color: #333;
            max-width: 1200px;
            margin: 0 auto;
            padding: 20px;
            background: #f5f5f5;
        }
        .container {
            background: white;
            padding: 40px;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
        h1 {
            color: #2c3e50;
            border-bottom: 3px solid var(--critical);
            padding-bottom: 10px;
        }
        h2 {
            color: #34495e;
            margin-top: 30px;
            border-left: 4px solid var(--info);
            padding-left: 15px;
        }
        h3 {
            color: #7f8c8d;
        }
        .header {
            text-align: center;
            margin-bottom: 40px;
        }
        .header img {
            max-width: 150px;
        }
        .classification {
            background: var(--critical);
            color: white;
            padding: 10px 20px;
            text-align: center;
            font-weight: bold;
            margin-bottom: 20px;
        }
        .summary-cards {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 20px;
            margin: 30px 0;
        }
        .card {
            padding: 20px;
            border-radius: 8px;
            text-align: center;
            color: white;
        }
        .card.critical { background: var(--critical); }
        .card.high { background: var(--high); }
        .card.medium { background: var(--medium); color: #333; }
        .card.low { background: var(--low); }
        .card.info { background: var(--info); }
        .card h3 {
            margin: 0;
            font-size: 2.5em;
            color: inherit;
        }
        .card p {
            margin: 5px 0 0 0;
            opacity: 0.9;
        }
        table {
            width: 100%;
            border-collapse: collapse;
            margin: 20px 0;
        }
        th, td {
            padding: 12px 15px;
            text-align: left;
            border-bottom: 1px solid #ddd;
        }
        th {
            background: #34495e;
            color: white;
        }
        tr:hover {
            background: #f5f5f5;
        }
        .severity {
            padding: 5px 10px;
            border-radius: 4px;
            color: white;
            font-weight: bold;
            font-size: 0.85em;
        }
        .severity.critical { background: var(--critical); }
        .severity.high { background: var(--high); }
        .severity.medium { background: var(--medium); color: #333; }
        .finding {
            background: #f8f9fa;
            border-left: 4px solid var(--critical);
            padding: 20px;
            margin: 20px 0;
            border-radius: 0 8px 8px 0;
        }
        .finding.high { border-left-color: var(--high); }
        .finding.medium { border-left-color: var(--medium); }
        .finding h4 {
            margin-top: 0;
            color: #2c3e50;
        }
        .remediation {
            background: #e8f5e9;
            padding: 15px;
            border-radius: 4px;
            margin-top: 10px;
        }
        code {
            background: #e9ecef;
            padding: 2px 6px;
            border-radius: 3px;
            font-family: 'Courier New', monospace;
        }
        pre {
            background: #2c3e50;
            color: #ecf0f1;
            padding: 20px;
            border-radius: 8px;
            overflow-x: auto;
        }
        .dashboard {
            display: grid;
            grid-template-columns: 2fr 1fr;
            gap: 30px;
            margin: 30px 0;
        }
        .chart-container {
            background: #f8f9fa;
            padding: 20px;
            border-radius: 8px;
        }
        .bar-chart {
            display: flex;
            flex-direction: column;
            gap: 10px;
        }
        .bar-row {
            display: flex;
            align-items: center;
        }
        .bar-label {
            width: 100px;
            font-weight: bold;
        }
        .bar {
            height: 30px;
            border-radius: 4px;
            display: flex;
            align-items: center;
            padding-left: 10px;
            color: white;
            font-weight: bold;
        }
        footer {
            text-align: center;
            margin-top: 40px;
            padding-top: 20px;
            border-top: 1px solid #ddd;
            color: #7f8c8d;
        }
        @media print {
            body { background: white; }
            .container { box-shadow: none; }
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="classification">CONFIDENTIAL - AUTHORIZED PERSONNEL ONLY</div>

        <div class="header">
            <h1>Penetration Test Report</h1>
            <h2>Metasploitable2 Security Assessment</h2>
HTMLEOF

cat >> "$REPORTS_DIR/pentest_report_${REPORT_TIMESTAMP}.html" << EOF
            <p><strong>Target:</strong> $TARGET_IP | <strong>Date:</strong> $REPORT_DATE</p>
        </div>

        <h2>Executive Summary</h2>
        <p>This report presents the findings of a penetration test conducted against the Metasploitable2 system. The assessment revealed <strong>multiple critical vulnerabilities</strong> that allow for immediate remote code execution.</p>

        <div class="summary-cards">
            <div class="card critical">
                <h3>$CRITICAL_COUNT</h3>
                <p>Critical</p>
            </div>
            <div class="card high">
                <h3>$HIGH_COUNT</h3>
                <p>High</p>
            </div>
            <div class="card medium">
                <h3>$MEDIUM_COUNT</h3>
                <p>Medium</p>
            </div>
            <div class="card info">
                <h3>$PORT_COUNT</h3>
                <p>Open Ports</p>
            </div>
        </div>

        <h2>Risk Dashboard</h2>
        <div class="chart-container">
            <div class="bar-chart">
                <div class="bar-row">
                    <span class="bar-label">Critical</span>
                    <div class="bar" style="width: ${CRITICAL_COUNT}00px; max-width: 80%; background: var(--critical);">$CRITICAL_COUNT</div>
                </div>
                <div class="bar-row">
                    <span class="bar-label">High</span>
                    <div class="bar" style="width: ${HIGH_COUNT}00px; max-width: 80%; background: var(--high);">$HIGH_COUNT</div>
                </div>
                <div class="bar-row">
                    <span class="bar-label">Medium</span>
                    <div class="bar" style="width: ${MEDIUM_COUNT}00px; max-width: 80%; background: var(--medium);">$MEDIUM_COUNT</div>
                </div>
            </div>
        </div>

        <h2>Critical Findings</h2>

        <div class="finding">
            <h4><span class="severity critical">CRITICAL</span> vsftpd 2.3.4 Backdoor</h4>
            <p><strong>Port:</strong> 21/tcp | <strong>CVE:</strong> CVE-2011-2523</p>
            <p>The vsftpd 2.3.4 source code was compromised to include a backdoor that provides root shell access.</p>
            <div class="remediation">
                <strong>Remediation:</strong> Upgrade to vsftpd 3.0.0 or later from official sources.
            </div>
        </div>

        <div class="finding">
            <h4><span class="severity critical">CRITICAL</span> Samba usermap_script</h4>
            <p><strong>Port:</strong> 139, 445/tcp | <strong>CVE:</strong> CVE-2007-2447</p>
            <p>Samba allows remote command execution through username field manipulation.</p>
            <div class="remediation">
                <strong>Remediation:</strong> Upgrade Samba to version 3.0.25 or later.
            </div>
        </div>

        <div class="finding">
            <h4><span class="severity critical">CRITICAL</span> UnrealIRCd Backdoor</h4>
            <p><strong>Port:</strong> 6667/tcp | <strong>CVE:</strong> CVE-2010-2075</p>
            <p>UnrealIRCd 3.2.8.1 contains a backdoor that was inserted into the source archive.</p>
            <div class="remediation">
                <strong>Remediation:</strong> Remove and reinstall from verified sources.
            </div>
        </div>

        <div class="finding">
            <h4><span class="severity critical">CRITICAL</span> DistCC Daemon</h4>
            <p><strong>Port:</strong> 3632/tcp | <strong>CVE:</strong> CVE-2004-2687</p>
            <p>The DistCC daemon allows unauthenticated command execution.</p>
            <div class="remediation">
                <strong>Remediation:</strong> Disable DistCC or implement strict access controls.
            </div>
        </div>

        <div class="finding high">
            <h4><span class="severity high">HIGH</span> Apache Tomcat Default Credentials</h4>
            <p><strong>Port:</strong> 8180/tcp</p>
            <p>Tomcat Manager is accessible with default credentials, allowing WAR deployment.</p>
            <div class="remediation">
                <strong>Remediation:</strong> Change default credentials and restrict manager access.
            </div>
        </div>

        <h2>Discovered Services</h2>
        <pre>$OPEN_PORTS</pre>

        <h2>Remediation Priority</h2>
        <table>
            <tr>
                <th>Priority</th>
                <th>Vulnerability</th>
                <th>Port</th>
                <th>Action</th>
            </tr>
            <tr>
                <td><span class="severity critical">1</span></td>
                <td>Ingreslock Backdoor</td>
                <td>1524</td>
                <td>Disable immediately</td>
            </tr>
            <tr>
                <td><span class="severity critical">2</span></td>
                <td>vsftpd Backdoor</td>
                <td>21</td>
                <td>Upgrade vsftpd</td>
            </tr>
            <tr>
                <td><span class="severity critical">3</span></td>
                <td>Samba RCE</td>
                <td>139, 445</td>
                <td>Upgrade Samba</td>
            </tr>
            <tr>
                <td><span class="severity critical">4</span></td>
                <td>UnrealIRCd Backdoor</td>
                <td>6667</td>
                <td>Remove/Reinstall</td>
            </tr>
            <tr>
                <td><span class="severity critical">5</span></td>
                <td>DistCC RCE</td>
                <td>3632</td>
                <td>Disable service</td>
            </tr>
            <tr>
                <td><span class="severity high">6</span></td>
                <td>Tomcat Default Creds</td>
                <td>8180</td>
                <td>Change credentials</td>
            </tr>
        </table>

        <footer>
            <p>Report generated by Metasploitable2 Pentest Automation Suite</p>
            <p>Generated: $(date)</p>
        </footer>
    </div>
</body>
</html>
EOF

log_success "HTML report generated"

#------------------------------------------------------------------------------
# Generate Plain Text Summary
#------------------------------------------------------------------------------
log_info "Generating text summary..."

cat > "$REPORTS_DIR/executive_summary_${REPORT_TIMESTAMP}.txt" << EOF
================================================================================
                    EXECUTIVE SUMMARY - PENETRATION TEST
                         Metasploitable2 Assessment
================================================================================

Target System:    $TARGET_IP (Metasploitable2)
Assessment Date:  $REPORT_DATE
Overall Risk:     CRITICAL

--------------------------------------------------------------------------------
                              KEY METRICS
--------------------------------------------------------------------------------

    Open Ports Discovered:           $PORT_COUNT
    Critical Vulnerabilities:        $CRITICAL_COUNT
    High Severity Vulnerabilities:   $HIGH_COUNT
    Medium Severity Vulnerabilities: $MEDIUM_COUNT
    Successful Exploits:             $EXPLOIT_SUCCESS

--------------------------------------------------------------------------------
                           CRITICAL FINDINGS
--------------------------------------------------------------------------------

1. VSFTPD 2.3.4 BACKDOOR (Port 21)
   - Remote root shell via backdoor in FTP service
   - CVE-2011-2523

2. SAMBA USERMAP_SCRIPT (Ports 139/445)
   - Remote code execution via SMB
   - CVE-2007-2447

3. UNREALIRCD BACKDOOR (Port 6667)
   - Remote root shell via IRC backdoor
   - CVE-2010-2075

4. DISTCC DAEMON (Port 3632)
   - Unauthenticated command execution
   - CVE-2004-2687

5. INGRESLOCK BACKDOOR (Port 1524)
   - Direct root shell access

--------------------------------------------------------------------------------
                         IMMEDIATE ACTIONS REQUIRED
--------------------------------------------------------------------------------

[  ] Disable vsftpd 2.3.4 and upgrade
[  ] Upgrade Samba to patched version
[  ] Remove UnrealIRCd backdoored installation
[  ] Disable DistCC daemon
[  ] Close port 1524 (ingreslock)
[  ] Change Tomcat default credentials

--------------------------------------------------------------------------------
                              CONCLUSION
--------------------------------------------------------------------------------

The Metasploitable2 system contains numerous critical vulnerabilities that
provide immediate unauthorized access. In a production environment, this
system would be considered fully compromised. Immediate remediation is
required for all critical findings.

================================================================================
                     CONFIDENTIAL - AUTHORIZED USE ONLY
================================================================================
EOF

log_success "Executive summary generated"

#------------------------------------------------------------------------------
# Attempt PDF Generation (if wkhtmltopdf or pandoc available)
#------------------------------------------------------------------------------
log_info "Attempting PDF generation..."

if command -v wkhtmltopdf &> /dev/null; then
    log_info "Using wkhtmltopdf to generate PDF..."
    wkhtmltopdf --quiet "$REPORTS_DIR/pentest_report_${REPORT_TIMESTAMP}.html" \
        "$REPORTS_DIR/pentest_report_${REPORT_TIMESTAMP}.pdf" 2>/dev/null
    if [[ $? -eq 0 ]]; then
        log_success "PDF report generated with wkhtmltopdf"
    fi
elif command -v pandoc &> /dev/null; then
    log_info "Using pandoc to generate PDF..."
    pandoc "$REPORTS_DIR/pentest_report_${REPORT_TIMESTAMP}.md" \
        -o "$REPORTS_DIR/pentest_report_${REPORT_TIMESTAMP}.pdf" 2>/dev/null
    if [[ $? -eq 0 ]]; then
        log_success "PDF report generated with pandoc"
    fi
else
    log_warning "PDF generation tools not available (wkhtmltopdf or pandoc)"
    log_info "HTML and Markdown reports are available"
fi

#------------------------------------------------------------------------------
# Create Report Index
#------------------------------------------------------------------------------
cat > "$REPORTS_DIR/README.txt" << EOF
================================================================================
PENETRATION TEST REPORTS - Metasploitable2
Generated: $(date)
================================================================================

REPORTS AVAILABLE:
------------------

1. pentest_report_${REPORT_TIMESTAMP}.md
   - Full technical report in Markdown format
   - Includes all findings and recommendations

2. pentest_report_${REPORT_TIMESTAMP}.html
   - Professional HTML report with dashboard
   - Best for viewing in browser or printing

3. executive_summary_${REPORT_TIMESTAMP}.txt
   - Brief summary for management
   - Key metrics and action items

4. pentest_report_${REPORT_TIMESTAMP}.pdf (if generated)
   - PDF version for distribution

RAW DATA LOCATIONS:
-------------------
- Reconnaissance:  $RECON_DIR/
- Vulnerabilities: $VULNS_DIR/
- Exploits:        $EXPLOITS_DIR/
- Logs:            $LOGS_DIR/

================================================================================
EOF

#------------------------------------------------------------------------------
# Display Summary
#------------------------------------------------------------------------------
echo ""
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  REPORT GENERATION COMPLETE${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""
echo -e "${WHITE}Reports generated:${NC}"
echo "  - Markdown: pentest_report_${REPORT_TIMESTAMP}.md"
echo "  - HTML:     pentest_report_${REPORT_TIMESTAMP}.html"
echo "  - Summary:  executive_summary_${REPORT_TIMESTAMP}.txt"
echo ""
echo -e "${GREEN}Location: $REPORTS_DIR${NC}"
echo ""

# Open HTML report if possible
if command -v xdg-open &> /dev/null; then
    if confirm_action "Open HTML report in browser?"; then
        xdg-open "$REPORTS_DIR/pentest_report_${REPORT_TIMESTAMP}.html" &
    fi
fi

log_audit "REPORT GENERATION COMPLETE - Files in $REPORTS_DIR"

exit 0
