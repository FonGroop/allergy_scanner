import assert from "node:assert/strict";
import fs from "node:fs";
import test, { after, beforeEach } from "node:test";

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import { deleteDoc, doc, getDoc, setDoc } from "firebase/firestore";

const testEnv = await initializeTestEnvironment({
  projectId: "allergy-scanner-rules-test",
  firestore: { rules: fs.readFileSync("firestore.rules", "utf8") },
});

after(async () => testEnv.cleanup());
beforeEach(async () => testEnv.clearFirestore());

const validProfile = {
  id: "primary",
  subjectType: "self",
  alias: "Me",
  restrictions: [],
  version: 1,
  updatedAt: new Date().toISOString(),
};

test("a user can write only the primary profile they own", async () => {
  const owner = testEnv.authenticatedContext("owner").firestore();
  const attacker = testEnv.authenticatedContext("attacker").firestore();

  await assertSucceeds(
    setDoc(doc(owner, "users/owner/profiles/primary"), validProfile),
  );
  await assertFails(
    setDoc(doc(attacker, "users/owner/profiles/primary"), validProfile),
  );
  await assertFails(
    setDoc(doc(owner, "users/owner/profiles/secondary"), {
      ...validProfile,
      id: "secondary",
    }),
  );
});

test("consent evidence is immutable", async () => {
  const owner = testEnv.authenticatedContext("owner").firestore();
  const reference = doc(owner, "users/owner/consents/2026-08");
  await assertSucceeds(
    setDoc(reference, {
      version: "2026-08",
      acceptedAt: new Date().toISOString(),
      adultConfirmed: true,
      healthDataConsent: true,
      guardianConfirmed: false,
    }),
  );
  await assertFails(setDoc(reference, { adultConfirmed: false }, { merge: true }));
  await assertFails(deleteDoc(reference));
});

test("scan snapshots are backend-written and readable only by their owner", async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), "users/owner/scans/scan-1"), {
      status: "danger",
      expiresAt: new Date().toISOString(),
    });
  });

  const owner = testEnv.authenticatedContext("owner").firestore();
  const attacker = testEnv.authenticatedContext("attacker").firestore();
  await assertSucceeds(getDoc(doc(owner, "users/owner/scans/scan-1")));
  await assertFails(getDoc(doc(attacker, "users/owner/scans/scan-1")));
  await assertFails(
    setDoc(doc(owner, "users/owner/scans/client-created"), {
      status: "noConflictDetected",
    }),
  );
  assert.equal((await getDoc(doc(owner, "users/owner/scans/scan-1"))).exists(), true);
});
