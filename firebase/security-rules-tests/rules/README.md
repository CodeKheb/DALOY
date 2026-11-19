# Supply the exact published rules

The workspace did not contain the current published Realtime Database rules. This project intentionally does not contain substitute rules.

1. In Firebase Console, open the DALOY project and select **Realtime Database → Rules**.
2. Copy the complete currently published JSON rules text without editing it.
3. Save it locally as `rules/database.rules.json` in this project folder.
4. Keep that local copy private and out of version control. The filename is ignored by Git.
5. Run `npm test`. The script checks the rules file and always launches only the local database emulator with the `demo-daloy-rtdb-rules-tests` project ID.

Never use a production project ID, Firebase credentials, `firebase deploy`, or an SDK configured for the live database with this harness. The tests use synthetic fixture UIDs and the local emulator only.

The JSON path must contain the rules object, not an exported database data dump. If your console only provides a `.rules` file, rename a copy to `database.rules.json`; do not change its contents.
