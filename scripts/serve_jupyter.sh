#!/usr/bin/env bash
# JupyterLab or the classic Jupyter Notebook is served from the Docker image, and its link is reported.
#
# Usage:
#   serve_jupyter.sh start IMAGE lab|notebook FIRST_PORT PROJECT_DIR
#   serve_jupyter.sh url   IMAGE PROJECT_DIR
#   serve_jupyter.sh stop  IMAGE PROJECT_DIR
#   serve_jupyter.sh logs  IMAGE PROJECT_DIR
#
# start: The server is started in a container in the background (with JUPYTER_FOREGROUND=1 it
#        stays in the terminal instead). The first free local port from FIRST_PORT (up to 50
#        ports further) is used, so that other containers or servers on the machine do not
#        interfere. That port is used inside the container as well, so that every address that
#        Jupyter prints in its log is the one that is reachable from the host. The login token
#        is generated here and passed to Jupyter, so that the complete link is known. The
#        server listens on 127.0.0.1 only, the project directory is mounted at /work, and the
#        container runs with the uid and gid of the invoking user, so that the files that are
#        written are not owned by root.
# url:   The links (with the token) of the servers of this project that are running are printed.
# stop:  The servers of this project that are running are stopped.
# logs:  The last lines of the log of every running server of this project are shown.
#
# The containers are named after the image, the mode and a checksum of the project directory, so
# that copies of the project in other directories never see each other's servers. The link is
# stored in the label "diagonal.url" of the container. The script is called by `make jupyter`,
# `make notebook`, `make url`, `make stop` and `make logs`.
set -euo pipefail

usage() {
    echo "usage: $0 start IMAGE lab|notebook FIRST_PORT PROJECT_DIR" >&2
    echo "       $0 url|stop|logs IMAGE PROJECT_DIR" >&2
    exit 2
}

title_of() {
    case "$1" in
        lab) echo "JupyterLab" ;;
        notebook) echo "Jupyter Notebook" ;;
    esac
}

# container_name IMAGE MODE PROJECT_DIR
container_name() {
    local base="${1%%:*}" mode="$2" sum
    sum="$(printf '%s' "$3" | cksum | cut -d' ' -f1)"
    echo "${base}-${mode}-${sum}"
}

is_running() {
    [ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null || true)" = "true" ]
}

link_of() {
    docker inspect -f '{{index .Config.Labels "diagonal.url"}}' "$1"
}

# for_running_servers IMAGE PROJECT_DIR ACTION: ACTION is called as `ACTION mode name` for every
# server of the project that is running; the number of servers is stored in `found`.
found=0
for_running_servers() {
    local mode name
    found=0
    for mode in lab notebook; do
        name="$(container_name "$1" "${mode}" "$2")"
        if is_running "${name}"; then
            found=$((found + 1))
            "$3" "${mode}" "${name}"
        fi
    done
}

show_link() { echo "$(title_of "$1"): $(link_of "$2")"; }
stop_server() {
    docker stop -t 5 "$2" >/dev/null
    docker rm "$2" >/dev/null 2>&1 || true
    echo "$(title_of "$1") stopped ($2)"
}
show_logs() { echo "==== $(title_of "$1") ($2)"; docker logs --tail 200 "$2" 2>&1; }

start() {
    local image="$1" mode="$2" first="$3" project="$4"
    local name title last port token url path
    case "${mode}" in
        lab) title="JupyterLab"; path="lab" ;;
        notebook) title="Jupyter Notebook"; path="tree" ;;
        *) echo "error: unknown mode '${mode}' (expected 'lab' or 'notebook')" >&2; exit 2 ;;
    esac
    name="$(container_name "${image}" "${mode}" "${project}")"

    if is_running "${name}"; then
        echo "${title} is already running for this project:"
        echo "  $(link_of "${name}")"
        echo "(stop it with \`make stop\`)"
        return 0
    fi

    last=$((first + 50))
    port="${first}"
    while (echo > "/dev/tcp/127.0.0.1/${port}") >/dev/null 2>&1; do
        echo "port ${port} is in use, trying $((port + 1))"
        port=$((port + 1))
        if [ "${port}" -gt "${last}" ]; then
            echo "error: no free port between ${first} and ${last}" >&2
            exit 1
        fi
    done
    token="$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')"
    url="http://127.0.0.1:${port}/${path}?token=${token}"

    local command
    if [ "${mode}" = "lab" ]; then
        command=(jupyter lab "--ServerApp.root_dir=/work" "--ServerApp.custom_display_url=http://127.0.0.1:${port}")
    else
        command=(jupyter notebook "--notebook-dir=/work" "--NotebookApp.custom_display_url=http://127.0.0.1:${port}")
    fi
    local options=(--init --ulimit core=0 --name "${name}"
        -p "127.0.0.1:${port}:${port}"
        -u "$(id -u):$(id -g)" -e HOME=/tmp -e "JUPYTER_TOKEN=${token}"
        --label "diagonal.url=${url}"
        -v "${project}":/work -w /work)
    local server=("${image}" "${command[@]}" --ip=0.0.0.0 "--port=${port}" --no-browser)

    # A stopped container of an earlier run (for example after a crash) would block the name.
    docker rm -f "${name}" >/dev/null 2>&1 || true

    if [ "${JUPYTER_FOREGROUND:-0}" = "1" ]; then
        echo "${title} is served at the following link (the same link is shown by \`make url\` from another terminal):"
        echo "  ${url}"
        exec docker run --rm -it "${options[@]}" "${server[@]}"
    fi

    # In the background the container is kept (no --rm) until it is stopped, so that its log
    # can still be read when the start fails.
    docker run -d "${options[@]}" "${server[@]}" >/dev/null
    echo "starting ${title} ..."
    local tries=0
    until docker logs "${name}" 2>&1 | grep -q "is running at"; do
        if ! is_running "${name}"; then
            echo "error: the container stopped while ${title} was starting; its log follows" >&2
            docker logs --tail 50 "${name}" >&2 || true
            docker rm -f "${name}" >/dev/null 2>&1 || true
            exit 1
        fi
        tries=$((tries + 1))
        if [ "${tries}" -gt 120 ]; then
            echo "warning: ${title} did not report that it was ready within 60 s (see \`make logs\`)" >&2
            break
        fi
        sleep 0.5
    done
    echo "${title} is running. Open this link in the browser:"
    echo "  ${url}"
    echo "The link is shown again by \`make url\`; the log by \`make logs\`; the server is stopped by \`make stop\`."
}

[ "$#" -ge 1 ] || usage
subcommand="$1"
shift
case "${subcommand}" in
    start)
        [ "$#" -eq 4 ] || usage
        start "$1" "$2" "$3" "$4"
        ;;
    url)
        [ "$#" -eq 2 ] || usage
        for_running_servers "$1" "$2" show_link
        if [ "${found}" -eq 0 ]; then
            echo "no Jupyter server is running for this project (start one with \`make jupyter\`)" >&2
            exit 1
        fi
        ;;
    stop)
        [ "$#" -eq 2 ] || usage
        for_running_servers "$1" "$2" stop_server
        [ "${found}" -gt 0 ] || echo "no Jupyter server is running for this project"
        ;;
    logs)
        [ "$#" -eq 2 ] || usage
        for_running_servers "$1" "$2" show_logs
        [ "${found}" -gt 0 ] || echo "no Jupyter server is running for this project"
        ;;
    *)
        usage
        ;;
esac
