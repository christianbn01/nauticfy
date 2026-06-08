import * as functions from "firebase-functions/v1";
import * as admin from "firebase-admin";

admin.initializeApp();

// ✅ NUEVA: Push al cliente cuando cambia estado de reserva
export const onBookingStatusChange = functions.firestore
    .document("bookings/{bookingId}")
    .onUpdate(async (change, context) => {
      const before = change.before.data();
      const after = change.after.data();

      if (before.status === after.status) return null;
      if (after.status !== "confirmed" && after.status !== "rejected") return null;

      const userRef = after.userId as admin.firestore.DocumentReference;
      const userSnap = await userRef.get();
      const token = userSnap.get("fcm_token");

      if (!token) {
        functions.logger.warn("No FCM token for user", {userId: userRef.id});
        return null;
      }

      const boatRef = after.boatId as admin.firestore.DocumentReference;
      const boatSnap = await boatRef.get();
      const boatName = boatSnap.get("name") ?? "tu embarcación";

      const isConfirmed = after.status === "confirmed";

      try {
        await admin.messaging().send({
          token,
          notification: {
            title: isConfirmed ? "Reserva Confirmada" : "Reserva Denegada",
            body: `Tu reserva de ${boatName} ha sido ${isConfirmed ? "aprobada" : "denegada"}.`,
          },
          data: {
            type: isConfirmed ? "booking_confirmed" : "booking_rejected",
            bookingId: context.params.bookingId,
          },
          apns: {payload: {aps: {sound: "default"}}},
          android: {
            priority: "high",
            notification: {channelId: "reservations_channel"},
          },
        });
        functions.logger.info("Push sent successfully", {bookingId: context.params.bookingId});
      } catch (error: any) {
        if (error.code === "messaging/registration-token-not-registered") {
          await userRef.update({fcm_token: null});
          functions.logger.warn("Invalid token cleared", {userId: userRef.id});
        }
        functions.logger.error("Push failed", error);
      }

      return null;
    });

// ✅ CORREGIDA: Recordatorio 24h con canal correcto
export const sendBookingReminders = functions.pubsub
    .schedule("every 60 minutes")
    .timeZone("Europe/Madrid")
    .onRun(async () => {
      const now = new Date();
      const windowStart = new Date(now.getTime() + 23 * 60 * 60 * 1000);
      const windowEnd = new Date(now.getTime() + 25 * 60 * 60 * 1000);

      const snapshot = await admin.firestore()
          .collection("bookings")
          .where("status", "==", "confirmed")
          .where("reminder24hSent", "==", false)
          .where("pickupDate", ">=", windowStart)
          .where("pickupDate", "<=", windowEnd)
          .get();

      if (snapshot.empty) {
        functions.logger.info("Sin recordatorios pendientes en esta ventana.");
        return null;
      }

      const batch = admin.firestore().batch();
      let processed = 0;
      let failed = 0;

      for (const doc of snapshot.docs) {
        const data = doc.data();
        const pickupDate = data.pickupDate.toDate();
        const userRef = data.userId as admin.firestore.DocumentReference;
        const userSnap = await userRef.get();
        const token = userSnap.get("fcm_token");

        if (!token) {
          functions.logger.warn(`Sin token FCM para reserva ${doc.id}`);
          batch.update(doc.ref, {
            reminder24hSent: true,
            reminder24hSentAt: admin.firestore.FieldValue.serverTimestamp(),
            reminder24hError: "no_fcm_token",
          });
          failed++;
          continue;
        }

        const hora = pickupDate.getHours().toString().padStart(2, "0");
        const mins = pickupDate.getMinutes().toString().padStart(2, "0");

        try {
          await admin.messaging().send({
            token,
            notification: {
              title: "⚓ Recordatorio de Reserva",
              body: `Tu reserva comienza mañana a las ${hora}:${mins}. ¡Nos vemos en el puerto!`,
            },
            data: {
              type: "reminder_24h",
              bookingId: doc.id,
            },
            apns: {payload: {aps: {sound: "default"}}},
            android: {
              priority: "high",
              notification: {channelId: "reservations_channel"},
            },
          });

          batch.update(doc.ref, {
            reminder24hSent: true,
            reminder24hSentAt: admin.firestore.FieldValue.serverTimestamp(),
          });
          processed++;
        } catch (sendError: any) {
          if (sendError.code === "messaging/registration-token-not-registered") {
            await userRef.update({fcm_token: null});
          }
          functions.logger.error(`Error enviando push a reserva ${doc.id}:`, sendError);
          failed++;
        }
      }

      await batch.commit();
      functions.logger.info(`Procesados: ${processed} | Fallidos: ${failed}`);
      return null;
    });