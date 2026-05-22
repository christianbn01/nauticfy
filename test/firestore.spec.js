const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc } = require('firebase/firestore');

let testEnv;
const PROJECT_ID = "rentaboat-test";

describe("Suite de 5 Tests de Seguridad (Firestore Rules):", function () {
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

    it("1. Cliente NO puede leer reservas ajenas", async () => {
            // Usamos un contexto de sistema (asAdmin) para crear la reserva de Juan sin restricciones
            const adminDb = testEnv.unauthenticatedContext().firestore();

            // Seteamos la reserva simulando que la creó Juan
            await testEnv.withSecurityRulesDisabled(async (context) => {
                const dbSinReglas = context.firestore();
                await setDoc(doc(dbSinReglas, 'bookings/reserva_de_juan'), {
                    userId: 'uid_juan',
                    boatId: 'barco_1'
                });
            });

            // Ahora entra Pepe (el intruso) a intentar leer el documento existente de Juan
            const dbPepe = testEnv.authenticatedContext('uid_pepe').firestore();
            const docRef = doc(dbPepe, 'bookings/reserva_de_juan');

            // Ahora sí, tus reglas interceptarán que request.auth.uid (pepe) != resource.data.userId (juan)
            await assertFails(getDoc(docRef));
        });

   it("2. Cliente SÍ puede leer sus propias reservas", async () => {
           // Inyectamos la reserva de Juan de forma segura directamente en el emulador
           await testEnv.withSecurityRulesDisabled(async (context) => {
               const dbSinReglas = context.firestore();
               await setDoc(doc(dbSinReglas, 'bookings/reserva_de_juan'), {
                   userId: 'uid_juan',
                   boatId: 'barco_viento_123'
               });
           });

           // Ahora simulamos a Juan intentando leer su propio documento existente
           const dbJuan = testEnv.authenticatedContext('uid_juan').firestore();
           const docRef = doc(dbJuan, 'bookings/reserva_de_juan');

           // Al coincidir el uid_juan con el userId del documento, tus reglas darán el visto bueno
           await assertSucceeds(getDoc(docRef));
       });

    it("3. Un cliente NO puede crear un barco nuevo", async () => {
        const dbCliente = testEnv.authenticatedContext('uid_cliente').firestore();
        const docRef = doc(dbCliente, 'boats/barco_test');

        await assertFails(setDoc(docRef, { name: 'Yate de Prueba', type: 'Motor' }));
    });

    it("4. Un administrador SÍ puede crear un barco nuevo", async () => {
        // Se simula el token con la claim customizada de administrador
        const dbAdmin = testEnv.authenticatedContext('uid_admin', { admin: true }).firestore();
        const docRef = doc(dbAdmin, 'boats/barco_admin_test');

        await assertSucceeds(setDoc(docRef, { name: 'Velero Pro', type: 'Vela' }));
    });

    it("5. No existen colecciones con acceso público de escritura", async () => {
        const dbAnonima = testEnv.unauthenticatedContext().firestore();
        const docRef = doc(dbAnonima, 'reviews/anonimo_123');

        await assertFails(setDoc(docRef, { userId: 'hacker', comment: 'spam' }));
    });
});