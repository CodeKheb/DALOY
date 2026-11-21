import 'package:daloy/data/dtos/account_role_dto.dart';
import 'package:daloy/data/dtos/dto_contract.dart';
import 'package:daloy/data/dtos/historical_readings_dtos.dart';
import 'package:daloy/data/dtos/latest_reading_dto.dart';
import 'package:daloy/data/dtos/monitoring_point_dto.dart';
import 'package:daloy/data/dtos/threshold_dto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LatestReadingDto', () {
    test('parses the documented shape', () {
      final reading = LatestReadingDto.fromBody('POINT-001', {
        'nodeId': 'NODE-001',
        'waterLevelCm': 12.5,
        'measuredAt': 1700000000000,
        'receivedAt': 1700000000198,
      });

      expect(reading, isNotNull);
      expect(reading!.pointId, 'POINT-001');
      expect(reading.waterLevelCm, 12.5);
      expect(reading.measuredAt, 1700000000000);
      expect(reading.receivedAt, 1700000000198);
      expect(reading.sequenceNumber, isNull);
    });

    test('null and empty bodies are unavailable, not zero', () {
      expect(LatestReadingDto.fromBody('POINT-001', null), isNull);
      expect(LatestReadingDto.fromBody('POINT-001', <String, Object?>{}), isNull);
    });

    test('missing required field is rejected', () {
      expect(
        () => LatestReadingDto.fromBody('POINT-001', {
          'nodeId': 'NODE-001',
          'measuredAt': 1,
          'receivedAt': 2,
        }),
        throwsA(isA<DataContractException>()),
      );
    });

    test('negative water level is rejected', () {
      expect(
        () => LatestReadingDto.fromBody('POINT-001', {
          'nodeId': 'NODE-001',
          'waterLevelCm': -1,
          'measuredAt': 1,
          'receivedAt': 2,
        }),
        throwsA(isA<DataContractException>()),
      );
    });
  });

  group('HistoricalReadings', () {
    test('uses child keys and sorts by measuredAt', () {
      final history = HistoricalReadings.fromBody('POINT-001', {
        'later': {
          'nodeId': 'NODE-001',
          'waterLevelCm': 8,
          'measuredAt': 2000,
          'receivedAt': 2100,
        },
        'earlier': {
          'nodeId': 'NODE-001',
          'waterLevelCm': 4,
          'measuredAt': 1000,
          'receivedAt': 1100,
        },
      });

      expect(history.readings.map((r) => r.readingId), ['earlier', 'later']);
      expect(history.readings.first.measuredAt, 1000);
    });

    test('null body is an empty history', () {
      expect(HistoricalReadings.fromBody('POINT-001', null).isEmpty, isTrue);
    });
  });

  group('ThresholdDto', () {
    test('preserves deployed names, values, and validation flag', () {
      final thresholds = ThresholdDto.fromBody({
        'current': {
          'version': 1,
          'unit': 'cm',
          'safeMaxExclusiveCm': 5,
          'cautionMaxExclusiveCm': 10,
          'warningMaxExclusiveCm': 15,
          'isOfficiallyValidated': false,
        },
      });

      expect(thresholds, isNotNull);
      expect(thresholds!.safeMaxExclusiveCm, 5);
      expect(thresholds.cautionMaxExclusiveCm, 10);
      expect(thresholds.warningMaxExclusiveCm, 15);
      expect(thresholds.isOfficiallyValidated, isFalse);
    });

    test('missing current does not invent thresholds', () {
      expect(ThresholdDto.fromBody(null), isNull);
      expect(ThresholdDto.fromBody({'current': null}), isNull);
    });

    test('proposed field names are a contract violation', () {
      expect(
        () => ThresholdDto.fromBody({
          'current': {
            'version': 1,
            'unit': 'cm',
            'safeMaxCm': 5,
            'cautionMaxCm': 10,
            'warningMaxExclusiveCm': 15,
            'isOfficiallyValidated': false,
          },
        }),
        throwsA(isA<DataContractException>()),
      );
    });
  });

  group('MonitoringPointDto', () {
    test('key is the pointId and placeholders are flagged', () {
      final point = MonitoringPointDto.fromMap('POINT-001', {
        'name': 'Monitoring Point 1',
        'roadName': 'TBD',
        'latitude': 0.0,
        'longitude': 0.0,
        'isActive': false,
      });

      expect(point.pointId, 'POINT-001');
      expect(point.hasSurveyedCoordinates, isFalse);
      expect(point.hasConfirmedRoadName, isFalse);
      expect(point.isActive, isFalse);
    });

    test('real coordinates and road name are recognized', () {
      final point = MonitoringPointDto.fromMap('POINT-002', {
        'name': 'Road A',
        'roadName': 'Main Street',
        'latitude': 14.6,
        'longitude': 120.9,
        'isActive': true,
      });

      expect(point.hasSurveyedCoordinates, isTrue);
      expect(point.hasConfirmedRoadName, isTrue);
    });
  });

  group('AccountRoleDto', () {
    test('user role parses without device fields', () {
      final role = AccountRoleDto.fromBody({'role': 'user'});
      expect(role!.role, AccountRole.user);
      expect(role.nodeId, isNull);
    });

    test('device role requires nodeId and pointId', () {
      final role = AccountRoleDto.fromBody({
        'role': 'device',
        'nodeId': 'NODE-001',
        'pointId': 'POINT-001',
      });
      expect(role!.role, AccountRole.device);
      expect(role.pointId, 'POINT-001');
    });

    test('null body is unresolved, not a role', () {
      expect(AccountRoleDto.fromBody(null), isNull);
    });

    test('unrecognized role is rejected', () {
      expect(
        () => AccountRoleDto.fromBody({'role': 'operator'}),
        throwsA(isA<DataContractException>()),
      );
    });
  });
}
