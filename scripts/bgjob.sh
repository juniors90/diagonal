#!/usr/bin/env bash
# Notebooks are run in the background, and their output is written to a live log.
#
# Usage:
#   bgjob.sh start  IMAGE PROJECT_DIR [NOTEBOOK]
#   bgjob.sh follow PROJECT_DIR [NOTEBOOK]
#   bgjob.sh stop   PROJECT_DIR [NOTEBOOK]
#   bgjob.sh list   PROJECT_DIR
#
# NOTEBOOK is the name of a notebook, with or without directory and extension (name,
# notebook/name.ipynb, gap/name.g). It can be omitted when the project has only one notebook (for
# start) or only one job (for follow and stop).
#
# start:  scripts/nbjob.py is launched in a detached container (like `tmux new -d`), or on the host
#         when JOB_NATIVE=1. The notebook is run in GAP, the output is written to
#         build/jobs/NAME.log while it is produced, and the state is kept in
#         build/jobs/NAME.status. The command returns as soon as the job has started.
# follow: The log is shown and followed until the job ends (like `tmux attach`). Ctrl-C detaches:
#         the job keeps running and can be followed again. The exit status is 0 when the job
#         succeeded and 1 otherwise.
# stop:   The job is stopped (GAP and everything it started).
# list:   The jobs of the project and their state are listed.
#
# Environment: JOB_NATIVE=1 (run on the host instead of in Docker), JOB_TIMEOUT (seconds after which
# a job is stopped and counted as failed; 0 = no limit), JOB_MIN_CHECKS (verification lines expected),
# JOB_TAIL (number of log lines shown first by follow; default 200), PYTHON (default python3).
#
# The status file is replaced by the worker on every change. A job whose process disappeared without
# a verdict (the container was removed, the machine was restarted) is reported as "died". The
# containers are named after the image, the job and a checksum of the project directory, so that
# copies of the project in other directories never see each other's jobs. The script is called by
# `make bg`, `make follow`, `make cancel` and `make jobs`.
set -euo pipefail

usage() {
    echo "usage: $0 start IMAGE PROJECT_DIR [NOTEBOOK]" >&2
    echo "       $0 follow|stop PROJECT_DIR [NOTEBOOK]" >&2
    echo "       $0 list PROJECT_DIR" >&2
    exit 2
}

die() {
    echo "error: $*" >&2
    exit "${DIE_CODE:-2}"
}

START_GRACE=60
project=""
jobs="build/jobs"

now() { date +%s; }

# key_of FILE KEY: the value of KEY in a status file (empty when the file or the key is missing).
key_of() {
    [ -r "$1" ] || return 0
    { grep -m1 "^$2=" "$1" || true; } | cut -d= -f2-
}

# update_status FILE KEY=VALUE...: the given keys are replaced (or added) atomically.
update_status() {
    local file="$1" temporary pair pattern=""
    shift
    temporary="${file}.tmp$$"
    for pair in "$@"; do
        pattern="${pattern}|${pair%%=*}"
    done
    {
        if [ -e "$file" ]; then
            grep -v -E "^(${pattern#|})=" "$file" || true
        fi
        printf '%s\n' "$@"
    } > "$temporary"
    mv "$temporary" "$file"
}

is_container_running() {
    [ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null || true)" = "true" ]
}

# pid_alive PID: true when the process exists and is a job worker (zombies and recycled pids do not count).
pid_alive() {
    kill -0 "$1" 2>/dev/null || return 1
    if [ -r "/proc/$1/cmdline" ]; then
        grep -aq 'nbjob.py' "/proc/$1/cmdline" || return 1
    fi
    return 0
}

# stem_of NAME: directory and one known extension are removed.
stem_of() {
    local stem="${1##*/}"
    case "$stem" in
        *.ipynb) stem="${stem%.ipynb}" ;;
        *.g) stem="${stem%.g}" ;;
        *.log) stem="${stem%.log}" ;;
        *.status) stem="${stem%.status}" ;;
    esac
    printf '%s' "$stem"
}

# runnable_stems: the notebooks and .g files of the project, one name per line.
runnable_stems() {
    local path
    for path in notebook/*.ipynb gap/*.g; do
        if [ -e "$path" ]; then
            stem_of "$path"
            echo
        fi
    done | sort -u
}

# job_stems: the jobs that have a status file, one name per line.
job_stems() {
    local path
    for path in "$jobs"/*.status; do
        if [ -e "$path" ]; then
            stem_of "$path"
            echo
        fi
    done | sort -u
}

join_lines() { paste -sd, - | sed 's/,/, /g'; }

# pick_stem KIND NAME: the stem of the job to act on. KIND is `runnable` (start) or `job` (follow, stop).
pick_stem() {
    local kind="$1" name="${2:-}" candidates count
    if [ -n "$name" ]; then
        stem_of "$name"
        return 0
    fi
    if [ "$kind" = runnable ]; then
        candidates="$(runnable_stems)"
    else
        candidates="$(job_stems)"
    fi
    count="$(printf '%s' "$candidates" | grep -c . || true)"
    if [ "$count" = 1 ]; then
        printf '%s' "$candidates"
    elif [ "$count" = 0 ]; then
        if [ "$kind" = runnable ]; then die "no notebook found in notebook/"; fi
        die "there are no background jobs yet (start one with make bg NB=<notebook>)"
    else
        die "which one? Give the name with NB=... (available: $(printf '%s\n' "$candidates" | join_lines))"
    fi
}

# job_state STEM: the state of the job. A job that claims to run but whose process has disappeared is
# marked as "died" (and the log says so).
job_state() {
    local file="$jobs/$1.status" state runner pid started alive=1
    state="$(key_of "$file" state)"
    case "$state" in
        running | starting) ;;
        *)
            echo "${state:-unknown}"
            return 0
            ;;
    esac
    if [ "$state" = starting ]; then
        started="$(key_of "$file" started)"
        if [ -n "$started" ] && [ $(($(now) - started)) -gt "$START_GRACE" ]; then alive=0; fi
    else
        runner="$(key_of "$file" runner)"
        case "$runner" in
            docker:*) is_container_running "${runner#docker:}" || alive=0 ;;
            *)
                pid="$(key_of "$file" pid)"
                if [ -n "$pid" ] && ! pid_alive "$pid"; then alive=0; fi
                ;;
        esac
    fi
    if [ "$alive" = 0 ]; then
        # The worker writes its final state before it ends, so the state is read again: the job may have
        # finished just after it was read for the first time, and then it has not died.
        state="$(key_of "$file" state)"
        case "$state" in
            running | starting) ;;
            *)
                echo "${state:-unknown}"
                return 0
                ;;
        esac
        update_status "$file" state=died "finished=$(now)" "message=the process that ran the job disappeared"
        printf '\n==== job died: the process that ran it disappeared ====\n' >> "$jobs/$1.log" 2>/dev/null || true
        echo died
    else
        echo "$state"
    fi
}

hms() {
    printf '%02d:%02d:%02d' $(($1 / 3600)) $(($1 % 3600 / 60)) $(($1 % 60))
}

# container_name IMAGE STEM
container_name() {
    local base="${1%%:*}" safe sum
    safe="${2//[^A-Za-z0-9_.-]/_}"
    sum="$(printf '%s' "$project" | cksum | cut -d' ' -f1)"
    echo "${base}-job-${safe}-${sum}"
}

print_summary() {
    local stem="$1" file="$jobs/$1.status" state
    state="$(job_state "$stem")"
    case "$state" in
        ok) echo "== job $stem: ok ($(key_of "$file" checks) checks passed, $(key_of "$file" seconds) s)" ;;
        failed) echo "== job $stem: FAILED - $(key_of "$file" message) (log: $jobs/$stem.log)" ;;
        stopped) echo "== job $stem: stopped" ;;
        died) echo "== job $stem: died (log: $jobs/$stem.log)" ;;
        *) echo "== job $stem: $state" ;;
    esac
}

cmd_start() {
    local image="$1" stem name runner state waited_until launcher_pid="" status errors
    shift
    stem="$(pick_stem runnable "${1:-}")"
    if [ ! -e "notebook/$stem.ipynb" ] && [ ! -e "gap/$stem.g" ]; then
        die "no notebook or .g file named '$stem' (available: $(runnable_stems | join_lines))"
    fi
    mkdir -p "$jobs"
    status="$jobs/$stem.status"
    state="$(job_state "$stem")"
    if [ "$state" = running ] || [ "$state" = starting ]; then
        echo "job $stem is already running"
        echo "  follow: make follow NB=$stem    cancel: make cancel NB=$stem"
        return 0
    fi

    if [ "${JOB_NATIVE:-0}" = 1 ]; then
        runner=native
    else
        runner="docker:$(container_name "$image" "$stem")"
    fi
    printf 'job=%s\nstate=starting\nrunner=%s\nstarted=%s\n' "$stem" "$runner" "$(now)" > "$status"

    local worker=(scripts/nbjob.py "$stem" --runner "$runner" --timeout "${JOB_TIMEOUT:-0}" \
        --min-checks "${JOB_MIN_CHECKS:-1}")
    errors="$jobs/$stem.runner"
    if [ "${JOB_NATIVE:-0}" = 1 ]; then
        nohup "${PYTHON:-python3}" "${worker[@]}" < /dev/null > "$errors" 2>&1 &
        launcher_pid=$!
        disown "$launcher_pid" 2>/dev/null || true
    else
        name="${runner#docker:}"
        docker rm -f "$name" > /dev/null 2>&1 || true
        if ! docker run -d --init --ulimit core=0 --name "$name" -u "$(id -u):$(id -g)" -e HOME=/tmp \
            -v "$project":/work -w /work "$image" python3 "${worker[@]}" > /dev/null; then
            rm -f "$status"
            DIE_CODE=1 die "the container could not be started"
        fi
    fi

    # The worker reports "running" as soon as the notebook is converted and GAP has been identified.
    waited_until=$(($(now) + 60))
    while :; do
        state="$(key_of "$status" state)"
        [ "$state" != starting ] && break
        if [ -n "$launcher_pid" ]; then
            kill -0 "$launcher_pid" 2> /dev/null || break
        elif ! is_container_running "$name"; then
            break
        fi
        [ "$(now)" -ge "$waited_until" ] && break
        sleep 0.2
    done
    if [ "$state" = starting ]; then
        echo "error: the job did not start" >&2
        if [ -n "$launcher_pid" ]; then
            tail -n 30 "$errors" >&2 || true
        else
            docker logs --tail 30 "$name" >&2 || true
            docker rm -f "$name" > /dev/null 2>&1 || true
        fi
        rm -f "$status"
        exit 1
    fi
    rm -f "$errors"

    case "$state" in
        running) echo "job $stem is running in the background (GAP $(key_of "$status" gap))" ;;
        *) echo "job $stem has already ended: $state" ;;
    esac
    echo "  log:    $jobs/$stem.log"
    echo "  follow: make follow NB=$stem   (Ctrl-C detaches; the job keeps running)"
    echo "  list:   make jobs"
    echo "  cancel: make cancel NB=$stem"
}

# drain_log LOG: the bytes that were appended to LOG since the previous call are printed. The position
# is kept in the global follow_offset. A log that was replaced by a new run is read from its start.
# (The log is read by position instead of with `tail -F`, so that the last lines can never be lost
# when the job ends: `tail -F` may still be behind when it is stopped.)
follow_offset=0
drain_log() {
    local size
    size="$(wc -c < "$1" 2> /dev/null)" || return 0
    size=$((${size//[[:space:]]/} + 0))
    if [ "$size" -lt "$follow_offset" ]; then
        follow_offset=0
    fi
    if [ "$size" -gt "$follow_offset" ]; then
        # `head` closes the pipe early on purpose, so the status of the pipeline is not significant.
        tail -c "+$((follow_offset + 1))" "$1" 2> /dev/null | head -c "$((size - follow_offset))" || true
        follow_offset="$size"
    fi
}

cmd_follow() {
    local stem log state lines="${JOB_TAIL:-200}" detached=0 size
    stem="$(pick_stem job "${1:-}")"
    log="$jobs/$stem.log"
    [ -e "$jobs/$stem.status" ] || die "no job named '$stem' (see make jobs)"
    state="$(job_state "$stem")"
    if [ "$state" != running ] && [ "$state" != starting ]; then
        if [ -e "$log" ]; then
            tail -n "$lines" "$log"
        fi
        print_summary "$stem"
        [ "$state" = ok ]
        return
    fi
    # The log may not exist yet while the job starts.
    local waited=0
    while [ ! -e "$log" ] && [ "$waited" -lt 50 ]; do
        sleep 0.2
        waited=$((waited + 1))
    done
    echo "== following $log (Ctrl-C detaches; the job keeps running)"
    if [ -e "$log" ]; then
        # The last lines are shown first; what is printed afterwards starts exactly where they end.
        size="$(wc -c < "$log")"
        follow_offset=$((${size//[[:space:]]/} + 0))
        head -c "$follow_offset" "$log" | tail -n "$lines" || true
    fi
    trap 'detached=1' INT TERM
    while [ "$detached" = 0 ]; do
        drain_log "$log"
        # Ctrl-C also reaches the subshell of the substitution, which then fails; the trap sets "detached".
        state="$(job_state "$stem")" || true
        if [ "$detached" = 1 ]; then break; fi
        if [ "$state" != running ] && [ "$state" != starting ]; then break; fi
        # A Ctrl-C kills the sleep as well; its status must not end the script (set -e).
        sleep 0.2 || true
    done
    if [ "$detached" = 1 ]; then
        echo
        echo "== detached: the job $stem keeps running (make follow NB=$stem attaches again)"
        return 0
    fi
    # The worker writes the footer of the log before it writes the final state, so the log is complete now.
    drain_log "$log"
    print_summary "$stem"
    [ "$(job_state "$stem")" = ok ]
}

cmd_stop() {
    local stem state file runner name pid waited=0
    stem="$(pick_stem job "${1:-}")"
    file="$jobs/$stem.status"
    [ -e "$file" ] || die "no job named '$stem' (see make jobs)"
    state="$(job_state "$stem")"
    if [ "$state" != running ] && [ "$state" != starting ]; then
        echo "job $stem is not running (state: $state)"
        return 0
    fi
    runner="$(key_of "$file" runner)"
    case "$runner" in
        docker:*)
            name="${runner#docker:}"
            docker stop -t 10 "$name" > /dev/null 2>&1 || true
            docker rm -f "$name" > /dev/null 2>&1 || true
            ;;
        *)
            pid="$(key_of "$file" pid)"
            if [ -n "$pid" ] && pid_alive "$pid"; then
                kill -TERM "$pid" 2> /dev/null || true
                # The worker stops GAP (after a grace period of 5 s at most) and writes its verdict.
                while pid_alive "$pid" && [ "$waited" -lt 150 ]; do
                    sleep 0.2
                    waited=$((waited + 1))
                done
                if pid_alive "$pid"; then kill -KILL "$pid" 2> /dev/null || true; fi
            fi
            ;;
    esac
    state="$(key_of "$file" state)"
    if [ "$state" = running ] || [ "$state" = starting ]; then
        update_status "$file" state=stopped "finished=$(now)" "message=stopped on request"
        printf '\n==== stopped on request ====\n' >> "$jobs/$stem.log" 2>/dev/null || true
    fi
    echo "job $stem stopped"
}

cmd_list() {
    local path stem state file started seconds detail elapsed
    if [ -z "$(job_stems)" ]; then
        echo "no background jobs (start one with: make bg NB=<notebook>)"
        return 0
    fi
    printf '%-34s %-9s %-9s %s\n' JOB STATE TIME DETAILS
    while IFS= read -r stem; do
        file="$jobs/$stem.status"
        state="$(job_state "$stem")"
        case "$state" in
            running | starting)
                started="$(key_of "$file" started)"
                elapsed="$(hms $(($(now) - ${started:-$(now)})))"
                detail="$(wc -l < "$jobs/$stem.log" 2> /dev/null || echo 0) log lines in $jobs/$stem.log"
                ;;
            ok)
                elapsed="$(key_of "$file" seconds) s"
                detail="$(key_of "$file" checks) checks passed (log: $jobs/$stem.log)"
                ;;
            *)
                seconds="$(key_of "$file" seconds)"
                elapsed="${seconds:+$seconds s}"
                detail="$(key_of "$file" message) (log: $jobs/$stem.log)"
                ;;
        esac
        printf '%-34s %-9s %-9s %s\n' "$stem" "$state" "${elapsed:--}" "$detail"
    done < <(job_stems)
}

[ $# -ge 1 ] || usage
subcommand="$1"
shift
case "$subcommand" in
    start)
        [ $# -ge 2 ] || usage
        image="$1"
        project="$2"
        shift 2
        cd "$project"
        project="$(pwd)"
        cmd_start "$image" "$@"
        ;;
    follow | stop | list)
        [ $# -ge 1 ] || usage
        project="$1"
        shift
        cd "$project"
        project="$(pwd)"
        "cmd_$subcommand" "$@"
        ;;
    *) usage ;;
esac