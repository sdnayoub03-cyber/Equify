import bpy,os
s=bpy.context.scene
s.render.resolution_x=640;s.render.resolution_y=360
s.eevee.taa_render_samples=8
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGB'
s.render.image_settings.compression=15
# Maintain polished old-fashioned 3D/clay animation aesthetic at a compact mobile resolution.
s.view_settings.look='AgX - Medium High Contrast'
output=os.environ.get('EQUIFY_OUTPUT','/tmp/equify_v14')
os.makedirs(os.path.join(output,'frames'),exist_ok=True)
s.render.filepath=os.path.join(output,'frames','')
s.frame_start=1;s.frame_end=49
bpy.ops.render.render(animation=True)
