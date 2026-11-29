# F1 implementation plan

The homepage runs on Next.js with Payload v3 and the SQLite adapter. Add a Todos
collection plus a generated migration. Share normalized title validation between
the UI and server mutations. Keep Payload writes on the server and return a
serialized todo or a displayable error. The client updates its list after each
successful action without a document reload. Query the server on each full load.

## Checks

Unit cases cover trimming, an empty title and the 200-character maximum. The
desktop and phone journeys cover empty state, validation, adding by Enter and
button, order, completion, reopening, deletion and reload persistence.
