const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

exports.sendBookingReminders = functions.pubsub
  .schedule('every 60 minutes')
  .timeZone('Europe/Madrid')
  .onRun(async (context) => {
    try {
      const now = new Date();


      const windowStart = new Date(now.getTime() + 23 * 60 * 60 * 1000);
      const windowEnd   = new Date(now.getTime() + 25 * 60 * 60 * 1000);

      const snapshot = await admin.firestore()
        .collection('bookings')
        .where('status', '==', 'confirmed')
        .where('reminder24hSent', '==', false)
        .where('pickupDate', '>=', windowStart)
        .where('pickupDate', '<=', windowEnd)
        .get();

      if (snapshot.empty) {
        console.log('✅ Sin recordatorios pendientes en esta ventana.');
        return null;
      }

      const batch = admin.firestore().batch();
      let processed = 0;
      let failed = 0;

      for (const doc of snapshot.docs) {
        const data = doc.data();
        const pickupDate = data.pickupDate.toDate();

        const userRef = data.userId;
        const userSnap = await userRef.get();
        const token = userSnap.data()?.fcm_token;

        if (!token) {
          console.warn(`⚠️ Sin token FCM para reserva ${doc.id}`);

          batch.update(doc.ref, {
            reminder24hSent: true,
            reminder24hSentAt: admin.firestore.FieldValue.serverTimestamp(),
            reminder24hError: 'no_fcm_token',
          });
          failed++;
          continue;
        }

        const hora = pickupDate.getHours().toString().padStart(2, '0');
        const mins = pickupDate.getMinutes().toString().padStart(2, '0');

        const message = {
          token,
          notification: {
            title: '⚓ Recordatorio de Reserva',
            body: `Tu reserva comienza mañana a las ${hora}:${mins}. ¡Nos vemos en el puerto!`,
          },
          data: {
            type: 'reminder_24h',
            bookingId: doc.id,
          },
          android: {
            priority: 'high',
            notification: { channelId: 'general' },
          },
        };

        try {
          await admin.messaging().send(message);
          batch.update(doc.ref, {
            reminder24hSent: true,
            reminder24hSentAt: admin.firestore.FieldValue.serverTimestamp(),
          });
          processed++;
        } catch (sendError) {
          console.error(`❌ Error enviando push a reserva ${doc.id}:`, sendError.message);
          failed++;
        }
      }

      await batch.commit();
      console.log(`✅ Procesados: ${processed} | Fallidos: ${failed}`);
      return null;

    } catch (error) {
      console.error('❌ Error general en recordatorios:', error);
      return null;
    }
  });