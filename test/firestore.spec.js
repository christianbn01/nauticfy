const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, getDoc, getDocs, collection, setDoc } = require('firebase/firestore');

let testEnv;
const PROJECT_ID = "rentaboat-test";

describe("Suite de Tests de Seguridad (Firestore Rules):", function () {
    this.timeout(5000);

    before(async () => {
        // Conexión directa al puerto del emulador de Firestore
        testEnv = await initializeTestEnvironment({
            projectId: PROJECT_ID,
            firestore: {
                host: '127.0.0.1',
                port: 8080
            }
        });
    });

    beforeEach(async () => {
        await testEnv.clearFirestore();
    });

    after(async () => {
        await testEnv.cleanup();
    });

    // userId se guarda como DocumentReference (/users/{uid}), no como string plano —
    // las reglas comparan referencias, así que los tests deben usar el mismo tipo de dato.
    async function seedBooking(bookingId, ownerUid, extra = {}) {
        await testEnv.withSecurityRulesDisabled(async (context) => {
            const db = context.firestore();
            await setDoc(doc(db, `bookings/${bookingId}`), {
                userId: doc(db, `users/${ownerUid}`),
                boatId: doc(db, 'boats/barco_1'),
                status: 'pending',
                ...extra,
            });
        });
    }

    async function seedAdmin(uid) {
        await testEnv.withSecurityRulesDisabled(async (context) => {
            await setDoc(doc(context.firestore(), `admins/${uid}`), { role: 'admin' });
        });
    }

    it("1. Cliente NO puede leer reservas ajenas", async () => {
        await seedBooking('reserva_de_juan', 'uid_juan');

        const dbPepe = testEnv.authenticatedContext('uid_pepe').firestore();
        await assertFails(getDoc(doc(dbPepe, 'bookings/reserva_de_juan')));
    });

    it("2. Cliente SÍ puede leer sus propias reservas", async () => {
        await seedBooking('reserva_de_juan', 'uid_juan');

        const dbJuan = testEnv.authenticatedContext('uid_juan').firestore();
        await assertSucceeds(getDoc(doc(dbJuan, 'bookings/reserva_de_juan')));
    });

    it("3. Un cliente NO puede crear un barco nuevo", async () => {
        const dbCliente = testEnv.authenticatedContext('uid_cliente').firestore();
        await assertFails(setDoc(doc(dbCliente, 'boats/barco_test'), { name: 'Yate de Prueba', type: 'Motor' }));
    });

    it("4. Un administrador (con doc en admins/) SÍ puede crear un barco nuevo", async () => {
        // El rol admin lo determina la existencia de admins/{uid} en Firestore,
        // no un custom claim (la app nunca asigna claims).
        await seedAdmin('uid_admin');

        const dbAdmin = testEnv.authenticatedContext('uid_admin').firestore();
        await assertSucceeds(setDoc(doc(dbAdmin, 'boats/barco_admin_test'), { name: 'Velero Pro', type: 'Vela' }));
    });

    it("5. No existen colecciones con acceso público de escritura", async () => {
        const dbAnonima = testEnv.unauthenticatedContext().firestore();
        await assertFails(setDoc(doc(dbAnonima, 'reviews/anonimo_123'), { userId: 'hacker', comment: 'spam' }));
    });

    it("6. Un cliente NO puede listar todas las reservas (solo un admin)", async () => {
        await seedBooking('reserva_de_juan', 'uid_juan');
        await seedBooking('reserva_de_pepe', 'uid_pepe');

        const dbPepe = testEnv.authenticatedContext('uid_pepe').firestore();
        await assertFails(getDocs(collection(dbPepe, 'bookings')));

        await seedAdmin('uid_admin');
        const dbAdmin = testEnv.authenticatedContext('uid_admin').firestore();
        await assertSucceeds(getDocs(collection(dbAdmin, 'bookings')));
    });

    it("7. Un cliente NO puede crear una reserva escribiendo directamente en Firestore", async () => {
        // La creación solo puede hacerla la Cloud Function createBooking (Admin SDK),
        // que valida precio/disponibilidad/licencia en servidor.
        const dbJuan = testEnv.authenticatedContext('uid_juan').firestore();
        await assertFails(setDoc(doc(dbJuan, 'bookings/intento_directo'), {
            userId: doc(dbJuan, 'users/uid_juan'),
            boatId: doc(dbJuan, 'boats/barco_1'),
            status: 'pending',
            totalPrice: 0.01,
        }));
    });

    it("8. Un cliente autenticado SÍ puede leer la vista pública de disponibilidad", async () => {
        await testEnv.withSecurityRulesDisabled(async (context) => {
            await setDoc(doc(context.firestore(), 'availability/reserva_de_juan'), {
                boatId: doc(context.firestore(), 'boats/barco_1'),
                status: 'pending',
            });
        });

        const dbPepe = testEnv.authenticatedContext('uid_pepe').firestore();
        await assertSucceeds(getDoc(doc(dbPepe, 'availability/reserva_de_juan')));
        // Pero no puede escribir en ella directamente: solo la Cloud Function la mantiene.
        await assertFails(setDoc(doc(dbPepe, 'availability/otra'), { boatId: 'x', status: 'pending' }));
    });
});
