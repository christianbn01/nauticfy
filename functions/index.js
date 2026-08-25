const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

// Deben coincidir con las constantes de lib/pages/users/booking_page.dart —
// si se cambia un precio en un sitio hay que cambiarlo en el otro.
const PRICE_CAPTAIN_PER_DAY = 80.0;
const PRICE_CATERING_PER_DAY = 45.0;
const DEPOSIT_PERCENTAGE = 0.2;

// Réplica de lib/core/config/license_hierarchy.dart
const LICENSE_LEVELS = {
  "sin licencia": 0,
  "licencia de navegacion": 1,
  "patron moto nautica": 2,
  "pnb": 3,
  "per": 4,
  "patron de yate": 5,
  "capitan de yate": 6,
};

function normalizeLicense(text) {
  return (text || "")
      .toString()
      .toLowerCase()
      .replace(/á/g, "a")
      .replace(/é/g, "e")
      .replace(/í/g, "i")
      .replace(/ó/g, "o")
      .replace(/ú/g, "u")
      .replace(/ñ/g, "n")
      .trim();
}

function licenseLevel(licenseType) {
  const level = LICENSE_LEVELS[normalizeLicense(licenseType)];
  return level === undefined ? 0 : level;
}

function startOfDay(d) {
  return new Date(d.getFullYear(), d.getMonth(), d.getDate());
}

function addDays(d, days) {
  const copy = new Date(d);
  copy.setDate(copy.getDate() + days);
  return copy;
}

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

// Crea una reserva validando en servidor precio, licencia y disponibilidad.
// Antes el cliente calculaba el precio y lo enviaba tal cual (podía mandar
// cualquier valor), la licencia solo se comprobaba en la UI, y no había
// ninguna comprobación atómica de solapamiento de fechas.
exports.createBooking = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Debes iniciar sesión.");
  }

  const {boatId, pickupDate: pickupIso, returnDate: returnIso, catering, captain} = data || {};
  if (!boatId || !pickupIso || !returnIso) {
    throw new functions.https.HttpsError("invalid-argument", "Faltan datos de la reserva.");
  }

  const pickupDate = new Date(pickupIso);
  const returnDate = new Date(returnIso);
  if (isNaN(pickupDate.getTime()) || isNaN(returnDate.getTime()) || returnDate <= pickupDate) {
    throw new functions.https.HttpsError("invalid-argument", "Rango de fechas inválido.");
  }

  const boatRef = db.collection("boats").doc(boatId);
  const boatSnap = await boatRef.get();
  if (!boatSnap.exists) {
    throw new functions.https.HttpsError("not-found", "El barco no existe.");
  }
  const boat = boatSnap.data();
  if (boat.is_available === false) {
    throw new functions.https.HttpsError("failed-precondition", "Este barco no está disponible.");
  }

  const userRef = db.collection("users").doc(context.auth.uid);

  if (!captain) {
    const requiredLicense = (boat.required_license || "").trim().toLowerCase();
    const exemptLicenses = ["sin licencia", "n/a", "none", ""];
    if (!exemptLicenses.includes(requiredLicense)) {
      const userSnap = await userRef.get();
      const licenseData = userSnap.exists ? userSnap.data().nautical_license : null;
      const isAccepted = licenseData && licenseData.status === "accepted";
      const userLicenseType = licenseData ? (licenseData.license_type || licenseData.type) : null;

      if (!isAccepted || licenseLevel(userLicenseType) < licenseLevel(boat.required_license)) {
        throw new functions.https.HttpsError(
            "failed-precondition",
            "No tienes una licencia válida para este barco. Añade un capitán para poder reservarlo.",
        );
      }
    }
  }

  const pricePerDay = Number(boat.price_per_day) || 0;
  const diffMs = returnDate.getTime() - pickupDate.getTime();
  const hours = Math.floor(diffMs / (1000 * 60 * 60));
  const daysFraction = hours / 24.0;
  const extrasMultiplier = Math.max(1, Math.ceil(daysFraction));

  const rentalCost = daysFraction * pricePerDay;
  let extrasCost = 0;
  if (captain) extrasCost += extrasMultiplier * PRICE_CAPTAIN_PER_DAY;
  if (catering) extrasCost += extrasMultiplier * PRICE_CATERING_PER_DAY;
  const depositAmount = pricePerDay * DEPOSIT_PERCENTAGE;
  const totalPrice = rentalCost + extrasCost + depositAmount;

  const newPickupDay = startOfDay(pickupDate);
  const newReturnDay = startOfDay(returnDate);

  const newBookingRef = await db.runTransaction(async (transaction) => {
    const overlapping = await transaction.get(
        db.collection("bookings")
            .where("boatId", "==", boatRef)
            .where("status", "in", ["pending", "confirmed"]),
    );

    for (const existingDoc of overlapping.docs) {
      const b = existingDoc.data();
      const existingStart = startOfDay(b.pickupDate.toDate());
      const existingEndRaw = startOfDay(b.returnDate.toDate());
      const existingEnd = b.status === "confirmed" ? addDays(existingEndRaw, 1) : existingEndRaw;

      if (newPickupDay <= existingEnd && newReturnDay >= existingStart) {
        throw new functions.https.HttpsError(
            "failed-precondition",
            "Ese barco ya está reservado en parte de esas fechas.",
        );
      }
    }

    const ref = db.collection("bookings").doc();
    transaction.set(ref, {
      boatId: boatRef,
      userId: userRef,
      pickupDate: admin.firestore.Timestamp.fromDate(pickupDate),
      returnDate: admin.firestore.Timestamp.fromDate(returnDate),
      catering: !!catering,
      captain: !!captain,
      totalPrice,
      depositAmount,
      rentalCost,
      extrasCost,
      status: "pending",
      reminder24hSent: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return ref;
  });

  return {bookingId: newBookingRef.id};
});
