# IceExplorer

IceExplorer is an AOSP Java prototype for user-selected file access.

## Implemented
- Select a folder through Android Storage Access Framework.
- Persist the document-tree permission when the provider supports it.
- Select and open a file through the system document picker.
- Display the selected URI and a small in-session recent list.

## Privacy and limitations
- It does not request broad storage permissions or scan the device.
- It is a starter UI, not yet a full file manager: folder contents, copy/move/rename/delete, thumbnails, search, and multi-pane desktop navigation are not implemented.
- It has not yet been compiled against AOSP or tested on the ThinkPad T530.
- Add `IceExplorer` to `PRODUCT_PACKAGES` only after a real IceOS product configuration exists.
