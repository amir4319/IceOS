# IceExplorer

IceExplorer is an AOSP Java prototype for user-selected file access.

## Implemented
- Select a folder through Android Storage Access Framework.
- Persist the document-tree permission when the provider supports it.
- Select and open a file through the system document picker.
- Browse the selected folder and its subfolders; switch sorting by name, size, or last-modified time; the selected sort mode is remembered.
- Create folders, rename items, copy or move items into the current folder, and delete items after an explicit confirmation.
- Open files with an installed viewer, navigate back to the previous folder, and show basic file sizes.
- Search the current folder by name, display file sizes, the selected URI, and a small in-session recent list.

## Privacy and limitations
- It does not request broad storage permissions or scan the device.
- It is a starter UI, not yet a full file manager: thumbnails, recursive search, persistent recent history, multi-select operations, and multi-pane desktop navigation are not implemented. Copy/move support depends on the selected document provider.
- It has not yet been compiled against AOSP or tested on the ThinkPad T530.
- Add `IceExplorer` to `PRODUCT_PACKAGES` only after a real IceOS product configuration exists.
