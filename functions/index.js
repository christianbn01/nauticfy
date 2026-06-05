const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

exports.sendBookingReminders = functions.pubsub
  .schedule('every 60 minutes')
  .timeZone('UTC')
  .onRun(async (context) => {
    try {
      const now = new Date();
      const windowEnd = new Date(now.getTime() + 24 * 60 * 60 * 1000);

      const snapshot = await admin.firestore()
        .collection('bookings')
        .where('status', '==', 'confirmed')
        .get();

      const batch = admin.firestore().batch();
      let processed = 0;

      for (const doc of snapshot.docs) {
        const data = doc.data();
        const pickupDate = data.pickupDate?.toDate();

        if (!pickupDate || data.reminder24hSent === true) continue;
        if (pickupDate <= now || pickupDate > windowEnd) continue;

        const userRef = data.userId;
        const userSnap = await userRef.get();
        const userData = userSnap.data();
        const token = userData?.fcm_token;

        if (token) {
          const message = {
            token,
            notification: {
              title: 'Recordatorio de Reserva',
              body: `Tu reserva para ${data.boatName || 'la embarcación'} comienza mañana a las ${pickupDate.getHours().toString().padStart(2, '0')}:${pickupDate.getMinutes().toString().padStart(2, '0')}.`,
            },
            data: { type: 'reminder', bookingId: doc.id },
          };
          await admin.messaging().send(message);
        }

        batch.update(doc.ref, {
          reminder24hSent: true,
          reminder24hSentAt: admin.firestore.FieldValue.serverTimestamp()
        });
        processed++;
      }

      await batch.commit();
      console.log(`✅ ${processed} recordatorios enviados.`);
      return null;
    } catch (error) {
      console.error('❌ Error en recordatorios:', error);
      return null;
    }
  });