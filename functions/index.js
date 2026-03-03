const functions = require("firebase-functions");
const admin = require("firebase-admin");
const fetch = require("node-fetch");

admin.initializeApp();

// Public App ID (Safe to expose in code, but typically frontend only. Here used for API payload)
const ONE_SIGNAL_APP_ID = "dee09aa1-25db-4a52-bd5d-b34e4ad7575d";

// Private REST API Key (Loaded from .env)
const ONE_SIGNAL_REST_KEY = process.env.ONESIGNAL_REST_KEY;

exports.sendTestNotification = functions.https.onRequest(async (req, res) => {
  try {
    const uid = req.query.uid;

    if (!uid) {
      res.status(400).json({ error: "Missing 'uid' query parameter" });
      return;
    }

    const response = await fetch("https://onesignal.com/api/v1/notifications", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Basic ${ONE_SIGNAL_REST_KEY}`,
      },
      body: JSON.stringify({
        app_id: ONE_SIGNAL_APP_ID,
        include_external_user_ids: [uid],
        headings: { en: "Medicine Reminder 💊" },
        contents: { en: "Time to take your medicine (Test Notification)" },
        buttons: [
          { id: "TAKEN", text: "Taken" },
          { id: "SNOOZE", text: "Snooze 10 min" }
        ]
      }),
    });

    const data = await response.json();
    res.json(data);
  } catch (e) {
    functions.logger.error("Notification Error", e);
    res.status(500).send(e.toString());
  }
});

exports.sendMedicinePush = functions.pubsub.schedule('* * * * *').onRun(async (context) => {
  const now = admin.firestore.Timestamp.now();

  try {
    // Note: Requires Composite Index (isTaken ASC, isMissed ASC, scheduledTime ASC)
    const pendingSnapshot = await admin.firestore()
      .collection('medicine_records')
      .where('isTaken', '==', false)
      .where('isMissed', '==', false)
      .where('scheduledTime', '<=', now)
      .get();

    const promises = [];
    pendingSnapshot.forEach(doc => {
      const record = doc.data();

      // Part 4: Prevent Double Alerts (If sent recently/at all)
      if (record.lastNotificationSentAt) return;

      // Part 5: Auto Miss Logic (30 mins late)
      const scheduled = record.scheduledTime.toDate();
      const diffMinutes = (now.toDate() - scheduled) / 60000;

      if (diffMinutes > 30) {
        promises.push(doc.ref.update({ isMissed: true }));
        return;
      }

      // Send Push
      promises.push(sendOneSignal(doc, record));
    });

    await Promise.all(promises);
  } catch (e) {
    functions.logger.error("Cron Error", e);
  }
});

async function sendOneSignal(doc, record) {
  try {
    const response = await fetch("https://onesignal.com/api/v1/notifications", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Basic ${ONE_SIGNAL_REST_KEY}`,
      },
      body: JSON.stringify({
        app_id: ONE_SIGNAL_APP_ID,
        include_external_user_ids: [record.userId],
        headings: { en: "Medicine Reminder 💊" },
        contents: { en: `Time to take ${record.medicineName} (${record.medicineDosage})` },
        data: { recordId: doc.id },
        buttons: [
          { id: "TAKEN", text: "Taken" },
          { id: "SNOOZE", text: "Snooze 10 min" }
        ]
      }),
    });

    // Mark as notified to prevent loop
    await doc.ref.update({ lastNotificationSentAt: admin.firestore.Timestamp.now() });

  } catch (e) {
    functions.logger.error("Push Error", e);
  }
}
