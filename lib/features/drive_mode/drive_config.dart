/// The build flag of drive mode (SF-12): `--dart-define=DRIVE_MODE=true`.
/// OFF by default, until the plate blur was checked on a real car (R-3).
const bool driveModeFlag = bool.fromEnvironment('DRIVE_MODE');

/// Slower than this, the vehicle counts as standing: 5 km/h.
const double standingSpeed = 5 / 3.6; // metres per second

/// ... when it stays that slow for this long.
const Duration standingTime = Duration(seconds: 2);

/// Without a new position for this long there is no GPS signal.
const Duration signalLostAfter = Duration(seconds: 5);

/// Photos per phone per day, because the AI quota is free and shared (R-2).
const int maxPhotosPerDay = 150;

/// Faces and plates are looked for on the larger image, where small plates
/// are still readable. The smaller one is saved and sent.
const int blurLongSide = 1920;
const int savedLongSide = 960;

/// Blurred photos that may wait for the AI at the same time.
const int maxWaitingPhotos = 10;

/// Below this confidence a finding is not shown (PRD section 11).
const double minConfidence = 0.5;

/// Automatic photos (SF-13, FR-15): this far apart, and not more often than
/// this, so that the AI and the phone keep up.
const double metersPerPhoto = 50;
const Duration minTimeBetweenPhotos = Duration(seconds: 7);

/// A less exact position is not used to measure the way.
const double maxAccuracyMeters = 25;

/// A shorter step is noise.
const double minStepMeters = 10;

/// Nobody drives this fast in a village (150 km/h): the position jumped.
const double jumpSpeed = 150 / 3.6;

/// Photos that nobody reviewed are deleted from the phone after this (FR-87).
const Duration keepPhotosFor = Duration(days: 7);
