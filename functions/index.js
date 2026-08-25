const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

// Push al cliente cuando cambia estado de reserva
exports.onBookingStatusChange = functions.firestore
    .document("bookings/{bookingId}")
    .onUpdate(async (change, context) => {
      const before = change.before.data();
      const after = change.after.data();

      if (before.status === after.status) return null;
      if (after.status !== "confirmed" && after.status !== "rejected") return null;

      const userRef = after.userId;
      const userSnap = await userRef.get();
      const token = userSnap.get("fcm_token");

      if (!token) {
        functions.logger.warn("No FCM token for user", {userId: userRef.id});
        return null;
      }

      const boatRef = after.boatId;
      const boatSnap = await boatRef.get();
      const boatName = boatSnap.get("name") || "tu embarcación";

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
      } catch (error) {
        if (error.code === "messaging/registration-token-not-registered") {
          await userRef.update({fcm_token: null});
          functions.logger.warn("Invalid token cleared", {userId: userRef.id});
        }
        functions.logger.error("Push failed", error);
      }

      return null;
    });

// Recordatorio 24h antes de la recogida
exports.sendBookingReminders = functions.pubsub
    .schedule("every 60 minutes")
    .timeZone("Europe/Madrid")
    .onRun(async () => {
      const now = new Date();
      const windowStart = new Date(now.getTime() + 23 * 60 * 60 * 1000);
      const windowEnd = new Date(now.getTime() + 25 * 60 * 60 * 1000);

      const snapshot = await db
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

      const batch = db.batch();
      let processed = 0;
      let failed = 0;

      for (const doc of snapshot.docs) {
        const data = doc.data();
        const pickupDate = data.pickupDate.toDate();
        const userRef = data.userId;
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
        } catch (sendError) {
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

// Mantiene availability/{bookingId} como vista pública mínima (boatId/fechas/estado,
// sin usuario ni precio) para que el cliente pueda comprobar huecos libres sin
// necesitar leer la colección bookings completa (que expondría datos de otros clientes).
// También inicializa reminder24hSent al crear la reserva: si nunca se inicializa,
// sendBookingReminders (que filtra "== false") no encuentra el documento y el
// recordatorio de 24h no se envía jamás.
exports.syncBookingAvailability = functions.firestore
    .document("bookings/{bookingId}")
    .onWrite(async (change, context) => {
      const availabilityRef = db.collection("availability").doc(context.params.bookingId);

      if (!change.after.exists) {
        await availabilityRef.delete().catch(() => null);
        return null;
      }

      const data = change.after.data();

      if (!change.before.exists && data.reminder24hSent === undefined) {
        await change.after.ref.update({reminder24hSent: false});
      }

      const occupiesSlot = data.status === "pending" || data.status === "confirmed";
      if (!occupiesSlot) {
        await availabilityRef.delete().catch(() => null);
        return null;
      }

      await availabilityRef.set({
        boatId: data.boatId,
        pickupDate: data.pickupDate,
        returnDate: data.returnDate,
        status: data.status,
      });
      return null;
    });
