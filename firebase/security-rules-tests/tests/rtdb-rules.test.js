import { afterAll, beforeEach, describe, it } from "vitest";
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

describe("mobile account registration and privilege boundaries", () => {
  it("allows a signed-in mobile user to register their own role as user", async () => {
    await assertSucceeds(set(ref(freshUserDb(), `accountRoles/${IDS.freshMobileUid}`), { role: "user" }));
  });
  it("denies mobile self-registration as admin", async () => {
    await assertFails(set(ref(freshUserDb(), `accountRoles/${IDS.freshMobileUid}`), { role: "admin" }));
  });
  it("denies changing an existing user role to admin", async () => {
    await assertFails(set(ref(userDb(), `accountRoles/${IDS.mobileUid}`), { role: "admin" }));
  });
  it("denies an unauthenticated role registration", async () => {
    await assertFails(set(ref(testEnv.unauthenticatedContext().database(), "accountRoles/anonymous-user"), { role: "user" }));
  });
});

describe("mobile read access", () => {
  it("allows a mobile user to read monitoringPoints", async () => assertSucceeds(get(ref(userDb(), "monitoringPoints"))));
  it("allows a mobile user to read thresholds/current", async () => assertSucceeds(get(ref(userDb(), "thresholds/current"))));
  it("allows a mobile user to read readings/{pointId}", async () => assertSucceeds(get(ref(userDb(), "readings/POINT-001"))));
  it("allows a mobile user to read latestReadings/{pointId}", async () => assertSucceeds(get(ref(userDb(), "latestReadings/POINT-001"))));
});

describe("mobile write denials", () => {
  it("denies a mobile user writing telemetry", async () => {
    await assertFails(set(ref(userDb(), "readings/POINT-001/READING-MOBILE"), telemetry()));
  });
  it("denies a mobile user changing latestReadings", async () => {
    await assertFails(set(ref(userDb(), "latestReadings/POINT-001"), telemetry()));
  });
  it("denies a mobile user changing thresholds", async () => {
    await assertFails(update(ref(userDb(), "thresholds/current"), { safeMaxExclusiveCm: 1 }));
  });
  it("denies a mobile user changing device assignment or active state", async () => {
    await assertFails(update(ref(userDb(), "devices/NODE-001"), { pointId: "POINT-002", isActive: false }));
  });
});

describe("device identity, activation, and point assignment", () => {
  it("denies telemetry from an inactive NODE-003", async () => {
    await assertFails(set(ref(deviceDb(2), "readings/POINT-003/READING-INACTIVE"), telemetry({ nodeId: "NODE-003" })));
  });
  it("allows active NODE-001 to create a reading for POINT-001", async () => {
    await assertSucceeds(set(ref(deviceDb(0), "readings/POINT-001/READING-NODE-001"), telemetry()));
  });
  it("allows active NODE-002 to create a reading for POINT-002", async () => {
    await assertSucceeds(set(ref(deviceDb(1), "readings/POINT-002/READING-NODE-002"), telemetry({ nodeId: "NODE-002" })));
  });
  it("denies NODE-001 writing to POINT-002", async () => {
    await assertFails(set(ref(deviceDb(0), "readings/POINT-002/READING-CROSS-POINT"), telemetry()));
  });
  it("denies NODE-001 claiming NODE-002 in its telemetry", async () => {
    await assertFails(set(ref(deviceDb(0), "readings/POINT-001/READING-SPOOFED-NODE"), telemetry({ nodeId: "NODE-002" })));
  });
  it("denies a device changing thresholds", async () => {
    await assertFails(update(ref(deviceDb(0), "thresholds/current"), { safeMaxExclusiveCm: 2 }));
  });
  it("denies a device changing another device assignment", async () => {
    await assertFails(update(ref(deviceDb(0), "devices/NODE-002"), { pointId: "POINT-001" }));
  });
});

describe("telemetry schema validation", () => {
  const validPath = "readings/POINT-001/READING-SCHEMA";
  const write = (value) => set(ref(deviceDb(0), validPath), value);

  it("accepts a complete telemetry record including optional sequenceNumber", async () => {
    await assertSucceeds(write(telemetry({ sequenceNumber: 7 })));
  });
  it("accepts a complete telemetry record when optional sequenceNumber is omitted", async () => {
    await assertSucceeds(write(telemetry()));
  });
  for (const field of ["nodeId", "waterLevelCm", "measuredAt", "receivedAt"]) {
    it(`denies telemetry missing required field ${field}`, async () => {
      const payload = telemetry();
      delete payload[field];
      await assertFails(write(payload));
    });
  }
  for (const [field, value] of [
    ["nodeId", 123], ["waterLevelCm", "4.25"], ["measuredAt", "later"], ["receivedAt", false],
    ["sequenceNumber", "7"],
  ]) {
    it(`denies invalid type for ${field}`, async () => {
      await assertFails(write(telemetry({ [field]: value })));
    });
  }
  it("denies a negative water level", async () => {
    await assertFails(write(telemetry({ waterLevelCm: -0.01 })));
  });
  it("denies an unknown telemetry field", async () => {
    await assertFails(write(telemetry({ admin: true })));
  });
  it("denies pointId or readingId in the payload because those identities are in the database path", async () => {
    await assertFails(write({ ...telemetry(), pointId: "POINT-001", readingId: "READING-SCHEMA" }));
  });
});

describe("historical uniqueness and latest-reading ordering", () => {
  it("denies overwriting an existing historical reading ID", async () => {
    await assertFails(set(ref(deviceDb(0), "readings/POINT-001/READING-EXISTING"), telemetry({ waterLevelCm: 9 })));
  });
  it("denies replacing latestReadings with an older measuredAt timestamp", async () => {
    await assertFails(set(ref(deviceDb(0), "latestReadings/POINT-001"), telemetry({ measuredAt: 1_799_999_999_999 })));
  });
  it("allows replacing latestReadings with a newer measuredAt timestamp", async () => {
    await assertSucceeds(set(ref(deviceDb(0), "latestReadings/POINT-001"), telemetry({ measuredAt: 1_800_000_000_001 })));
  });
});

describe("administrator permissions", () => {
  it("allows an administrator to read monitoring data", async () => {
    await assertSucceeds(get(ref(adminDb(), "monitoringPoints")));
  });
  it("allows an administrator to manage threshold configuration", async () => {
    await assertSucceeds(update(ref(adminDb(), "thresholds/current"), { safeMaxExclusiveCm: 6 }));
  });
  it("allows an administrator to manage device assignment and activation", async () => {
    await assertSucceeds(update(ref(adminDb(), "devices/NODE-001"), { pointId: "POINT-001", isActive: false }));
  });
  it("lets a newly provisioned device publish once its role and device records agree", async () => {
    await assertSucceeds(set(ref(adminDb(), `accountRoles/${IDS.devices[2].uid}`), {
      role: "device", nodeId: "NODE-003", pointId: "POINT-003",
    }));
    await assertSucceeds(update(ref(adminDb(), "devices/NODE-003"), { isActive: true }));
    await assertSucceeds(set(ref(deviceDb(2), "readings/POINT-003/READING-PROVISIONED"), telemetry({ nodeId: "NODE-003" })));
  });
  it("allows an administrator to manage monitoring point metadata", async () => {
    await assertSucceeds(update(ref(adminDb(), "monitoringPoints/POINT-001"), { name: "Updated test point" }));
  });
  it("allows an administrator to provision a device role document with nodeId and pointId", async () => {
    await assertSucceeds(set(ref(adminDb(), "accountRoles/test-new-device"), {
      role: "device", nodeId: "NODE-004", pointId: "POINT-004",
    }));
  });
});

describe("accountRoles schema validation", () => {
  const writeRole = (uid, value) => set(ref(adminDb(), `accountRoles/${uid}`), value);

  it("denies a device role document without nodeId and pointId", async () => {
    await assertFails(writeRole("test-node-004", { role: "device" }));
  });
  it("denies a device role document with nodeId but no pointId", async () => {
    await assertFails(writeRole("test-node-004", { role: "device", nodeId: "NODE-004" }));
  });
  it("denies nodeId on a user role document", async () => {
    await assertFails(writeRole("test-other-user", { role: "user", nodeId: "NODE-004" }));
  });
  it("denies pointId on an admin role document", async () => {
    await assertFails(writeRole("test-other-admin", { role: "admin", pointId: "POINT-004" }));
  });
  it("denies a role document with no role field", async () => {
    await assertFails(writeRole("test-node-004", { nodeId: "NODE-004", pointId: "POINT-004" }));
  });
  it("denies an unknown field on a role document", async () => {
    await assertFails(writeRole("test-other-user", { role: "user", note: "anything" }));
  });
  it("denies a non-string nodeId", async () => {
    await assertFails(writeRole("test-node-004", { role: "device", nodeId: 4, pointId: "POINT-004" }));
  });
  it("denies a fresh account self-registering as a device", async () => {
    await assertFails(set(ref(freshUserDb(), `accountRoles/${IDS.freshMobileUid}`), {
      role: "device", nodeId: "NODE-004", pointId: "POINT-004",
    }));
  });
  it("denies a device role whose nodeId disagrees with the devices registry entry", async () => {
    // accountRoles now says NODE-002/POINT-001, but devices/NODE-002 belongs to
    // NODE-002's account, so the write rule's cross-check denies telemetry.
    await assertSucceeds(writeRole(IDS.devices[0].uid, { role: "device", nodeId: "NODE-002", pointId: "POINT-001" }));
    await assertFails(set(ref(deviceDb(0), "readings/POINT-001/READING-MISMATCHED-NODE"), telemetry()));
  });
});
