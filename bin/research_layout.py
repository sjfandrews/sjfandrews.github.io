# /// script
# requires-python = ">=3.11,<3.12"
# dependencies = ["numpy==2.4.6", "scikit-learn==1.9.1"]
# ///
"""Project all papers together. The reference map determines orientation only."""

import json
import sys

import numpy as np
from sklearn.manifold import TSNE


def spread(unit, lower, upper, gap):
    """Separate overlapping dots and leave room for the outer density contours."""
    points = lower + unit * (np.array(upper) - lower)
    for _ in range(150):
        delta = points[:, None] - points
        distance = np.linalg.norm(delta, axis=2)
        if np.min(distance + np.eye(len(points)) * gap) >= gap - .01:
            break
        force = np.maximum(gap / np.maximum(distance, 1e-9) - 1, 0)
        points += .44 * (delta * force[:, :, None]).sum(axis=1)
        np.clip(points, lower, upper, out=points)
    return points.round(2).tolist()


# Match the theme pull relative to SPECTER3-Large fifth-neighbour distances.
def project(papers, grey, weight=.38275255137404074):
    keys = sorted(papers)
    rows = [papers[d] for d in keys]
    vectors = np.array([p["vector"] for p in rows])
    themes = np.array([p["theme"] for p in rows])
    # A small theme coordinate helps keep related methods together. Grey papers
    # get no group coordinate. Never use these coordinates to predict a theme.
    if weight:
        vectors = np.column_stack((vectors, weight * np.eye(grey + 1)[themes, :grey]))
    plane = TSNE(perplexity=min(15, len(keys) - 1), init="pca", random_state=21,
                 learning_rate="auto").fit_transform(vectors)
    known = [i for i, p in enumerate(rows) if p.get("xy")]
    if len(known) >= 3:
        ref = np.array([rows[i]["xy"] for i in known])
        anchors = plane[known]
        u, _, v = np.linalg.svd((anchors - anchors.mean(0)).T @ (ref - ref.mean(0)))
        plane = plane @ (u @ v)
    unit = (plane - plane.min(0)) / np.maximum(np.ptp(plane, axis=0), 1e-9)
    # A deterministic offset also separates papers with identical embeddings.
    unit += np.random.default_rng(21).normal(0, 1e-6, unit.shape)
    wide = spread(unit, [76, 74], [924, 538], 29)
    tall = spread(np.column_stack((unit[:, 1], 1 - unit[:, 0])), [53, 55], [387, 731], 30)
    return {d: {"xy": a, "mobile": b} for d, a, b in zip(keys, wide, tall)}


if __name__ == "__main__":
    json.dump(project(**json.load(sys.stdin)), sys.stdout, allow_nan=False)
