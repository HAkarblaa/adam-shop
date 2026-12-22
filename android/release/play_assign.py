"""Put an already uploaded versionCode on a testing track as a DRAFT release. No upload, never publishes."""
import sys
from google.oauth2 import service_account
from googleapiclient.discovery import build

key, package, track, version_code, version_name = sys.argv[1:6]
if track == 'production':
    sys.exit('Refusing production: the owner promotes releases to production in Play Console.')
creds = service_account.Credentials.from_service_account_file(key, scopes=['https://www.googleapis.com/auth/androidpublisher'])
play = build('androidpublisher', 'v3', credentials=creds, cache_discovery=False)
edit = play.edits().insert(packageName=package, body={}).execute()['id']
known = {str(b['versionCode']) for b in play.edits().bundles().list(packageName=package, editId=edit).execute().get('bundles', [])}
if version_code not in known:
    sys.exit('versionCode %s is not uploaded yet; run release.sh --upload instead.' % version_code)
play.edits().tracks().update(packageName=package, editId=edit, track=track, body={'track': track, 'releases': [{
    'name': '%s (%s)' % (version_name, version_code), 'versionCodes': [version_code], 'status': 'draft',
    'releaseNotes': [{'language': 'ar', 'text': 'نسخة آدم شوب الأولى.'}]}]}).execute()
play.edits().commit(packageName=package, editId=edit).execute()
print('Draft release %s (%s) is now on the %s track. Review and roll it out in Play Console.' % (version_name, version_code, track))
