# Bill Report (Android)

Site measurement and billing app. Bills are saved on the phone only.

## Get the APK (no software to install)

1. On github.com, create a new **private** repository.
2. Upload everything in this folder. Check that the hidden `.github` folder
   was uploaded too. If not, create the file
   `.github/workflows/build-apk.yml` by hand and paste its contents.
3. Open **Settings > Secrets and variables > Actions > New repository secret**.
   Add `KEYSTORE_BASE64` and `KEYSTORE_PASSWORD` using the values in the
   separate signing file. Never upload that file to the repository.
4. Open **Actions > Build APK > Run workflow**. Wait for the green tick.
5. Download **bill-report-apk**, unzip it, and install the APK on your phone.

Keep the signing file safe. Without the same key, a new version cannot be
installed over the old one, and uninstalling deletes your saved bills.

## How to use

- **New bill**: customer, site, bill number. Your name and phone are saved once.
- **+ Group**: tap a ready name or type one. Hold a group tab to edit or delete it.
- **Type** like `1'6''*10'*4`, then **Add**. Tap a row to change it.
- **Mic**: say for example "பத்து அடி இன்டு பன்னிரண்டு அடி", check it, then add.
- **PDF icon**: preview, print or share on WhatsApp.
- Hold a bill on the home screen to edit, duplicate or delete it.

## Limits

- Voice uses the phone's speech service and may need internet.
- Tamil text typed as a name may not display correctly inside the PDF.
- There is no backup yet. Share the PDF of important bills.

## Test on your phone

- [ ] A bill is still there after closing and reopening the app.
- [ ] `1'6''*10'*4` gives 60.00 sqft.
- [ ] A Deduct group lowers the net amount.
- [ ] Voice works in Tamil and English.
- [ ] The PDF opens in WhatsApp with the correct total.
- [ ] The keypad fits your screen without cut-off keys.
