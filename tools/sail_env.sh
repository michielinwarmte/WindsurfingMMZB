#!/usr/bin/env bash
# Runs the slalom AI's 2D training world (tools/sail_env/, tactics_sim_plan.md) with its own Python.
#
#   tools/sail_env.sh setup                 make the Python environment (once per PC; needs Python 3.12)
#   tools/sail_env.sh check                 which device trains, and the versions
#   tools/sail_env.sh test [pytest options] sail-env's own tests (over 10 minutes on a 4-core PC)
#   tools/sail_env.sh train <config.yaml>   train (the path from tools/sail_env/, e.g. configs/solo_staged.yaml)
#   tools/sail_env.sh python <args>         anything else with that Python, from tools/sail_env/
#
# The environment lives outside the repository: $SAIL_ENV_VENV if set, else a folder venv-sail next to the
# repository on Windows (a short path: some packages hold file names too long for Windows otherwise), else
# ~/.local/venvs/sail_env. The versions are pinned in tools/sail_env/requirements-lock.txt.
set -euo pipefail
source "$(dirname "$0")/common.sh"

fork="$REPO_ROOT/tools/sail_env"
windows=0
[[ "$(uname -s)" == MINGW* || "$(uname -s)" == MSYS* ]] && windows=1
if [[ $windows == 1 ]]; then
	venv="${SAIL_ENV_VENV:-$(dirname "$REPO_ROOT")/venv-sail}"
	python="$venv/Scripts/python.exe"
else
	venv="${SAIL_ENV_VENV:-$HOME/.local/venvs/sail_env}"
	python="$venv/bin/python"
fi

command="${1:-check}"
[[ $# -gt 0 ]] && shift

if [[ "$command" == setup ]]; then
	if [[ ! -x "$python" ]]; then
		if [[ $windows == 1 ]]; then
			base="${PYTHON312:-$LOCALAPPDATA/Programs/Python/Python312/python.exe}"
		else
			base="${PYTHON312:-python3.12}"
		fi
		"$base" -m venv "$venv"
	fi
	# On a Linux PC with an NVIDIA card: tools/sail_env.sh python -m pip install "jax[cuda12]" afterwards.
	"$python" -m pip install --no-cache-dir -r "$fork/requirements-lock.txt"
	"$python" -m pip install --no-cache-dir --no-deps -e "$fork"
fi
if [[ ! -x "$python" ]]; then
	echo "No Python for the training world at $venv. Run: tools/sail_env.sh setup" >&2
	exit 1
fi

cd "$fork"
case "$command" in
	setup | check) "$python" -c "import sys, jax, flax, sail_env; print('python', sys.version.split()[0], '| jax', jax.__version__, '| flax', flax.__version__, '|', jax.devices())" ;;
	test) "$python" -m pytest -q "$@" ;;
	train) "$python" -m sail_env.train.run "$@" ;;
	python) "$python" "$@" ;;
	*) echo "Unknown command '$command'. See the top of tools/sail_env.sh." >&2; exit 2 ;;
esac
