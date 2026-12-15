from pathlib import Path
import re, plistlib
p=Path('android/app/src/main/AndroidManifest.xml')
if p.exists():
    s=p.read_text(encoding='utf-8')
    s=re.sub(r'android:label="[^"]*"','android:label="Equify"',s,count=1)
    if 'android.permission.INTERNET' not in s:
        s=s.replace('<application', '<uses-permission android:name="android.permission.INTERNET" />\n    <application', 1)
    p.write_text(s,encoding='utf-8')
p=Path('ios/Runner/Info.plist')
if p.exists():
    with p.open('rb') as f: data=plistlib.load(f)
    data['CFBundleDisplayName']='Equify'
    data['CFBundleName']='Equify'
    data['NSCameraUsageDescription']='Prendre une preuve photo facultative de la corvée.'
    data['NSPhotoLibraryUsageDescription']='Choisir une preuve photo facultative de la corvée.'
    with p.open('wb') as f: plistlib.dump(data,f,sort_keys=False)

import json
import xml.etree.ElementTree as ET
p=Path('android/app/src/main/AndroidManifest.xml')
if p.exists():
    s=p.read_text(encoding='utf-8')
    if 'android.permission.POST_NOTIFICATIONS' not in s:
        s=s.replace('<application', '<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />\n    <application', 1)
    if 'firebase_messaging_auto_init_enabled' not in s:
        s=s.replace('<activity', '<meta-data android:name="firebase_messaging_auto_init_enabled" android:value="false" />\n        <activity', 1)
    p.write_text(s,encoding='utf-8')
    cfg=Path('android/app/google-services.json')
    out=Path('android/app/src/main/res/values/equify_firebase.xml')
    if cfg.exists():
        data=json.loads(cfg.read_text())
        client=next(c for c in data['client'] if c['client_info']['android_client_info']['package_name']=='com.equifyapp.equify')
        project=data['project_info']
        values={'google_app_id':client['client_info']['mobilesdk_app_id'],
                'gcm_defaultSenderId':project['project_number'],
                'google_api_key':client['api_key'][0]['current_key'],
                'project_id':project['project_id']}
        if project.get('storage_bucket'): values['google_storage_bucket']=project['storage_bucket']
        root=ET.Element('resources')
        for key,value in values.items(): ET.SubElement(root,'string',name=key,translatable='false').text=value
        out.parent.mkdir(parents=True,exist_ok=True)
        ET.ElementTree(root).write(out,encoding='utf-8',xml_declaration=True)
    elif out.exists():
        out.unlink()
