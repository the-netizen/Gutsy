/**
 * Gutsy feedback receiver: a free Google Apps Script web app.
 * Suggestions and bug reports from the app become rows in a Google Sheet, and screenshots are saved to
 * a Google Drive folder (the row links to them). Nothing here goes to the support inbox.
 *
 * SETUP (about 5 minutes, one time)
 * 1. Create a Google Sheet named "Gutsy feedback" (signed in as the Google account that should own the data).
 * 2. In the sheet: Extensions > Apps Script. Delete the sample code and paste this whole file.
 * 3. Change TOKEN below to any random string. Put the same string in SupportInfo.feedbackToken in the app.
 * 4. (Optional) Set NOTIFY_EMAIL to get an email for each report. Leave '' for none.
 * 5. Deploy > New deployment > type "Web app".
 *      Execute as: Me        Who has access: Anyone
 *    Authorize when asked, then copy the Web app URL (ends in /exec).
 * 6. Paste that URL into SupportInfo.feedbackEndpoint in the app.
 *
 * After changing this script later, use Deploy > Manage deployments > edit > New version,
 * or the app will keep talking to the old version.
 */

const TOKEN = 'CHANGE_ME';
const NOTIFY_EMAIL = '';
const SHEET_NAME = 'Feedback';
const FOLDER_NAME = 'Gutsy feedback screenshots';
const MAX_MESSAGE_LENGTH = 2000; // the app limits messages to 500, this just guards against abuse

function doPost(e) {
  try {
    const data = JSON.parse(e.postData.contents);
    if (data.token !== TOKEN) return reply_({ ok: false, error: 'unauthorized' });
    if (!data.message || !data.kind) return reply_({ ok: false, error: 'bad request' });

    let screenshotUrl = '';
    if (data.screenshot) {
      const name = data.kind + '-' + Utilities.formatDate(new Date(), 'UTC', 'yyyyMMdd-HHmmss') + '.jpg';
      const blob = Utilities.newBlob(Utilities.base64Decode(data.screenshot), 'image/jpeg', name);
      screenshotUrl = folder_().createFile(blob).getUrl();
    }

    const message = String(data.message).slice(0, MAX_MESSAGE_LENGTH);
    sheet_().appendRow([
      new Date(),
      data.kind,
      message,
      data.appVersion || '',
      data.device || '',
      screenshotUrl,
      'New',
    ]);

    if (NOTIFY_EMAIL) {
      MailApp.sendEmail(
        NOTIFY_EMAIL,
        '[Gutsy ' + data.kind + '] ' + message.slice(0, 60),
        message + '\n\n' + (data.device || '') + (screenshotUrl ? '\nScreenshot: ' + screenshotUrl : '')
      );
    }
    return reply_({ ok: true });
  } catch (err) {
    return reply_({ ok: false, error: String(err) });
  }
}

function sheet_() {
  const book = SpreadsheetApp.getActiveSpreadsheet();
  let sheet = book.getSheetByName(SHEET_NAME);
  if (!sheet) {
    sheet = book.insertSheet(SHEET_NAME);
    sheet.appendRow(['Received', 'Type', 'Message', 'App version', 'Device', 'Screenshot', 'Status']);
    sheet.setFrozenRows(1);
  }
  return sheet;
}

function folder_() {
  const existing = DriveApp.getFoldersByName(FOLDER_NAME);
  return existing.hasNext() ? existing.next() : DriveApp.createFolder(FOLDER_NAME);
}

function reply_(object) {
  return ContentService.createTextOutput(JSON.stringify(object)).setMimeType(ContentService.MimeType.JSON);
}
