#!/bin/bash
#==============================================================================
# MASTER ORCHESTRATION SCRIPT - Metasploitable2 Penetration Testing Suite
#
# Description: Orchestrates all phases of the penetration test
# Usage: ./master.sh [phase_number|all]
#   phase_number: 1-5 to run specific phase
#   all: Run all phases (with confirmation prompts)
#   No args: Interactive menu
#
# IMPORTANT: This script requires explicit confirmation before exploitation
#==============================================================================

# Get script directory and source configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

# Initialize logs
mkdir -p "$LOGS_DIR"
touch "$LOG_FILE" "$AUDIT_LOG"

# Phase status tracking
declare -A PHASE_STATUS
PHASE_STATUS[1]="not_started"
PHASE_STATUS[2]="not_started"
PHASE_STATUS[3]="not_started"
PHASE_STATUS[4]="not_started"
PHASE_STATUS[5]="not_started"

#------------------------------------------------------------------------------
# Phase Execution Functions
#------------------------------------------------------------------------------

run_phase1() {
    log_phase "1 - RECONNAISSANCE"
    log_audit "PHASE 1 STARTED - Reconnaissance"

    if [[ -x "$SCRIPT_DIR/phase1_recon.sh" ]]; then
        "$SCRIPT_DIR/phase1_recon.sh"
        local status=$?
        if [[ $status -eq 0 ]]; then
            PHASE_STATUS[1]="completed"
            log_success "Phase 1 completed successfully"
            log_audit "PHASE 1 COMPLETED - Reconnaissance"
        else
            PHASE_STATUS[1]="failed"
            log_error "Phase 1 failed with status $status"
            log_audit "PHASE 1 FAILED - Reconnaissance"
        fi
        return $status
    else
        log_error "Phase 1 script not found or not executable"
        return 1
    fi
}

run_phase2() {
    log_phase "2 - VULNERABILITY ASSESSMENT"
    log_audit "PHASE 2 STARTED - Vulnerability Assessment"

    # Check if Phase 1 completed
    if [[ ! -f "$RECON_DIR/nmap_full.xml" ]]; then
        log_warning "Phase 1 results not found. Run Phase 1 first."
        if ! confirm_action "Run Phase 1 now?"; then
            return 1
        fi
        run_phase1
    fi

    if [[ -x "$SCRIPT_DIR/phase2_vuln.sh" ]]; then
        "$SCRIPT_DIR/phase2_vuln.sh"
        local status=$?
        if [[ $status -eq 0 ]]; then
            PHASE_STATUS[2]="completed"
            log_success "Phase 2 completed successfully"
            log_audit "PHASE 2 COMPLETED - Vulnerability Assessment"
        else
            PHASE_STATUS[2]="failed"
            log_error "Phase 2 failed with status $status"
            log_audit "PHASE 2 FAILED - Vulnerability Assessment"
        fi
        return $status
    else
        log_error "Phase 2 script not found or not executable"
        return 1
    fi
}

run_phase3() {
    log_phase "3 - EXPLOITATION PREPARATION"
    log_audit "PHASE 3 STARTED - Exploitation Preparation"

    # Check if Phase 2 completed
    if [[ ! -f "$VULNS_DIR/vulnerability_summary.txt" ]]; then
        log_warning "Phase 2 results not found. Run Phase 2 first."
        if ! confirm_action "Run Phase 2 now?"; then
            return 1
        fi
        run_phase2
    fi

    if [[ -x "$SCRIPT_DIR/phase3_prep.sh" ]]; then
        "$SCRIPT_DIR/phase3_prep.sh"
        local status=$?
        if [[ $status -eq 0 ]]; then
            PHASE_STATUS[3]="completed"
            log_success "Phase 3 completed successfully"
            log_audit "PHASE 3 COMPLETED - Exploitation Preparation"
        else
            PHASE_STATUS[3]="failed"
            log_error "Phase 3 failed with status $status"
            log_audit "PHASE 3 FAILED - Exploitation Preparation"
        fi
        return $status
    else
        log_error "Phase 3 script not found or not executable"
        return 1
    fi
}

run_phase4() {
    log_phase "4 - EXPLOITATION (REQUIRES CONFIRMATION)"
    log_audit "PHASE 4 INITIATED - Exploitation"

    echo -e "${RED}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${RED}║                    !!! WARNING !!!                           ║${NC}"
    echo -e "${RED}║  You are about to execute exploitation scripts               ║${NC}"
    echo -e "${RED}║  This will attempt to compromise the target system           ║${NC}"
    echo -e "${RED}║  Ensure you have proper authorization                        ║${NC}"
    echo -e "${RED}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""

    if ! confirm_action "Do you have authorization to exploit $TARGET_IP?"; then
        log_warning "Exploitation cancelled by user"
        log_audit "PHASE 4 CANCELLED - User declined authorization confirmation"
        return 1
    fi

    log_audit "USER CONFIRMED AUTHORIZATION FOR EXPLOITATION"

    if [[ -x "$SCRIPT_DIR/phase4_exploit.sh" ]]; then
        "$SCRIPT_DIR/phase4_exploit.sh"
        local status=$?
        if [[ $status -eq 0 ]]; then
            PHASE_STATUS[4]="completed"
            log_success "Phase 4 completed"
            log_audit "PHASE 4 COMPLETED - Exploitation"
        else
            PHASE_STATUS[4]="partial"
            log_warning "Phase 4 completed with some failures"
            log_audit "PHASE 4 PARTIAL - Some exploits failed"
        fi
        return $status
    else
        log_error "Phase 4 script not found or not executable"
        return 1
    fi
}

run_phase5() {
    log_phase "5 - REPORTING"
    log_audit "PHASE 5 STARTED - Report Generation"

    if [[ -x "$SCRIPT_DIR/phase5_report.sh" ]]; then
        "$SCRIPT_DIR/phase5_report.sh"
        local status=$?
        if [[ $status -eq 0 ]]; then
            PHASE_STATUS[5]="completed"
            log_success "Phase 5 completed successfully"
            log_audit "PHASE 5 COMPLETED - Report Generation"
            echo ""
            echo -e "${GREEN}Reports available in: $REPORTS_DIR${NC}"
        else
            PHASE_STATUS[5]="failed"
            log_error "Phase 5 failed with status $status"
            log_audit "PHASE 5 FAILED - Report Generation"
        fi
        return $status
    else
        log_error "Phase 5 script not found or not executable"
        return 1
    fi
}

#------------------------------------------------------------------------------
# Interactive Menu
#------------------------------------------------------------------------------

show_menu() {
    clear
    print_banner
    echo -e "${WHITE}STATUS:${NC}"
    echo -e "  Phase 1 (Recon):      ${PHASE_STATUS[1]}"
    echo -e "  Phase 2 (Vuln):       ${PHASE_STATUS[2]}"
    echo -e "  Phase 3 (Prep):       ${PHASE_STATUS[3]}"
    echo -e "  Phase 4 (Exploit):    ${PHASE_STATUS[4]}"
    echo -e "  Phase 5 (Report):     ${PHASE_STATUS[5]}"
    echo ""
    echo -e "${WHITE}OPTIONS:${NC}"
    echo "  1) Run Phase 1 - Reconnaissance"
    echo "  2) Run Phase 2 - Vulnerability Assessment"
    echo "  3) Run Phase 3 - Exploitation Preparation"
    echo "  4) Run Phase 4 - Exploitation (Requires Confirmation)"
    echo "  5) Run Phase 5 - Reporting"
    echo "  a) Run All Phases"
    echo "  s) Show Current Status"
    echo "  q) Quit"
    echo ""
    read -p "Select option: " choice
}

#------------------------------------------------------------------------------
# Main Execution
#------------------------------------------------------------------------------

main() {
    print_banner
    log_audit "=== PENTEST SESSION STARTED ==="
    log_audit "Target: $TARGET_IP"
    log_audit "Operator: $(whoami)@$(hostname)"

    # Check target connectivity
    if ! check_target; then
        log_error "Cannot reach target. Please verify target is online."
        exit 1
    fi

    # Handle command line arguments
    case "${1:-}" in
        1) run_phase1 ;;
        2) run_phase2 ;;
        3) run_phase3 ;;
        4) run_phase4 ;;
        5) run_phase5 ;;
        all)
            run_phase1 && run_phase2 && run_phase3
            echo ""
            log_info "Phases 1-3 complete. Review findings before exploitation."
            if confirm_action "Proceed to Phase 4 (Exploitation)?"; then
                run_phase4
            fi
            run_phase5
            ;;
        *)
            # Interactive menu mode
            while true; do
                show_menu
                case "$choice" in
                    1) run_phase1; read -p "Press Enter to continue..." ;;
                    2) run_phase2; read -p "Press Enter to continue..." ;;
                    3) run_phase3; read -p "Press Enter to continue..." ;;
                    4) run_phase4; read -p "Press Enter to continue..." ;;
                    5) run_phase5; read -p "Press Enter to continue..." ;;
                    [aA])
                        run_phase1 && run_phase2 && run_phase3
                        echo ""
                        log_info "Phases 1-3 complete."
                        if confirm_action "Proceed to Phase 4 (Exploitation)?"; then
                            run_phase4
                        fi
                        run_phase5
                        read -p "Press Enter to continue..."
                        ;;
                    [sS])
                        echo "Check logs at: $LOG_FILE"
                        read -p "Press Enter to continue..."
                        ;;
                    [qQ])
                        log_audit "=== PENTEST SESSION ENDED ==="
                        echo "Goodbye!"
                        exit 0
                        ;;
                    *) echo "Invalid option" ;;
                esac
            done
            ;;
    esac

    log_audit "=== PENTEST SESSION ENDED ==="
}

main "$@"
