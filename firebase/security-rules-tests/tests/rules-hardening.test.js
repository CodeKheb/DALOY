import { afterAll, beforeEach, describe, expect, it } from "vitest";
import { readFile } from "node:fs/promises";
import { initializeTestEnvironment, assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { get, ref, set, update } from "firebase/database";
import { IDS, seedData, telemetry } from "./fixtures.js";

const rules = await readFile(new URL("../rules/database.rules.json", import.meta.url), "utf8");
const testEnv = await initializeTestEnvironment({
  projectId: IDS.projectId,
  database: { host: "127.0.0.1", port: 9000, rules },
});

const userDb = () => testEnv.authenticatedContext(IDS.mobileUid).database();
const freshUserDb = () => testEnv.authenticatedContext(IDS.freshMobileUid).database();
const adminDb = () => testEnv.authenticatedContext(IDS.adminUid).database();
const deviceDb = (index = 0) => testEnv.authenticatedContext(IDS.devices[index].uid).database();

async function seed() {
  await testEnv.clearDatabase();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await set(ref(context.database()), seedData);
    await set(ref(context.database(), "readings/POINT-001/READING-EXISTING"), telemetry());
    await set(ref(context.database(), "latestReadings/POINT-001"), telemetry({ measuredAt: 1_800_000_000_000 }));
  });
}

beforeEach(seed);
afterAll(async () => testEnv.cleanup());

// Each case below documents behavior the current rules permit or deny that the
// primary suite does not cover. A passing "allows" case is a hardening gap, not
// an endorsement: change the rule first, then invert the expectation.

describe("unauthenticated boundary", () => {
  const paths = [
    "monitoringPoints",
    "thresholds/current",
    "readings/POINT-001",
    "readings/POINT-001/READING-EXISTING",
    "latestReadings/POINT-001",
    "devices",
    `accountRoles/${IDS.mobileUid}`,
  ];
  for (const path of paths) {
    it(`denies unauthenticated read of ${path}`, async () => {
      await assertFails(get(ref(testEnv.unauthenticatedContext().database(), path)));
    });
  }
});

describe("self-registration is open to any authenticated account", () => {
  it("lets a fresh account register as user with no email, provider, or verification constraint", async () => {
    await assertSucceeds(set(ref(freshUserDb(), `accountRoles/${IDS.freshMobileUid}`), { role: "user" }));
    await assertSucceeds(get(ref(freshUserDb(), "monitoringPoints")));
    await assertSucceeds(get(ref(freshUserDb(), "readings/POINT-001")));
  });

  it("denies an unauthenticated account creating the same role document", async () => {
    await assertFails(set(ref(testEnv.unauthenticatedContext().database(), `accountRoles/${IDS.freshMobileUid}`), { role: "user" }));
  });

  it("denies a user writing another account's role document", async () => {
    await assertFails(set(ref(userDb(), "accountRoles/test-other-user"), { role: "user" }));
  });

  it("denies a user reading another account's role document", async () => {
    await assertFails(get(ref(userDb(), `accountRoles/${IDS.adminUid}`)));
  });

  it("denies a user listing accountRoles", async () => {
    await assertFails(get(ref(userDb(), "accountRoles")));
  });
});

describe("telemetry value bounds", () => {
  it("accepts an implausibly large water level because only a lower bound is validated", async () => {
    await assertSucceeds(set(ref(deviceDb(0), "readings/POINT-001/READING-HUGE"), telemetry({ waterLevelCm: 1_000_000_000 })));
  });

  it("accepts a future measuredAt and a mismatched receivedAt", async () => {
    await assertSucceeds(set(ref(deviceDb(0), "readings/POINT-001/READING-FUTURE"), telemetry({
      measuredAt: 9_999_999_999_999,
      receivedAt: 1,
    })));
  });

  it("accepts a fractional negative-safe value of zero", async () => {
    await assertSucceeds(set(ref(deviceDb(0), "readings/POINT-001/READING-ZERO"), telemetry({ waterLevelCm: 0 })));
  });

  it("accepts a boolean-like numeric receivedAt of zero", async () => {
    await assertSucceeds(set(ref(deviceDb(0), "readings/POINT-001/READING-ZERO-TIMES"), telemetry({ measuredAt: 0, receivedAt: 0 })));
  });
});

describe("latestReadings ordering can be poisoned", () => {
  it("lets a device publish a far-future measuredAt that blocks every later update to the point", async () => {
    await assertSucceeds(set(ref(deviceDb(0), "latestReadings/POINT-001"), telemetry({ measuredAt: 9_999_999_999_999 })));

    // Any realistic subsequent reading is now older than the poisoned value.
    await assertFails(set(ref(deviceDb(0), "latestReadings/POINT-001"), telemetry({ measuredAt: 1_800_000_000_500 })));

    const snapshot = await get(ref(adminDb(), "latestReadings/POINT-001"));
    expect(snapshot.val().measuredAt).toBe(9_999_999_999_999);
  });

  it("denies a device replacing latestReadings with an equal measuredAt", async () => {
    await assertFails(set(ref(deviceDb(0), "latestReadings/POINT-001"), telemetry({ measuredAt: 1_800_000_000_000 })));
  });
});

describe("history immutability applies only to devices", () => {
  it("allows an administrator to overwrite an existing historical reading", async () => {
    await assertSucceeds(set(ref(adminDb(), "readings/POINT-001/READING-EXISTING"), telemetry({ waterLevelCm: 12 })));

    const snapshot = await get(ref(adminDb(), "readings/POINT-001/READING-EXISTING"));
    expect(snapshot.val().waterLevelCm).toBe(12);
  });

  it("allows an administrator to delete an existing historical reading", async () => {
    await assertSucceeds(set(ref(adminDb(), "readings/POINT-001/READING-EXISTING"), null));

    const snapshot = await get(ref(adminDb(), "readings/POINT-001/READING-EXISTING"));
    expect(snapshot.val()).toBeNull();
  });
});

describe("no write rule on the readings and latestReadings parents", () => {
  it("denies a device replacing a whole point's reading history in one write", async () => {
    await assertFails(set(ref(deviceDb(0), "readings/POINT-001"), {
      "READING-BULK": telemetry(),
    }));
  });

  it("denies even an administrator replacing a whole point's reading history in one write", async () => {
    await assertFails(set(ref(adminDb(), "readings/POINT-001"), {
      "READING-BULK": telemetry(),
    }));
  });

  it("denies a device update that touches an existing reading plus a new one", async () => {
    await assertFails(update(ref(deviceDb(0), "readings/POINT-001"), {
      "READING-EXISTING": telemetry(),
      "READING-NEW": telemetry(),
    }));
  });

});

describe("retries and idempotency", () => {
  it("denies a device retry of a reading it already committed", async () => {
    const target = ref(deviceDb(0), "readings/POINT-001/READING-RETRY");
    await assertSucceeds(set(target, telemetry()));
    await assertFails(set(target, telemetry()));
  });
});

describe("device cannot read its own configuration", () => {
  it("denies a device reading its devices/{nodeId} record", async () => {
    await assertFails(get(ref(deviceDb(0), "devices/NODE-001")));
  });

  it("denies a device reading monitoringPoints", async () => {
    await assertFails(get(ref(deviceDb(0), "monitoringPoints")));
  });

  it("denies a device reading thresholds", async () => {
    await assertFails(get(ref(deviceDb(0), "thresholds/current")));
  });

  it("still allows a device to read its own accountRoles record through the self-read exception", async () => {
    await assertSucceeds(get(ref(deviceDb(0), `accountRoles/${IDS.devices[0].uid}`)));
  });
});

describe("no schema validation on devices, monitoringPoints, or thresholds", () => {
  it("accepts a string isActive on a device record, which then locks the device out", async () => {
    await assertSucceeds(set(ref(adminDb(), "devices/NODE-001/isActive"), "true"));

    await assertFails(set(ref(deviceDb(0), "readings/POINT-001/READING-AFTER-TYPO"), telemetry()));
  });

  it("accepts an arbitrary-shaped device record from an administrator", async () => {
    await assertSucceeds(set(ref(adminDb(), "devices/NODE-009"), { note: "not a device" }));
  });

  it("accepts an inverted threshold ordering", async () => {
    await assertSucceeds(update(ref(adminDb(), "thresholds/current"), { safeMaxExclusiveCm: 20 }));
    await assertSucceeds(get(ref(userDb(), "thresholds/current")));
  });

  it("accepts non-numeric monitoring point coordinates", async () => {
    await assertSucceeds(update(ref(adminDb(), "monitoringPoints/POINT-001"), { latitude: "TBD", longitude: null }));
  });
});

describe("device role documents", () => {
  it("denies an admin role-only write, so nodeId and pointId cannot be dropped by accident", async () => {
    await assertFails(set(ref(adminDb(), `accountRoles/${IDS.devices[0].uid}`), { role: "device" }));

    // The original document survives the denied write and the device still works.
    const snapshot = await get(ref(adminDb(), `accountRoles/${IDS.devices[0].uid}`));
    expect(snapshot.val().nodeId).toBe("NODE-001");
    await assertSucceeds(set(ref(deviceDb(0), "readings/POINT-001/READING-AFTER-DENIED-REWRITE"), telemetry()));
  });

  it("allows an administrator to demote a device to user, which drops nodeId/pointId and revokes telemetry", async () => {
    await assertSucceeds(set(ref(adminDb(), `accountRoles/${IDS.devices[0].uid}`), { role: "user" }));

    await assertFails(set(ref(deviceDb(0), "readings/POINT-001/READING-AFTER-DEMOTION"), telemetry()));
  });

  it("does not check accountRoles nodeId/pointId against the devices registry at write time", async () => {
    await assertSucceeds(set(ref(adminDb(), `accountRoles/${IDS.devices[0].uid}`), {
      role: "device", nodeId: "NODE-404", pointId: "POINT-001",
    }));

    // A typo here is accepted silently; the device is locked out at write time.
    await assertFails(set(ref(deviceDb(0), "readings/POINT-001/READING-AFTER-BAD-NODE"), telemetry()));
  });
});

describe("accountRoles deletion", () => {
  it("documents whether an administrator can delete a role document", async () => {
    await assertSucceeds(set(ref(adminDb(), `accountRoles/${IDS.devices[0].uid}`), null));

    const snapshot = await get(ref(adminDb(), `accountRoles/${IDS.devices[0].uid}`));
    expect(snapshot.val()).toBeNull();
    await assertFails(set(ref(deviceDb(0), "readings/POINT-001/READING-AFTER-DELETE"), telemetry()));
  });
});

describe("telemetry contract mismatch with the firmware", () => {
  it("denies the firmware payload because telemetryUUID is rejected as an unknown field", async () => {
    await assertFails(set(ref(deviceDb(0), "readings/POINT-001/READING-FIRMWARE"), telemetry({
      telemetryUUID: "3f8a1c2e-9b4d-4c7a-8e12-5d6f7a8b9c0d",
    })));
  });

  it("accepts the same reading only when it uses the rules' sequenceNumber field", async () => {
    await assertSucceeds(set(ref(deviceDb(0), "readings/POINT-001/READING-SEQUENCE"), telemetry({ sequenceNumber: 1 })));
  });
});
