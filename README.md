# MATLAB License Plate Recognition

A Signals and Systems computer assignment based on template matching and correlation.

| Script | What it does |
|---|---|
| `p1.m` | Reads an English plate using custom image functions |
| `p2.m` | Reads an Iranian plate using built-in functions |
| `p3.m` | Finds the plate on a car photo, then reads it |
| `p4.m` | Tracks cars in a video, shows speed (pixel/s) and plate text |
| `p5.m` | Finds an IC on a circuit board (0° and 180°) |

`train.m` and `train2.m` rebuild `TRAININGSET.mat` and `TRAININGSET2.mat`.

## Requirements

MATLAB with the Image Processing Toolbox and Computer Vision Toolbox.
The scripts use `winopen`, so parts 1–3 expect Windows.

## Running

Run a script and choose your own image or video when asked.

## Known limitations

- `p3.m` needs `blue_template.png` and `p4.m` needs `blue_template_2.png`
  (a crop of the blue strip on a plate). Neither is included.
- `train.m` and `train2.m` need the original character images, which are not
  included. `train2.m` expects them in `p2/Map Set`.
- `mysegmentation` and `myremoveobject` rely on `bwconncomp`.
- In `p4.m`, speed is overestimated after missed frames, camera shake causes
  false detections, and plate reading is unreliable on small plates.
