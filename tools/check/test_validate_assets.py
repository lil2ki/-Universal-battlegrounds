"""Tests du pipeline d'assets (T-005 critère 5) et du contrôle des sources (critère 4).

Usage : python -m unittest discover -s tools/check -p "test_*.py"
"""

from __future__ import annotations

import copy
import json
import struct
import tempfile
import unittest
import zlib
from pathlib import Path

import check_source
import gen_assets
import validate_assets

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LIMITS = json.loads((HERE / "asset_limits.json").read_text(encoding="utf-8"))
NO_BUDGET = {"budget_total": None, "plafond_par_asset": None}

PLACEHOLDER = {
    "id": "UB_Image_Placeholder_Default",
    "type": "image",
    "fichier": None,
    "source": "studio",
    "agent": "AG-03",
    "tache": "T-005",
    "prompt_ou_script": "aucun",
    "licence": "sans objet",
    "statut": "placeholder",
    "roblox_asset_id": None,
    "placeholder": None,
    "mesures": {},
}

ICON = {
    "id": "UB_Icon_Dash_Default",
    "type": "image",
    "fichier": "assets/export/image/UB_Icon_Dash_Default.png",
    "source": "studio",
    "agent": "AG-08",
    "tache": "T-007",
    "prompt_ou_script": "Studio : icône vectorielle exportée",
    "licence": "Création originale de l'équipe",
    "statut": "produit",
    "roblox_asset_id": None,
    "placeholder": "UB_Image_Placeholder_Default",
    "mesures": {"largeur": 256, "hauteur": 256},
}


def manifest(*entries):
    return {"version": 1, "assets": [copy.deepcopy(e) for e in entries]}


def png_bytes(width: int, height: int) -> bytes:
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    chunk = b"IHDR" + ihdr
    return b"\x89PNG\r\n\x1a\n" + struct.pack(">I", len(ihdr)) + chunk + struct.pack(">I", zlib.crc32(chunk))


class ValidateAssetsTest(unittest.TestCase):
    def errors(self, data, budget=NO_BUDGET, root=ROOT):
        return validate_assets.validate_manifest(data, budget, LIMITS, root)

    def test_manifeste_du_depot_valide(self):
        data = json.loads((ROOT / "assets" / "manifest.json").read_text(encoding="utf-8"))
        budget = json.loads((ROOT / "assets" / "fal-budget.json").read_text(encoding="utf-8"))
        self.assertEqual(validate_assets.validate_manifest(data, budget, LIMITS, ROOT), [])

    def test_entree_valide_acceptee(self):
        self.assertEqual(self.errors(manifest(PLACEHOLDER, ICON)), [])

    def test_entree_incomplete_rejetee(self):
        incomplete = copy.deepcopy(ICON)
        del incomplete["licence"]
        del incomplete["prompt_ou_script"]
        errors = self.errors(manifest(PLACEHOLDER, incomplete))
        self.assertTrue(any("champs manquants" in e and "licence" in e for e in errors), errors)

    def test_champ_vide_rejete(self):
        entry = dict(ICON, licence="  ")
        self.assertTrue(any("licence" in e for e in self.errors(manifest(PLACEHOLDER, entry))))

    def test_mesures_manquantes_rejetees(self):
        entry = dict(ICON, mesures={})
        self.assertTrue(any("largeur" in e for e in self.errors(manifest(PLACEHOLDER, entry))))

    def test_nom_hors_convention(self):
        entry = dict(ICON, id="icon dash", fichier="assets/export/image/icon dash.png")
        self.assertTrue(any("convention" in e for e in self.errors(manifest(PLACEHOLDER, entry))))

    def test_type_incoherent_avec_prefixe(self):
        entry = dict(ICON, id="UB_Sfx_Dash_Default", fichier="assets/export/image/UB_Sfx_Dash_Default.png")
        self.assertTrue(any("incohérent" in e for e in self.errors(manifest(PLACEHOLDER, entry))))

    def test_texture_trop_grande(self):
        entry = dict(ICON, mesures={"largeur": 2048, "hauteur": 2048})
        self.assertTrue(any("> 1024" in e for e in self.errors(manifest(PLACEHOLDER, entry))))

    def test_taille_png_reelle_controlee(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            target = root / ICON["fichier"]
            target.parent.mkdir(parents=True)
            target.write_bytes(png_bytes(2048, 256))
            errors = self.errors(manifest(PLACEHOLDER, ICON), root=root)
        self.assertTrue(any("fichier 2048x256" in e for e in errors), errors)

    def test_mesh_triangles_et_echelle(self):
        mesh = {
            **ICON,
            "id": "UB_Mesh_Statue_Default",
            "type": "mesh",
            "fichier": "assets/export/mesh/UB_Mesh_Statue_Default.fbx",
            "placeholder": None,
            "roblox_asset_id": 123,
            "mesures": {"triangles": 50000, "dimensions_studs": [10, 2000, 10]},
        }
        errors = self.errors(manifest(PLACEHOLDER, mesh))
        self.assertTrue(any("triangles" in e for e in errors), errors)
        self.assertTrue(any("échelle" in e for e in errors), errors)

    def test_audio_format_et_duree(self):
        sound = {
            **ICON,
            "id": "UB_Sfx_Hit_Light",
            "type": "audio",
            "fichier": "assets/export/audio/UB_Sfx_Hit_Light.wav",
            "placeholder": None,
            "roblox_asset_id": 5,
            "mesures": {"duree_s": 42},
        }
        errors = self.errors(manifest(PLACEHOLDER, sound))
        self.assertTrue(any("extension" in e for e in errors), errors)
        self.assertTrue(any("durée" in e for e in errors), errors)

    def test_placeholder_obligatoire_et_meme_type(self):
        no_ref = dict(ICON, placeholder=None)
        self.assertTrue(any("placeholder" in e for e in self.errors(manifest(PLACEHOLDER, no_ref))))

    def test_publie_sans_id_rejete(self):
        entry = dict(ICON, statut="publie")
        self.assertTrue(any("publie sans roblox_asset_id" in e for e in self.errors(manifest(PLACEHOLDER, entry))))

    def test_fal_sans_budget_rejete(self):
        entry = dict(ICON, source="fal", cout_usd=0.5)
        self.assertTrue(any("budget_total" in e for e in self.errors(manifest(PLACEHOLDER, entry))))
        ok_budget = {"budget_total": 10, "plafond_par_asset": 1}
        self.assertEqual(self.errors(manifest(PLACEHOLDER, entry), budget=ok_budget), [])

    def test_id_en_double(self):
        self.assertTrue(any("double" in e for e in self.errors(manifest(PLACEHOLDER, ICON, ICON))))


class GenAssetsTest(unittest.TestCase):
    def test_placeholder_et_publie(self):
        published = dict(ICON, id="UB_Icon_Heavy_Default", roblox_asset_id=987, statut="publie")
        text = gen_assets.render(manifest(PLACEHOLDER, ICON, published))
        self.assertIn('UB_Icon_Dash_Default = "",', text)
        self.assertIn('UB_Icon_Heavy_Default = "rbxassetid://987",', text)

    def test_fichier_genere_a_jour(self):
        self.assertEqual(gen_assets.main(["--check"]), 0)


class CheckSourceTest(unittest.TestCase):
    def test_nombre_en_dur_detecte_hors_config(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "src/server").mkdir(parents=True)
            (root / "src/shared/Config").mkdir(parents=True)
            bad = root / "src/server/Bad.luau"
            bad.write_text('local DAMAGE = 14 -- 99 en commentaire\nlocal s = "42"\nlocal x = 0\n', encoding="utf-8")
            (root / "src/shared/Config/Combat.luau").write_text("return { Damage = 14 }\n", encoding="utf-8")
            errors = check_source.check_file(bad, Path("src/server/Bad.luau"))
            config_errors = check_source.check_file(
                root / "src/shared/Config/Combat.luau", Path("src/shared/Config/Combat.luau")
            )
        self.assertEqual(len(errors), 1, errors)
        self.assertIn("'14'", errors[0])
        self.assertEqual(config_errors, [])

    def test_rbxassetid_en_dur_detecte(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "Ui.luau"
            path.write_text('local img = "rbxassetid://123"\n', encoding="utf-8")
            errors = check_source.check_file(path, Path("src/client/Ui.luau"))
        self.assertTrue(any("rbxassetid" in e for e in errors), errors)


if __name__ == "__main__":
    unittest.main()
