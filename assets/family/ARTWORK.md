# Equify Family Motion — V14

All scene objects and four character models were created procedurally in Blender 4.3.2 for Equify. Their articulated joint poses are keyframed; arm/elbow/hand, thigh/knee/shoe, head and torso transforms move independently. The room contains original rounded furniture and saturated teal, coral and gold accents. The children move closer for a high five, then move apart; the parents applaud and wave.

The video is a 6-second silent loop, 96 frames at 16 fps (49 rendered poses and a reversed return without duplicated endpoint frames), encoded locally in H.264 with a JPEG first-frame poster. No image-to-video service or third-party asset was needed. The previous V13 still layers are preserved in the V13 release, not used in V14.

Recreate the scene from tools/animation/generate_family_scene_blender.py. Render using tools/animation/render_family_scene_blender.py (same EQUIFY_OUTPUT directory). The clip is packaged directly in the app.
