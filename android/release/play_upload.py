"""Upload an app bundle to Google Play as a DRAFT release on a testing track. Never publishes."""
import sys
from google.oauth2 import service_account
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

key, package, bundle, track, version_code, version_name = sys.argv[1:7]
if track == 'production':
    sys.exit('Refusing production: upload to a testing track; the owner promotes it in Play Console.')
creds = service_account.Credentials.from_service_account_file(key, scopes=['https://www.googleapis.com/auth/androidpublisher'])
play = build('androidpublisher', 'v3', credentials=creds, cache_discovery=False)
edit = play.edits().insert(packageName=package, body={}).execute()['id']
# Play only lets users upgrade to a higher versionCode than any bundle it already has.
existing = [int(b['versionCode']) for b in play.edits().bundles().list(packageName=package, editId=edit).execute().get('bundles', [])]
if existing and int(version_code) <= max(existing):
    sys.exit('versionCode %s is not higher than %d, already on Play. Set versionCode to %d or more in app/build.gradle.'
             % (version_code, max(existing), max(existing) + 1))
uploaded = play.edits().bundles().upload(packageName=package, editId=edit,
    media_body=MediaFileUpload(bundle, mimetype='application/octet-stream', resumable=True)).execute()
if str(uploaded['versionCode']) != version_code:
    sys.exit('Uploaded versionCode %s does not match %s; edit not committed.' % (uploaded['versionCode'], version_code))
play.edits().tracks().update(packageName=package, editId=edit, track=track, body={'track': track, 'releases': [{
    'name': '%s (%s)' % (version_name, version_code), 'versionCodes': [version_code], 'status': 'draft',
    'releaseNotes': [{'language': 'ar', 'text': 'نسخة آدم شوب الأولى.'}]}]}).execute()
play.edits().commit(packageName=package, editId=edit).execute()
print('Draft release %s (%s) is on the %s track. Review and roll it out in Play Console.' % (version_name, version_code, track))
