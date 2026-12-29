"""Radial corrections for the two secondary heads in the primary hair frames.
Run in the review project with NORTH_QA_PROOF set to an external folder.
Both outputs and CPU working sets stay outside of the project.
"""
import base64
import json

import numpy as np

from groom import Skin, dest, dir3, polarhair, skins


def main():
    result = {"width": 104, "height": 53, "phi": 2.76, "targets": []}
    angles = ((np.arange(512) + 0.5) / 512.0 - 0.5) * (2.0 * np.pi)
    line = polarhair(angles).astype("<f2")
    result["line"] = base64.b64encode(line.tobytes()).decode("ascii")
    for source, name in zip(skins, ("chuan", "lan")):
        target = Skin(name)
        az = np.arange(source.p)[:, None] * 2.0 * np.pi / source.p
        polar = np.linspace(0.0, 2.76, source.r)[None, :]
        ray = dir3(az, polar)
        mask = polar <= polarhair((az + np.pi) % (2 * np.pi) - np.pi)
        raw = target.grid - source.grid
        # Only the scalp can move a hair root. Exclude projections
        # through the cheek or over the helix from this displacement.
        falloff = np.clip(1 - (polar - polarhair((az + np.pi) % (2 * np.pi) - np.pi)) / 0.211, 0, 1)
        clamp = np.minimum(np.maximum(raw, -0.078), 0.048)
        delta = (clamp * falloff).astype("<f2")
        mm = np.linalg.norm(ray * source.axis, axis=-1)
        error = np.abs(delta - raw) * mm
        print(name, "rays", int(mask.sum()), "before mm", np.percentile(np.abs(raw * mm)[mask], [50, 95, 99, 100]))
        print("after mm", np.percentile(error[mask], [50, 95, 99, 100]))
        result["targets"].append(base64.b64encode(delta.T.copy().tobytes()).decode("ascii"))
    (dest / "hair_contact.json").write_text(json.dumps(result, separators=(",", ":")) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
