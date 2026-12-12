"""Precalcula los casos de demo del minijuego educativo (pantalla Aprender).

Genera 12 casos (3 por clase) desde el split Testing del Brain Tumor MRI
Dataset: copia de la imagen + su Grad-CAM superpuesto ya calculados con el
MobileNetV3 desplegado, mas las probabilidades de la IA. Todo queda en
`frontend/assets/game/` junto a un `manifest.json`, para que el juego muestre
la respuesta de la IA y su mapa de calor al instante, sin computar en caliente
ni depender del servidor durante la sustentacion.

Uso (con el entorno ML del backend):
    python ml/evaluation/prepare_game_demo.py \
        --dataset ~/Downloads/archive/Testing \
        --weights ml/models/mobilenetv3/best.pt

La seleccion es determinista: por clase se toman las imagenes de los
indices [7, 133, 301] de la lista ordenada por nombre.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
import torch
from PIL import Image

_ML_DIR = Path(__file__).resolve().parents[1]
for _candidate in (_ML_DIR, _ML_DIR / "training", _ML_DIR / "dataset", _ML_DIR / "evaluation"):
    if str(_candidate) not in sys.path:
        sys.path.insert(0, str(_candidate))

from augmentation import build_val_transform  # noqa: E402
from gradcam import compute_gradcam, load_model  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = REPO_ROOT / "frontend" / "assets" / "game" / "cases"

FOLDER_TO_KEY = {
    "glioma": "glioma",
    "meningioma": "meningioma",
    "pituitary": "pituitario",
    "notumor": "no_tumor",
}
CLASS_ORDER = ["glioma", "meningioma", "pituitario", "no_tumor"]
PICK_INDICES = [7, 133, 301]
SIZE = 512


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dataset", type=Path, required=True,
                        help="Carpeta Testing del dataset (con glioma/, meningioma/, pituitary/, notumor/)")
    parser.add_argument("--model", default="mobilenetv3")
    parser.add_argument("--weights", type=Path,
                        default=REPO_ROOT / "ml/models/mobilenetv3/best.pt")
    parser.add_argument("--per-class", type=int, default=3)
    args = parser.parse_args()

    device = torch.device("cpu")
    model, config = load_model(args.model, args.weights, device)
    from dataset.preprocessing import load_classes

    classes = load_classes()
    transform = build_val_transform(config["model"])

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    manifest: list[dict] = []
    case_no = 0
    for folder in ["glioma", "meningioma", "pituitary", "notumor"]:
        class_key = FOLDER_TO_KEY[folder]
        files = sorted((args.dataset / folder).glob("*.jpg"))
        if len(files) <= max(PICK_INDICES):
            raise SystemExit(f"Dataset incompleto en {folder}: {len(files)} imagenes")
        for idx in PICK_INDICES[: args.per_class]:
            case_no += 1
            source = files[idx]
            with Image.open(source) as image:
                rgb = image.convert("RGB")

            tensor = transform(rgb).unsqueeze(0)
            with torch.no_grad():
                probs = torch.softmax(model(tensor), dim=1).cpu().numpy()[0]
            pred_idx = int(np.argmax(probs))

            overlay, _heatmap, _gradcam_idx = compute_gradcam(
                model, config, rgb, classes, device
            )

            case_id = f"case{case_no:02d}"
            image_name = f"{case_id}.jpg"
            gradcam_name = f"{case_id}_gradcam.jpg"
            rgb.resize((SIZE, SIZE)).save(OUT_DIR / image_name, quality=90)
            overlay.resize((SIZE, SIZE)).convert("RGB").save(
                OUT_DIR / gradcam_name, quality=88
            )
            manifest.append({
                "id": case_id,
                "classKey": class_key,
                "image": f"assets/game/cases/{image_name}",
                "gradcam": f"assets/game/cases/{gradcam_name}",
                "aiLabel": classes[pred_idx],
                "aiConfidence": round(float(probs[pred_idx]), 6),
                "probabilities": {
                    name: round(float(probs[i]), 6) for i, name in enumerate(classes)
                },
                "sourceFile": source.name,
                "precomputed": True,
            })
            ok = "OK " if classes[pred_idx] == class_key else "IA!=real"
            print(f"{case_id} real={class_key:11s} ia={classes[pred_idx]:11s} "
                  f"conf={probs[pred_idx]:.3f} [{ok}] {source.name}")

    manifest_path = OUT_DIR.parent / "manifest.json"
    manifest_path.write_text(
        json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    correct = sum(1 for m in manifest if m["aiLabel"] == m["classKey"])
    print(f"\n{len(manifest)} casos -> {manifest_path}")
    print(f"La IA acierta {correct}/{len(manifest)} en estos casos de ejemplo "
          f"(seleccion determinista, no es una metrica de evaluacion).")


if __name__ == "__main__":
    main()
