#!/usr/bin/env bash
# Install DevOps tools on Ubuntu / Debian. Run as your regular user.
# Django uses an isolated environment: ~/.venvs/dev-tools.
set -Eeuo pipefail
export LC_ALL=C
trap 'printf "ERROR: command failed at line %s.\n" "$LINENO" >&2' ERR

die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

[[ -r /etc/os-release ]] || die 'This script requires Ubuntu or Debian.'
# shellcheck source=/dev/null
source /etc/os-release
case "${ID:-}" in
    ubuntu|debian) ;;
    *) die 'Only Ubuntu and Debian are supported.' ;;
esac

sudo_cmd=()
if (( EUID != 0 )); then
    command -v sudo >/dev/null 2>&1 || die 'Install sudo or run as root.'
    sudo_cmd=(sudo)
fi

apt_updated=false
install_packages() {
    if [[ "$apt_updated" == false ]]; then
        "${sudo_cmd[@]}" apt-get update
        apt_updated=true
    fi
    "${sudo_cmd[@]}" apt-get install -y "$@"
}

if command -v docker >/dev/null 2>&1 && docker --version >/dev/null 2>&1; then
    printf 'Docker is already installed.\n'
else
    install_packages docker.io
fi

if docker compose version >/dev/null 2>&1; then
    printf 'Docker Compose plugin is already installed.\n'
elif command -v docker-compose >/dev/null 2>&1 && docker-compose --version >/dev/null 2>&1; then
    printf 'Docker Compose standalone is already installed.\n'
else
    # Refresh metadata before selecting the package available in this release.
    if [[ "$apt_updated" == false ]]; then
        "${sudo_cmd[@]}" apt-get update
        apt_updated=true
    fi
    compose_package=''
    for package in docker-compose-v2 docker-compose; do
        candidate=$(apt-cache policy "$package" | awk '/Candidate:/ {print $2}')
        if [[ -n "$candidate" && "$candidate" != '(none)' ]]; then
            compose_package=$package
            break
        fi
    done
    [[ -n "$compose_package" ]] || die 'No Docker Compose package available. Check enabled APT repositories.'
    install_packages "$compose_package"
fi

python_is_supported() {
    command -v python3 >/dev/null 2>&1 &&
        python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)'
}

if python_is_supported; then
    printf 'Python 3.9 or newer is already installed.\n'
else
    install_packages python3
    python_is_supported || die 'APT did not provide Python >= 3.9. Use a newer Ubuntu / Debian release.'
fi

django_python=python3
venv_dir="${HOME}/.venvs/dev-tools"
if python3 -m django --version >/dev/null 2>&1; then
    printf 'Django is already available to Python.\n'
else
    if [[ ! -x "$venv_dir/bin/python" ]]; then
        # The distro venv package supplies pip without modifying system Python.
        install_packages python3-venv
        python3 -m venv "$venv_dir"
    fi
    django_python="$venv_dir/bin/python"
    "$django_python" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' ||
        die "Existing environment $venv_dir requires Python >= 3.9."
    if "$django_python" -m django --version >/dev/null 2>&1; then
        printf 'Django is already installed in %s.\n' "$venv_dir"
    else
        if ! "$django_python" -m pip --version >/dev/null 2>&1; then
            "$django_python" -m ensurepip
        fi
        "$django_python" -m pip install Django
    fi
    printf 'Activate Django environment: source "%s/bin/activate"\n' "$venv_dir"
fi

# Start the local Docker service only if the daemon is not already reachable.
if ! "${sudo_cmd[@]}" docker info >/dev/null 2>&1; then
    if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
        "${sudo_cmd[@]}" systemctl enable --now docker
    elif command -v service >/dev/null 2>&1; then
        "${sudo_cmd[@]}" service docker start
    else
        die 'Start the Docker daemon manually, then rerun this script.'
    fi
fi

printf '\nInstalled versions:\n'
docker --version
if docker compose version >/dev/null 2>&1; then
    docker compose version
else
    docker-compose --version
fi
python3 --version
"$django_python" -m django --version
"${sudo_cmd[@]}" docker info >/dev/null
printf '\nDevOps tools are ready. Docker may require sudo for your user.\n'
