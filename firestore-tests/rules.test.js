// Sesión 9 · Reto 1: pruebas automáticas de ../firestore.rules.
//
// Corren contra el emulador de Firestore con el proyecto ficticio
// `demo-wallet-unsaac`: el prefijo `demo-` garantiza que nunca se contacta un
// proyecto real. Ejecutar: npm test (ver README de la carpeta).
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  doc,
  getDoc,
  serverTimestamp,
  setDoc,
  updateDoc,
} from 'firebase/firestore';

const ALICE = 'alice';
const BOB = 'bob';
const TX = `users/${ALICE}/transactions/tx-1`;

let env;

/** Movimiento válido tal como lo escribe FirestoreWalletRepository. */
function validTransaction(uid = ALICE) {
  return {
    title: 'Almuerzo',
    category: 'Alimentación',
    amount: 12.5,
    type: 'expense',
    date: Timestamp.fromDate(new Date('2026-12-10T12:00:00Z')),
    createdBy: uid,
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  };
}

const db = (uid) => env.authenticatedContext(uid).firestore();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-wallet-unsaac',
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
  // Datos iniciales sin pasar por las reglas.
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), TX), {
      ...validTransaction(),
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    });
  });
});

after(async () => {
  await env?.cleanup();
});

describe('lectura', () => {
  test('el dueño lee sus movimientos', async () => {
    await assertSucceeds(getDoc(doc(db(ALICE), TX)));
  });

  test('otro usuario no puede leerlos', async () => {
    await assertFails(getDoc(doc(db(BOB), TX)));
  });

  test('sin sesión no se puede leer', async () => {
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), TX)));
  });
});

describe('alta', () => {
  const NEW = `users/${ALICE}/transactions/tx-2`;

  test('un movimiento válido se acepta', async () => {
    await assertSucceeds(setDoc(doc(db(ALICE), NEW), validTransaction()));
  });

  test('un monto negativo se rechaza', async () => {
    await assertFails(
      setDoc(doc(db(ALICE), NEW), { ...validTransaction(), amount: -5 }),
    );
  });

  test('un tipo desconocido se rechaza', async () => {
    await assertFails(
      setDoc(doc(db(ALICE), NEW), { ...validTransaction(), type: 'transfer' }),
    );
  });

  test('un campo no permitido se rechaza', async () => {
    await assertFails(
      setDoc(doc(db(ALICE), NEW), { ...validTransaction(), admin: true }),
    );
  });

  test('createdBy de otro usuario se rechaza', async () => {
    await assertFails(setDoc(doc(db(ALICE), NEW), validTransaction(BOB)));
  });

  test('un usuario no puede escribir en la billetera de otro', async () => {
    await assertFails(
      setDoc(doc(db(BOB), `users/${ALICE}/transactions/tx-3`), validTransaction(BOB)),
    );
  });
});

describe('edición', () => {
  test('cambiar el monto con updatedAt del servidor se acepta', async () => {
    await assertSucceeds(
      updateDoc(doc(db(ALICE), TX), { amount: 20, updatedAt: serverTimestamp() }),
    );
  });

  test('cambiar createdBy se rechaza', async () => {
    await assertFails(
      updateDoc(doc(db(ALICE), TX), { createdBy: BOB, updatedAt: serverTimestamp() }),
    );
  });
});

describe('perfil users/{uid} (hallazgo H2)', () => {
  test('el dueño lee su documento de perfil', async () => {
    await assertSucceeds(getDoc(doc(db(ALICE), `users/${ALICE}`)));
  });

  test('nadie puede escribir campos arbitrarios en el perfil', async () => {
    await assertFails(setDoc(doc(db(ALICE), `users/${ALICE}`), { rol: 'admin' }));
  });
});
