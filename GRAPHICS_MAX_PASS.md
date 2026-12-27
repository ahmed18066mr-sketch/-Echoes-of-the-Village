# Echoes of the Village — Graphics Detail Pass

This is an additional real-time scene/material pass layered onto the existing Godot 4 project.

## Added in this pass
- Five tileable 512x512 material sets: hospital ceramic tile, painted hospital concrete, oxidized metal, aged floor concrete, and dark rubber.
- Matching tangent-space normal maps and grayscale roughness maps for each new material set.
- Material routing so hospital floors/walls, metal fixtures, and rubber-like props receive the corresponding texture/normal/roughness set.
- Hospital ceiling cable trays and brackets, service conduits, junction boxes/status lamps, bed casters/rails/foot panels, room plaques, and ceiling air vents.
- Additional forest-floor debris, village broken timber dressing, and low-cost emergency accent lights.
- New details are visual-only where created through MeshInstance3D; they do not add collision complexity.

## Compatibility and limitations
- The project remains on the existing Godot Compatibility renderer for mobile.
- The new texture maps are 512x512 to limit memory use.
- This does not turn primitive/blockout architecture into photorealistic scanned assets, nor does it create high-detail character models, facial rigs, motion-captured animation, or full cinematic VFX.
- No Godot executable is available in the build environment, so this pass has received archive and static-file validation only. Runtime rendering, shader/import validation, Android export, and device performance remain unverified.
