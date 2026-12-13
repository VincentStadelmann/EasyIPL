# UTKA microCT analysis

The scripts in this folder implement a microCT workflow for analysing the tibial plateaus. They are currently in development and have not been fully validated.

## Workflow

1. **Init:** Define a rough ROI to limit the scan volume to the specimen.
2. **Rotate (optional):** Correct specimen tilt so the tibial plateaus are flat.
3. **Align and create an X-ray:** Align the scans anatomically and generate a pseudo-X-ray view from above. Draw ROIs around the condyles in this view.
4. **Project and flip:** Project the X-ray ROIs into the full specimen volume, intersect them with the specimen segmentation, and flip the volume and ROIs in Y for the side view.
5. **Create sub-ROIs:** Define sub-regions such as cortical bone and cartilage.
6. **Morpho:** Analyse bone and cartilage microstructure within each sub-ROI.

## Related papers

The workflow is based on methods used in these papers:

- Gatenholm, Birgitta, Carl Lindahl, Mats Brittberg, and Vincent A. Stadelmann. “Spatially Matching Morphometric Assessment of Cartilage and Subchondral Bone in Osteoarthritic Human Knee Joint with Micro-Computed Tomography.” *Bone* 120, no. November 2018 (2019): 393–402. [https://doi.org/10.1016/j.bone.2018.12.003](https://doi.org/10.1016/j.bone.2018.12.003).
- Keiser, Meret, Stefan Preiss, Stephen J. Ferguson, and Vincent A. Stadelmann. “High-Resolution microCT Analysis of Sclerotic Subchondral Bone beneath Bone-on-Bone Wear Grooves in Severe Osteoarthritis.” *Bone* 193 (April 2025): 117388. [https://doi.org/10.1016/j.bone.2024.117388](https://doi.org/10.1016/j.bone.2024.117388).
