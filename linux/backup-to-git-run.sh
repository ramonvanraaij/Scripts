#!/usr/bin/env bash
# backup-to-git-run.sh
# =================================================================
# Backup to Git Cron Wrapper with Log File and Failure Email Alert
#
# Copyright (c) 2026 Rámon van Raaij
# License: BSD-3-Clause
# Author: Rámon van Raaij | Bluesky: @ramonvanraaij.nl | GitHub: https://github.com/ramonvanraaij | Website: https://ramon.vanraaij.eu
#
# This script runs backup-to-git.py from cron. Every line of its output is
# prefixed with a UTC timestamp and appended to a log file. The exit status
# of the backup is captured, so a failing backup is reported instead of
# passing unnoticed. A single email alert is sent when the backup fails and
# EMAIL_ENABLED is true, including a timeout or a commit that was never
# pushed; --test-alert sends one test mail on request.
#
# It performs the following actions:
# 1. Reads its configuration from the environment.
# 2. Creates a temporary file for the output of this run.
# 3. Runs backup-to-git.py under a timeout and captures its exit status.
# 4. Checks the repository for unpushed commits when REPO_DIR is set.
# 5. Appends the timestamped output and a result line to the log file.
# 6. Sends one email alert when anything failed and EMAIL_ENABLED is true, and
#    exits non-zero.
#
# Usage:
# 1. Place this script next to backup-to-git.py.
# 2. Make both executable: chmod 700 backup-to-git.py backup-to-git-run.sh
# 3. Add it to cron, for example: "0 3 * * * /path/to/backup-to-git-run.sh".
# 4. Verify the mail path: backup-to-git-run.sh --test-alert
#
# **Note:**
# A successful run sends no email and prints nothing, except a warning when the
# log file cannot be written. The exit status is 0 on success, 1 on a failure
# that was reported, and 2 when the alert could not be delivered, alerting is
# disabled for --test-alert, or the arguments are wrong.
# =================================================================

# --- Script Configuration ---
# Exit on error, treat unset variables as an error and fail on piped errors.
set -o errexit -o nounset -o pipefail

# Restrict the permissions of files created by this script.
umask 077

# Extend PATH without replacing it, because cron's PATH may be minimal.
PATH="${PATH:-/usr/bin:/bin}:/usr/local/sbin:/usr/local/bin:/usr/sbin:/sbin"
export PATH

# --- Configuration ---
# Every variable below can be set in the environment.
# The backup command, run directly; it defaults to the script in this directory.
: "${BACKUP_CMD:="$(cd "$(dirname "$0")" && pwd)/backup-to-git.py"}"
# Seconds the backup command may run before it is killed.
: "${BACKUP_TIMEOUT:=3600}"
# Repository checked for unpushed commits; the check is skipped when empty.
: "${REPO_DIR:=}"
# Log file that receives the timestamped output and the result line.
: "${LOG_FILE:=/var/log/backup-to-git.log}"
# Email alerting; an alert is only sent for true, TRUE, 1, yes or YES.
: "${EMAIL_ENABLED:=false}"
# SMTP server used by curl to send the alert.
: "${SMTP_URL:=smtp://localhost:25}"
: "${EMAIL_FROM:=backup-to-git@example.com}"
: "${EMAIL_TO:=admin@example.com}"

# --- Core Functions ---

# Path of the run's temporary output file and the broken-log flag.
OUTPUT_FILE=""
LOG_BROKEN=false

# Remove the run's temporary output file when the script exits.
trap 'if [ -n "${OUTPUT_FILE:-}" ]; then rm -f "$OUTPUT_FILE" || true; fi' EXIT

# Print the usage text, including every setting and its default.
usage() {
    local smtp_display=$SMTP_URL rest authority scheme
    case "$SMTP_URL" in
        *://*)
            scheme=${SMTP_URL%%://*}://
            rest=${SMTP_URL#*://}
            authority=${rest%%/*}
            case "$authority" in
                *@*) smtp_display="${scheme}***@${rest#*@}" ;;
            esac
            ;;
    esac
    cat <<EOF
Usage: $(basename "$0") [--help | --test-alert]

Runs backup-to-git.py from cron, appends its output to a log file and sends
one email alert when the backup fails.

Options:
  --help        Print this usage and exit.
  --test-alert  Send one test alert through the normal alert path.

Settings (environment variables, defaults shown):
  BACKUP_CMD      ${BACKUP_CMD}
  BACKUP_TIMEOUT  ${BACKUP_TIMEOUT}
  REPO_DIR        ${REPO_DIR:-<empty>}
  LOG_FILE        ${LOG_FILE}
  EMAIL_ENABLED   ${EMAIL_ENABLED}
  SMTP_URL        ${smtp_display}
  EMAIL_FROM      ${EMAIL_FROM}
  EMAIL_TO        ${EMAIL_TO}
EOF
}

# Report whether email alerting is enabled by one of the accepted values.
email_enabled() {
    case "$EMAIL_ENABLED" in
        true|TRUE|1|yes|YES)
            return 0
            ;;
    esac
    return 1
}

# Send one plain-text email through the SMTP server named by SMTP_URL.
send_email() {
    local subject=$1 body=$2
    {
        printf 'From: <%s>\r\n' "$EMAIL_FROM"
        printf 'To: <%s>\r\n' "$EMAIL_TO"
        printf 'Subject: %s\r\n' "$subject"
        printf 'Date: %s\r\n' "$(date -R 2>/dev/null || date)"
        printf 'MIME-Version: 1.0\r\n'
        printf 'Content-Type: text/plain; charset=UTF-8\r\n'
        printf 'Content-Transfer-Encoding: 8bit\r\n'
        printf '\r\n'
        printf '%s\n' "$body" | sed 's/$/\r/'
    } | curl --connect-timeout 10 --max-time 30 \
        --url "$SMTP_URL" \
        --mail-from "$EMAIL_FROM" \
        --mail-rcpt "$EMAIL_TO" \
        --upload-file - >/dev/null 2>&1
}

# Append one block of text to the log file, prefixing every line with a UTC
# timestamp. A log that cannot be written warns once and never aborts.
log_text() {
    local text=$1
    local timestamp line

    if [ "$LOG_BROKEN" = "true" ]; then
        return 0
    fi
    if [ -z "$text" ]; then
        return 0
    fi

    # Create the log file with mode 0640 when it does not exist yet.
    if [ ! -e "$LOG_FILE" ]; then
        if ! ( umask 027; : >> "$LOG_FILE" ) 2>/dev/null; then
            printf 'backup-to-git: cannot write log file %s\n' "$LOG_FILE" >&2
            LOG_BROKEN=true
            return 0
        fi
    fi

    timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)

    # Probe the append once before the loop, so an unwritable log latches here
    # instead of printing a shell error for every line. The group keeps the
    # probe's own redirection error off stderr.
    if ! { : >> "$LOG_FILE"; } 2>/dev/null; then
        printf 'backup-to-git: cannot write log file %s\n' "$LOG_FILE" >&2
        LOG_BROKEN=true
        return 0
    fi

    if ! {
        while IFS= read -r line; do
            printf '%s %s\n' "$timestamp" "$line"
        done <<< "$text"
    } >> "$LOG_FILE" 2>/dev/null; then
        printf 'backup-to-git: cannot write log file %s\n' "$LOG_FILE" >&2
        LOG_BROKEN=true
    fi

    return 0
}

# Report one failure through the single path: log the result, send one alert,
# print the reason to stderr and exit with the matching status. It works with
# no output file, because the temp file may be exactly what failed.
fail() {
    local reason=$1 rc=$2 ran=$3
    local host subject body clean tail_text output_line alert_sent=false
    local reason_text

    # A failure is on record whatever the mail path does next.
    if [ "$ran" = "true" ]; then
        log_text "FAILED rc=${rc}: ${reason}"
    else
        log_text "FAILED: ${reason}"
    fi

    host=$(hostname 2>/dev/null || uname -n 2>/dev/null || echo unknown)
    subject="[${host}] backup-to-git FAILED"

    # Keep the reason to the width of an output line; the cut can split a
    # character, so clean it again for the UTF-8 body.
    reason_text=${reason:0:300}
    if command -v iconv >/dev/null 2>&1; then
        reason_text=$(printf '%s' "$reason_text" | iconv -f UTF-8 -t UTF-8 -c || true)
    fi

    body="Host: ${host}
Reason: ${reason_text}"
    if [ "$ran" = "true" ]; then
        body="${body}
Exit status: ${rc}"
    fi

    # Attach the last lines of output, if the run produced any.
    tail_text=""
    if [ -n "${OUTPUT_FILE:-}" ] && [ -f "$OUTPUT_FILE" ]; then
        # Drop invalid UTF-8 bytes first; a stray byte would break the mail.
        if command -v iconv >/dev/null 2>&1; then
            clean=$(iconv -f UTF-8 -t UTF-8 -c < "$OUTPUT_FILE" 2>/dev/null || true)
        else
            clean=$(cat "$OUTPUT_FILE" 2>/dev/null || true)
        fi
        if [ -n "$clean" ]; then
            while IFS= read -r output_line; do
                tail_text="${tail_text}${output_line:0:300}
"
            done < <(printf '%s\n' "$clean" | tail -n 25)
        fi
    fi

    # Truncation can split a character under the C locale; clean the tail once
    # more so the body stays valid UTF-8.
    if [ -n "$tail_text" ] && command -v iconv >/dev/null 2>&1; then
        tail_text=$(printf '%s\n' "$tail_text" | iconv -f UTF-8 -t UTF-8 -c || true)
    fi

    if [ -n "$tail_text" ]; then
        body="${body}

Last lines of output:
${tail_text%$'\n'}"
    fi

    if email_enabled; then
        if send_email "$subject" "$body"; then
            log_text "alert sent to ${EMAIL_TO}"
            alert_sent=true
        else
            log_text "alert delivery FAILED"
        fi
    else
        log_text "email alerting disabled, no alert sent"
    fi

    printf 'backup-to-git FAILED: %s\n' "$reason" >&2

    # An undeliverable alert is a harder failure than a reported one.
    if email_enabled && [ "$alert_sent" != "true" ]; then
        exit 2
    fi
    exit 1
}

# Send one test alert through the normal mail path; needs email alerting on.
test_alert() {
    local host body

    if ! email_enabled; then
        printf 'email alerting is disabled (EMAIL_ENABLED=%s)\n' "$EMAIL_ENABLED" >&2
        exit 2
    fi

    host=$(hostname 2>/dev/null || uname -n 2>/dev/null || echo unknown)
    body="This is a test alert from backup-to-git-run.sh on ${host}."
    if send_email "[${host}] backup-to-git test alert" "$body"; then
        printf 'test alert sent to %s\n' "$EMAIL_TO"
        exit 0
    fi

    printf 'ERROR: test alert delivery failed\n' >&2
    exit 2
}

# --- Main ---

# Run one backup, log it and report any failure through the single path.
run_backup() {
    local rc=0 reason="" ran=false output=""

    OUTPUT_FILE=$(mktemp 2>/dev/null) || OUTPUT_FILE=""
    if [ -z "$OUTPUT_FILE" ]; then
        fail "cannot create the output temp file" "" false
    fi

    # Run the backup command under a timeout, keeping stdout and stderr.
    ran=true
    rc=0
    env PYTHONUNBUFFERED=1 timeout --kill-after=30 "$BACKUP_TIMEOUT" "$BACKUP_CMD" \
        >"$OUTPUT_FILE" 2>&1 || rc=$?

    if [ "$rc" -ne 0 ]; then
        if [ "$rc" -eq 124 ] || [ "$rc" -eq 137 ]; then
            reason="backup command timed out after ${BACKUP_TIMEOUT}s"
        else
            reason="backup command failed"
        fi
    elif [ -n "$REPO_DIR" ]; then
        # A commit that was never pushed is a failed backup too.
        local count="" err=""
        if ! count=$(git -C "$REPO_DIR" rev-list --count '@{upstream}..HEAD' 2>/dev/null); then
            err=$(git -C "$REPO_DIR" rev-list --count '@{upstream}..HEAD' 2>&1 >/dev/null) || true
            count=""
        fi
        case "$count" in
            0)
                ;;
            ""|*[!0-9]*)
                if [ -n "$err" ]; then
                    err=${err%%$'\n'*}
                    reason="unpushed commits or unreadable repository state (git failed: $err)"
                else
                    reason="unpushed commits or unreadable repository state (git failed)"
                fi
                ;;
            *)
                reason="unpushed commits or unreadable repository state ($count)"
                ;;
        esac
    fi

    output=$(cat "$OUTPUT_FILE" 2>/dev/null) || output=""
    log_text "$output"

    if [ -n "$reason" ]; then
        fail "$reason" "$rc" "$ran"
    fi

    log_text "finished ok"
    exit 0
}

# Dispatch the command line: no argument runs the backup, --help and
# --test-alert are the only options and anything else is a usage error.
main() {
    if [ "$#" -gt 1 ]; then
        printf 'Usage error: at most one argument is accepted.\n' >&2
        usage >&2
        exit 2
    fi

    case "${1:-}" in
        --help)
            usage
            exit 0
            ;;
        --test-alert)
            test_alert
            ;;
        "")
            ;;
        *)
            printf 'Usage error: unknown argument "%s".\n' "$1" >&2
            usage >&2
            exit 2
            ;;
    esac

    run_backup
}

main "$@"
