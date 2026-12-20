#!/usr/bin/env bash
# Vérifications avant intégration (plan accéléré §5.3) : à lancer depuis n'importe où.
#   bash tools/check/run.sh
# Code de sortie 0 seulement si toutes les étapes passent.
# Outils cherchés dans : tools/bin/ (binaires de repli), ~/.rokit/bin (Rokit), puis le PATH.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT" || exit 1
export PATH="$ROOT/tools/bin:$HOME/.rokit/bin:$PATH"

PY=""
for candidate in python python3 py; do
	if "$candidate" -c "import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)" >/dev/null 2>&1; then
		PY="$candidate"
		break
	fi
done

FAIL=0
step() {
	local name="$1"
	shift
	echo "== $name"
	if "$@"; then
		echo "   OK : $name"
	else
		echo "   ECHEC : $name"
		FAIL=$((FAIL + 1))
	fi
}

echo "== Outils"
for tool in stylua selene lune rojo; do
	if command -v "$tool" >/dev/null 2>&1; then
		echo "   $("$tool" --version 2>&1 | head -n 1)"
	else
		echo "   ECHEC : outil manquant : $tool (rokit install, ou binaire dans tools/bin/)"
		FAIL=$((FAIL + 1))
	fi
done
if [ -z "$PY" ]; then
	echo "   ECHEC : Python 3.9+ introuvable"
	exit 1
fi
echo "   $("$PY" --version 2>&1)"

step "Validation du manifeste d'assets" "$PY" tools/check/validate_assets.py
step "Génération de src/shared/Assets.luau" "$PY" tools/check/gen_assets.py
step "Tests du pipeline (Python)" "$PY" -m unittest discover -s tools/check -p "test_*.py"
step "Sources : nombres en dur hors Config, rbxassetid en dur" "$PY" tools/check/check_source.py
step "StyLua --check" stylua --check src tests
step "Selene" selene src tests
step "Tests Lune" lune run tests/run.luau
mkdir -p build
step "Rojo build" rojo build default.project.json -o build/UB.rbxlx

echo
if [ "$FAIL" -eq 0 ]; then
	echo "run.sh : toutes les vérifications passent"
	exit 0
fi
echo "run.sh : $FAIL étape(s) en échec"
exit 1
