import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';

class MigrationPayload extends GeneratedMessage {
  static final BuilderInfo _i =
      BuilderInfo('MigrationPayload', createEmptyInstance: create)
        ..pc<OtpParameters>(1, 'otpParameters', PbFieldType.PM,
            subBuilder: OtpParameters.create)
        ..a<int>(2, 'version', PbFieldType.O3)
        ..a<int>(3, 'batchSize', PbFieldType.O3)
        ..a<int>(4, 'batchIndex', PbFieldType.O3)
        ..a<int>(5, 'batchId', PbFieldType.O3)
        ..hasRequiredFields = false;

  MigrationPayload() : super();
  factory MigrationPayload.fromBuffer(List<int> i,
          [ExtensionRegistry r = ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(i, r);
  factory MigrationPayload.fromJson(String i,
          [ExtensionRegistry r = ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(i, r);

  static MigrationPayload create() => MigrationPayload();

  // --- FIX: This is the missing override ---
  @override
  MigrationPayload createEmptyInstance() => create();

  @override
  MigrationPayload clone() => MigrationPayload()..mergeFromMessage(this);

  @override
  MigrationPayload copyWith(void Function(MigrationPayload) updates) =>
      super.copyWith((message) => updates(message as MigrationPayload))
          as MigrationPayload;

  @override
  BuilderInfo get info_ => _i;

  List<OtpParameters> get otpParameters => $_getList(0);
}

class OtpParameters extends GeneratedMessage {
  static final BuilderInfo _i =
      BuilderInfo('OtpParameters', createEmptyInstance: create)
        ..a<List<int>>(1, 'secret', PbFieldType.OY)
        ..aOS(2, 'name')
        ..aOS(3, 'issuer')
        ..e<Algorithm>(4, 'algorithm', PbFieldType.OE,
            defaultOrMaker: Algorithm.ALGORITHM_UNSPECIFIED,
            valueOf: Algorithm.valueOf,
            enumValues: Algorithm.values)
        ..a<int>(5, 'digits', PbFieldType.O3)
        ..e<DigitCountType>(6, 'type', PbFieldType.OE,
            defaultOrMaker: DigitCountType.DIGIT_COUNT_UNSPECIFIED,
            valueOf: DigitCountType.valueOf,
            enumValues: DigitCountType.values)
        ..a<Int64>(7, 'counter', PbFieldType.O6)
        ..hasRequiredFields = false;

  OtpParameters() : super();
  static OtpParameters create() => OtpParameters();

  // --- FIX: This is the missing override ---
  @override
  OtpParameters createEmptyInstance() => create();

  @override
  OtpParameters clone() => OtpParameters()..mergeFromMessage(this);

  @override
  OtpParameters copyWith(void Function(OtpParameters) updates) =>
      super.copyWith((message) => updates(message as OtpParameters))
          as OtpParameters;

  @override
  BuilderInfo get info_ => _i;

  List<int> get secret => $_getN(0);
  String get name => $_getSZ(1);
  String get issuer => $_getSZ(2);
  Algorithm get algorithm => $_getN(3);
  int get digits => $_getIZ(4);
  DigitCountType get type => $_getN(5);
  Int64 get counter => $_getI64(6);
}

class Algorithm extends ProtobufEnum {
  static const Algorithm ALGORITHM_UNSPECIFIED =
      Algorithm._(0, 'ALGORITHM_UNSPECIFIED');
  static const Algorithm ALGORITHM_SHA1 = Algorithm._(1, 'ALGORITHM_SHA1');
  static const Algorithm ALGORITHM_SHA256 = Algorithm._(2, 'ALGORITHM_SHA256');
  static const Algorithm ALGORITHM_SHA512 = Algorithm._(3, 'ALGORITHM_SHA512');
  static const Algorithm ALGORITHM_MD5 = Algorithm._(4, 'ALGORITHM_MD5');

  static const List<Algorithm> values = [
    ALGORITHM_UNSPECIFIED,
    ALGORITHM_SHA1,
    ALGORITHM_SHA256,
    ALGORITHM_SHA512,
    ALGORITHM_MD5,
  ];

  static final Map<int, Algorithm> _byValue = ProtobufEnum.initByValue(values);
  static Algorithm? valueOf(int value) => _byValue[value];

  const Algorithm._(int v, String n) : super(v, n);
}

class DigitCountType extends ProtobufEnum {
  static const DigitCountType DIGIT_COUNT_UNSPECIFIED =
      DigitCountType._(0, 'DIGIT_COUNT_UNSPECIFIED');
  static const DigitCountType DIGIT_COUNT_SIX =
      DigitCountType._(1, 'DIGIT_COUNT_SIX');
  static const DigitCountType DIGIT_COUNT_EIGHT =
      DigitCountType._(2, 'DIGIT_COUNT_EIGHT');

  static const List<DigitCountType> values = [
    DIGIT_COUNT_UNSPECIFIED,
    DIGIT_COUNT_SIX,
    DIGIT_COUNT_EIGHT,
  ];

  static final Map<int, DigitCountType> _byValue =
      ProtobufEnum.initByValue(values);
  static DigitCountType? valueOf(int value) => _byValue[value];

  const DigitCountType._(int v, String n) : super(v, n);
}
