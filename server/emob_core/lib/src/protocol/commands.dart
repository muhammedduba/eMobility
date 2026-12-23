/// One-byte commands written to the scooter's write characteristic.
///
/// The first block is the original firmware set; the second block is the
/// extension the simulator (and the next firmware) understands.
class ScooterCommand {
  static const int lock = 98;
  static const int unlock = 99;
  static const int restart = 100;
  static const int powerOff = 101;
  static const int activate = 102;
  static const int light = 104;
  static const int modeNormal = 78; // 'N'
  static const int modeEco = 69; // 'E'
  static const int modeSport = 83; // 'S'

  /// Any byte in this range is a speed limit in km/h.
  static const int minSpeedLimit = 5;
  static const int maxSpeedLimit = 22;

  // extensions
  /// Beep the buzzer and blink the lights for a few seconds.
  static const int ring = 105;

  /// Ask for an immediate frame (diagnostics scan).
  static const int requestFrame = 106;

  static bool isSpeedLimit(int b) => b >= minSpeedLimit && b <= maxSpeedLimit;

  static int forMode(int mode) => switch (mode) {
        1 => modeEco,
        2 => modeSport,
        _ => modeNormal,
      };

  static String describe(int b) {
    if (isSpeedLimit(b)) return 'speed limit $b km/h';
    return switch (b) {
      lock => 'lock',
      unlock => 'unlock',
      restart => 'restart',
      powerOff => 'power off',
      activate => 'activate',
      light => 'light toggle',
      modeNormal => 'normal mode',
      modeEco => 'eco mode',
      modeSport => 'sport mode',
      ring => 'ring',
      requestFrame => 'request frame',
      _ => 'unknown ($b)',
    };
  }

  /// Named commands accepted by the REST API (dashboard).
  static int? fromName(String name, {int? value}) => switch (name) {
        'lock' => lock,
        'unlock' => unlock,
        'restart' => restart,
        'powerOff' => powerOff,
        'activate' => activate,
        'light' => light,
        'ring' => ring,
        'modeNormal' => modeNormal,
        'modeEco' => modeEco,
        'modeSport' => modeSport,
        'speedLimit' => value?.clamp(minSpeedLimit, maxSpeedLimit),
        _ => null,
      };
}

/// GATT identifiers of the scooter controller.
class ScooterGatt {
  static const String service = 'f9db461d-cc63-45ed-b796-c4ec40818990';
  static const String write = 'b8a76511-6950-46c6-99a7-24729ce5a2e2';
  static const String notify = '972290f3-e0f6-4a44-8ace-e554f7392479';
}

/// Controller fault codes (see the scooter controller manual).
class ScooterErrors {
  static const Map<int, String> en = {
    10: 'Abnormal communication between instrument panel and main control panel, please check related wiring.',
    11: 'Abnormal A phase current sampling of the motor, please check the main control panel.',
    12: 'Abnormal B phase current sampling of the motor, please check the main control panel.',
    13: 'Abnormal C phase current sampling of the motor, please check the main control panel.',
    14: 'Abnormal accelerator Hall, please check accelerator twist grip, instrument panel and related wiring.',
    15: 'Abnormal brake Hall, please check brake twist grip, instrument panel and related wiring.',
    16: 'Built-in battery abnormality in MOS switch, please check the main control panel.',
    17: 'External battery abnormality in Mos switch, please check the main control panel.',
    18: 'Abnormal motor Hall, please check motor, main control panel related wiring.',
    19: 'Built-in battery abnormality in voltage detection, please check built-int battery, main control panel and related wiring.',
    20: 'External battery abnormality in voltage detection, please check External battery, main control panel and related wiring.',
    21: 'Built-in battery abnormality in communication, please check built-int battery, main control panel and related wiring.',
    22: 'Built-in battery password is wrong, please replace the battery.',
    23: 'Built-in battery is in default serial number, please replace the battery.',
    24: 'System voltage detection abnormal, please check the main control panel.',
    26: 'Flash save error, please check the main control panel.',
    27: 'Master control password is wrong, please replace the main control panel.',
    28: 'Short circuit in motor driven upper MOS bridge, please check the main control panel.',
    29: 'Failure in motor driven upper MOS bridge, please check the main control panel.',
    30: 'Program skip error, please check the main control panel.',
    35: 'Vehicle is in default serial number, please replace the main control panel.',
    36: '2+4 connector failure or external battery charging wire failure.',
    37: 'Charging base failure or built-int battery charging wire failure.',
    39: 'Built-in battery temperature sensor abnormality, please replace the battery.',
    40: 'Controller temperature sensor abnormality, please check the main control panel.',
    41: 'External battery temperature sensor abnormality, please replace the battery.',
    42: 'External battery abnormality in communication, please check external battery, main control panel and related wiring.',
    43: 'External battery password is wrong, please replace the battery.',
    44: 'External battery is in default serial number, please replace the battery.',
  };

  /// Which part of the scooter a code points at, for diagnostics.
  static String area(int code) {
    if (code == 10) return 'display';
    if (code >= 11 && code <= 13 || code == 18 || code == 28 || code == 29) {
      return 'motor';
    }
    if (code == 14 || code == 15) return 'controls';
    if ((code >= 16 && code <= 23) ||
        code == 39 ||
        code == 41 ||
        (code >= 42 && code <= 44) ||
        code == 36 ||
        code == 37) {
      return 'battery';
    }
    return 'controller';
  }

  /// Codes that make the scooter unsafe to ride.
  static bool isCritical(int code) =>
      const {11, 12, 13, 15, 18, 28, 29, 24}.contains(code);
}
