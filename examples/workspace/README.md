# Gmail, Sheets and Drive

Three programs on a user's Google Workspace data, with the credentials
[../workspace_login](../workspace_login/) saves (a user's consent; see
[doc/authentication.md](../../doc/authentication.md), "Google
Workspace"). The bindings are generated in this project by `gcloud-gen`,
each with the methods its program calls (see
[doc/generating.md](../../doc/generating.md)): Gmail
([gmail.methods](gmail.methods)), Sheets ([sheets.methods](sheets.methods))
and Drive ([drive.methods](drive.methods)), from the pruned Discovery
documents committed beside them, as the one-module libraries `gmail`,
`sheets` and `drive`. With `gcloud-gen`, `gcloud-lwt`,
`gcloud-auth-consent` and `openapi-lwt-curl` installed:

```sh
dune exec ./gmail_messages.exe -- CREDENTIALS_FILE list "is:unread"
dune exec ./sheets_values.exe -- CREDENTIALS_FILE get SPREADSHEET_ID "Sheet1!A1:C10"
dune exec ./drive_files.exe -- CREDENTIALS_FILE ls
```

After changing a methods file (`gcloud-gen --list-methods --fetch gmail
v1` lists the ids), fetch its pruned document again:

```sh
gcloud-gen --fetch gmail v1 --methods gmail.methods
gcloud-gen --fetch sheets v4 --methods sheets.methods
gcloud-gen --fetch drive v3 --methods drive.methods
```

`gmail.v1.json`, `sheets.v4.json` and `drive.v3.json` are Google's
Discovery documents (Apache License 2.0, from
`googleapis/discovery-artifact-manager`), pruned.
