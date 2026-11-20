export const IDS = {
  projectId: "demo-daloy-rtdb-rules-tests",
  mobileUid: "test-mobile-user",
  freshMobileUid: "test-mobile-self-registration",
  adminUid: "test-administrator",
  devices: [
    { uid: "test-node-001", nodeId: "NODE-001", pointId: "POINT-001", isActive: true },
    { uid: "test-node-002", nodeId: "NODE-002", pointId: "POINT-002", isActive: true },
    { uid: "test-node-003", nodeId: "NODE-003", pointId: "POINT-003", isActive: false },
  ],
};

export const telemetry = (overrides = {}) => ({
  nodeId: "NODE-001",
  waterLevelCm: 4.25,
  measuredAt: 1_800_000_000_000,
  receivedAt: 1_800_000_000_100,
  ...overrides,
});

export const seedData = {
  accountRoles: {
    [IDS.mobileUid]: { role: "user" },
    [IDS.adminUid]: { role: "admin" },
    // Role documents carry only role/nodeId/pointId; `$other` validation
    // rejects anything else, so activation lives on devices/{nodeId} alone.
    [IDS.devices[0].uid]: { role: "device", nodeId: "NODE-001", pointId: "POINT-001" },
    [IDS.devices[1].uid]: { role: "device", nodeId: "NODE-002", pointId: "POINT-002" },
    [IDS.devices[2].uid]: { role: "device", nodeId: "NODE-003", pointId: "POINT-003" },
  },
  devices: {
    "NODE-001": { authUid: IDS.devices[0].uid, pointId: "POINT-001", isActive: true },
    "NODE-002": { authUid: IDS.devices[1].uid, pointId: "POINT-002", isActive: true },
    "NODE-003": { authUid: IDS.devices[2].uid, pointId: "POINT-003", isActive: false },
  },
  monitoringPoints: {
    "POINT-001": { isActive: true, name: "Test Point 1" },
    "POINT-002": { isActive: true, name: "Test Point 2" },
    "POINT-003": { isActive: false, name: "Test Point 3" },
  },
  thresholds: {
    current: {
      version: 1,
      unit: "cm",
      safeMaxExclusiveCm: 5,
      cautionMaxExclusiveCm: 10,
      warningMaxExclusiveCm: 15,
      isOfficiallyValidated: false,
    },
  },
};
