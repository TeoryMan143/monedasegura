// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fake_labels_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LabelValues {

 Verdict get verdict; ConfidenceLevel get confidence; Severity? get severity; String? get justification; List<FraudType> get fraudTypes;
/// Create a copy of LabelValues
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LabelValuesCopyWith<LabelValues> get copyWith => _$LabelValuesCopyWithImpl<LabelValues>(this as LabelValues, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LabelValues;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LabelValues&&(identical(other.verdict, _this.verdict) || other.verdict == _this.verdict)&&(identical(other.confidence, _this.confidence) || other.confidence == _this.confidence)&&(identical(other.severity, _this.severity) || other.severity == _this.severity)&&(identical(other.justification, _this.justification) || other.justification == _this.justification)&&const DeepCollectionEquality().equals(other.fraudTypes, _this.fraudTypes));
}


@override
int get hashCode {
  final _this = this as LabelValues;
  return Object.hash(runtimeType,_this.verdict,_this.confidence,_this.severity,_this.justification,const DeepCollectionEquality().hash(_this.fraudTypes));
}

@override
String toString() {
  final _this = this as LabelValues;
  return 'LabelValues(verdict: ${_this.verdict}, confidence: ${_this.confidence}, severity: ${_this.severity}, justification: ${_this.justification}, fraudTypes: ${_this.fraudTypes})';
}


}

/// @nodoc
abstract mixin class $LabelValuesCopyWith<$Res>  {
  factory $LabelValuesCopyWith(LabelValues value, $Res Function(LabelValues) _then) = _$LabelValuesCopyWithImpl;
@useResult
$Res call({
 Verdict verdict, ConfidenceLevel confidence, Severity? severity, String? justification, List<FraudType> fraudTypes
});




}
/// @nodoc
class _$LabelValuesCopyWithImpl<$Res>
    implements $LabelValuesCopyWith<$Res> {
  _$LabelValuesCopyWithImpl(this._self, this._then);

  final LabelValues _self;
  final $Res Function(LabelValues) _then;

/// Create a copy of LabelValues
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? verdict = null,Object? confidence = null,Object? severity = freezed,Object? justification = freezed,Object? fraudTypes = null,}) {
  return _then(LabelValues(
verdict: null == verdict ? _self.verdict : verdict // ignore: cast_nullable_to_non_nullable
as Verdict,confidence: null == confidence ? _self.confidence : confidence // ignore: cast_nullable_to_non_nullable
as ConfidenceLevel,severity: freezed == severity ? _self.severity : severity // ignore: cast_nullable_to_non_nullable
as Severity?,justification: freezed == justification ? _self.justification : justification // ignore: cast_nullable_to_non_nullable
as String?,fraudTypes: null == fraudTypes ? _self.fraudTypes : fraudTypes // ignore: cast_nullable_to_non_nullable
as List<FraudType>,
  ));
}

}


/// Adds pattern-matching-related methods to [LabelValues].
extension LabelValuesPatterns on LabelValues {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LabelValues value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LabelValues() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LabelValues value)  $default,){
final _that = this;
switch (_that) {
case _LabelValues():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LabelValues value)?  $default,){
final _that = this;
switch (_that) {
case _LabelValues() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Verdict verdict,  ConfidenceLevel confidence,  Severity? severity,  String? justification,  List<FraudType> fraudTypes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LabelValues() when $default != null:
return $default(_that.verdict,_that.confidence,_that.severity,_that.justification,_that.fraudTypes);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Verdict verdict,  ConfidenceLevel confidence,  Severity? severity,  String? justification,  List<FraudType> fraudTypes)  $default,) {final _that = this;
switch (_that) {
case _LabelValues():
return $default(_that.verdict,_that.confidence,_that.severity,_that.justification,_that.fraudTypes);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Verdict verdict,  ConfidenceLevel confidence,  Severity? severity,  String? justification,  List<FraudType> fraudTypes)?  $default,) {final _that = this;
switch (_that) {
case _LabelValues() when $default != null:
return $default(_that.verdict,_that.confidence,_that.severity,_that.justification,_that.fraudTypes);case _:
  return null;

}
}

}

/// @nodoc


class _LabelValues implements LabelValues {
  const _LabelValues({required this.verdict, required this.confidence, this.severity, this.justification,  List<FraudType> fraudTypes = const <FraudType>[]}): _fraudTypes = fraudTypes;
  

@override final  Verdict verdict;
@override final  ConfidenceLevel confidence;
@override final  Severity? severity;
@override final  String? justification;
 final  List<FraudType> _fraudTypes;
@override@JsonKey() List<FraudType> get fraudTypes {
  if (_fraudTypes is EqualUnmodifiableListView) return _fraudTypes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_fraudTypes);
}


/// Create a copy of LabelValues
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LabelValuesCopyWith<_LabelValues> get copyWith => __$LabelValuesCopyWithImpl<_LabelValues>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LabelValues&&(identical(other.verdict, verdict) || other.verdict == verdict)&&(identical(other.confidence, confidence) || other.confidence == confidence)&&(identical(other.severity, severity) || other.severity == severity)&&(identical(other.justification, justification) || other.justification == justification)&&const DeepCollectionEquality().equals(other.fraudTypes, _fraudTypes));
}


@override
int get hashCode {
    return Object.hash(runtimeType,verdict,confidence,severity,justification,const DeepCollectionEquality().hash(_fraudTypes));
}

@override
String toString() {
    return 'LabelValues(verdict: $verdict, confidence: $confidence, severity: $severity, justification: $justification, fraudTypes: $fraudTypes)';
}


}

/// @nodoc
abstract mixin class _$LabelValuesCopyWith<$Res> implements $LabelValuesCopyWith<$Res> {
  factory _$LabelValuesCopyWith(_LabelValues value, $Res Function(_LabelValues) _then) = __$LabelValuesCopyWithImpl;
@override @useResult
$Res call({
 Verdict verdict, ConfidenceLevel confidence, Severity? severity, String? justification, List<FraudType> fraudTypes
});




}
/// @nodoc
class __$LabelValuesCopyWithImpl<$Res>
    implements _$LabelValuesCopyWith<$Res> {
  __$LabelValuesCopyWithImpl(this._self, this._then);

  final _LabelValues _self;
  final $Res Function(_LabelValues) _then;

/// Create a copy of LabelValues
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? verdict = null,Object? confidence = null,Object? severity = freezed,Object? justification = freezed,Object? fraudTypes = null,}) {
  return _then(_LabelValues(
verdict: null == verdict ? _self.verdict : verdict // ignore: cast_nullable_to_non_nullable
as Verdict,confidence: null == confidence ? _self.confidence : confidence // ignore: cast_nullable_to_non_nullable
as ConfidenceLevel,severity: freezed == severity ? _self.severity : severity // ignore: cast_nullable_to_non_nullable
as Severity?,justification: freezed == justification ? _self.justification : justification // ignore: cast_nullable_to_non_nullable
as String?,fraudTypes: null == fraudTypes ? _self._fraudTypes : fraudTypes // ignore: cast_nullable_to_non_nullable
as List<FraudType>,
  ));
}


}

/// @nodoc
mixin _$FakeLabel {

 int get transactionId; LabelValues get values;/// The last analyst who saved it.
 String get analystId; String get analystName; DateTime get createdAt; DateTime get updatedAt;/// 1 when created, plus one per edit.
 int get version;
/// Create a copy of FakeLabel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FakeLabelCopyWith<FakeLabel> get copyWith => _$FakeLabelCopyWithImpl<FakeLabel>(this as FakeLabel, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FakeLabel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FakeLabel&&(identical(other.transactionId, _this.transactionId) || other.transactionId == _this.transactionId)&&(identical(other.values, _this.values) || other.values == _this.values)&&(identical(other.analystId, _this.analystId) || other.analystId == _this.analystId)&&(identical(other.analystName, _this.analystName) || other.analystName == _this.analystName)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.version, _this.version) || other.version == _this.version));
}


@override
int get hashCode {
  final _this = this as FakeLabel;
  return Object.hash(runtimeType,_this.transactionId,_this.values,_this.analystId,_this.analystName,_this.createdAt,_this.updatedAt,_this.version);
}

@override
String toString() {
  final _this = this as FakeLabel;
  return 'FakeLabel(transactionId: ${_this.transactionId}, values: ${_this.values}, analystId: ${_this.analystId}, analystName: ${_this.analystName}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt}, version: ${_this.version})';
}


}

/// @nodoc
abstract mixin class $FakeLabelCopyWith<$Res>  {
  factory $FakeLabelCopyWith(FakeLabel value, $Res Function(FakeLabel) _then) = _$FakeLabelCopyWithImpl;
@useResult
$Res call({
 int transactionId, LabelValues values, String analystId, String analystName, DateTime createdAt, DateTime updatedAt, int version
});


$LabelValuesCopyWith<$Res> get values;

}
/// @nodoc
class _$FakeLabelCopyWithImpl<$Res>
    implements $FakeLabelCopyWith<$Res> {
  _$FakeLabelCopyWithImpl(this._self, this._then);

  final FakeLabel _self;
  final $Res Function(FakeLabel) _then;

/// Create a copy of FakeLabel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? transactionId = null,Object? values = null,Object? analystId = null,Object? analystName = null,Object? createdAt = null,Object? updatedAt = null,Object? version = null,}) {
  return _then(FakeLabel(
transactionId: null == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as int,values: null == values ? _self.values : values // ignore: cast_nullable_to_non_nullable
as LabelValues,analystId: null == analystId ? _self.analystId : analystId // ignore: cast_nullable_to_non_nullable
as String,analystName: null == analystName ? _self.analystName : analystName // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of FakeLabel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LabelValuesCopyWith<$Res> get values {
  
  return $LabelValuesCopyWith<$Res>(_self.values, (value) {
    return _then(_self.copyWith(values: value));
  });
}
}


/// Adds pattern-matching-related methods to [FakeLabel].
extension FakeLabelPatterns on FakeLabel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FakeLabel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FakeLabel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FakeLabel value)  $default,){
final _that = this;
switch (_that) {
case _FakeLabel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FakeLabel value)?  $default,){
final _that = this;
switch (_that) {
case _FakeLabel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int transactionId,  LabelValues values,  String analystId,  String analystName,  DateTime createdAt,  DateTime updatedAt,  int version)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FakeLabel() when $default != null:
return $default(_that.transactionId,_that.values,_that.analystId,_that.analystName,_that.createdAt,_that.updatedAt,_that.version);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int transactionId,  LabelValues values,  String analystId,  String analystName,  DateTime createdAt,  DateTime updatedAt,  int version)  $default,) {final _that = this;
switch (_that) {
case _FakeLabel():
return $default(_that.transactionId,_that.values,_that.analystId,_that.analystName,_that.createdAt,_that.updatedAt,_that.version);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int transactionId,  LabelValues values,  String analystId,  String analystName,  DateTime createdAt,  DateTime updatedAt,  int version)?  $default,) {final _that = this;
switch (_that) {
case _FakeLabel() when $default != null:
return $default(_that.transactionId,_that.values,_that.analystId,_that.analystName,_that.createdAt,_that.updatedAt,_that.version);case _:
  return null;

}
}

}

/// @nodoc


class _FakeLabel implements FakeLabel {
  const _FakeLabel({required this.transactionId, required this.values, required this.analystId, required this.analystName, required this.createdAt, required this.updatedAt, required this.version});
  

@override final  int transactionId;
@override final  LabelValues values;
/// The last analyst who saved it.
@override final  String analystId;
@override final  String analystName;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;
/// 1 when created, plus one per edit.
@override final  int version;

/// Create a copy of FakeLabel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FakeLabelCopyWith<_FakeLabel> get copyWith => __$FakeLabelCopyWithImpl<_FakeLabel>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FakeLabel&&(identical(other.transactionId, transactionId) || other.transactionId == transactionId)&&(identical(other.values, values) || other.values == values)&&(identical(other.analystId, analystId) || other.analystId == analystId)&&(identical(other.analystName, analystName) || other.analystName == analystName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.version, version) || other.version == version));
}


@override
int get hashCode {
    return Object.hash(runtimeType,transactionId,values,analystId,analystName,createdAt,updatedAt,version);
}

@override
String toString() {
    return 'FakeLabel(transactionId: $transactionId, values: $values, analystId: $analystId, analystName: $analystName, createdAt: $createdAt, updatedAt: $updatedAt, version: $version)';
}


}

/// @nodoc
abstract mixin class _$FakeLabelCopyWith<$Res> implements $FakeLabelCopyWith<$Res> {
  factory _$FakeLabelCopyWith(_FakeLabel value, $Res Function(_FakeLabel) _then) = __$FakeLabelCopyWithImpl;
@override @useResult
$Res call({
 int transactionId, LabelValues values, String analystId, String analystName, DateTime createdAt, DateTime updatedAt, int version
});


@override $LabelValuesCopyWith<$Res> get values;

}
/// @nodoc
class __$FakeLabelCopyWithImpl<$Res>
    implements _$FakeLabelCopyWith<$Res> {
  __$FakeLabelCopyWithImpl(this._self, this._then);

  final _FakeLabel _self;
  final $Res Function(_FakeLabel) _then;

/// Create a copy of FakeLabel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? transactionId = null,Object? values = null,Object? analystId = null,Object? analystName = null,Object? createdAt = null,Object? updatedAt = null,Object? version = null,}) {
  return _then(_FakeLabel(
transactionId: null == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as int,values: null == values ? _self.values : values // ignore: cast_nullable_to_non_nullable
as LabelValues,analystId: null == analystId ? _self.analystId : analystId // ignore: cast_nullable_to_non_nullable
as String,analystName: null == analystName ? _self.analystName : analystName // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of FakeLabel
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LabelValuesCopyWith<$Res> get values {
  
  return $LabelValuesCopyWith<$Res>(_self.values, (value) {
    return _then(_self.copyWith(values: value));
  });
}
}

/// @nodoc
mixin _$FakeAuditEntry {

 AuditAction get action; String get analystId; String get analystName; DateTime get createdAt; int get transactionId;/// Null when the label is created.
 Map<String, Object?>? get oldValue; Map<String, Object?> get newValue;
/// Create a copy of FakeAuditEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FakeAuditEntryCopyWith<FakeAuditEntry> get copyWith => _$FakeAuditEntryCopyWithImpl<FakeAuditEntry>(this as FakeAuditEntry, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FakeAuditEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FakeAuditEntry&&(identical(other.action, _this.action) || other.action == _this.action)&&(identical(other.analystId, _this.analystId) || other.analystId == _this.analystId)&&(identical(other.analystName, _this.analystName) || other.analystName == _this.analystName)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.transactionId, _this.transactionId) || other.transactionId == _this.transactionId)&&const DeepCollectionEquality().equals(other.oldValue, _this.oldValue)&&const DeepCollectionEquality().equals(other.newValue, _this.newValue));
}


@override
int get hashCode {
  final _this = this as FakeAuditEntry;
  return Object.hash(runtimeType,_this.action,_this.analystId,_this.analystName,_this.createdAt,_this.transactionId,const DeepCollectionEquality().hash(_this.oldValue),const DeepCollectionEquality().hash(_this.newValue));
}

@override
String toString() {
  final _this = this as FakeAuditEntry;
  return 'FakeAuditEntry(action: ${_this.action}, analystId: ${_this.analystId}, analystName: ${_this.analystName}, createdAt: ${_this.createdAt}, transactionId: ${_this.transactionId}, oldValue: ${_this.oldValue}, newValue: ${_this.newValue})';
}


}

/// @nodoc
abstract mixin class $FakeAuditEntryCopyWith<$Res>  {
  factory $FakeAuditEntryCopyWith(FakeAuditEntry value, $Res Function(FakeAuditEntry) _then) = _$FakeAuditEntryCopyWithImpl;
@useResult
$Res call({
 AuditAction action, String analystId, String analystName, DateTime createdAt, int transactionId, Map<String, Object?>? oldValue, Map<String, Object?> newValue
});




}
/// @nodoc
class _$FakeAuditEntryCopyWithImpl<$Res>
    implements $FakeAuditEntryCopyWith<$Res> {
  _$FakeAuditEntryCopyWithImpl(this._self, this._then);

  final FakeAuditEntry _self;
  final $Res Function(FakeAuditEntry) _then;

/// Create a copy of FakeAuditEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? action = null,Object? analystId = null,Object? analystName = null,Object? createdAt = null,Object? transactionId = null,Object? oldValue = freezed,Object? newValue = null,}) {
  return _then(FakeAuditEntry(
action: null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as AuditAction,analystId: null == analystId ? _self.analystId : analystId // ignore: cast_nullable_to_non_nullable
as String,analystName: null == analystName ? _self.analystName : analystName // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,transactionId: null == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as int,oldValue: freezed == oldValue ? _self.oldValue : oldValue // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,newValue: null == newValue ? _self.newValue : newValue // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}

}


/// Adds pattern-matching-related methods to [FakeAuditEntry].
extension FakeAuditEntryPatterns on FakeAuditEntry {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FakeAuditEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FakeAuditEntry() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FakeAuditEntry value)  $default,){
final _that = this;
switch (_that) {
case _FakeAuditEntry():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FakeAuditEntry value)?  $default,){
final _that = this;
switch (_that) {
case _FakeAuditEntry() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AuditAction action,  String analystId,  String analystName,  DateTime createdAt,  int transactionId,  Map<String, Object?>? oldValue,  Map<String, Object?> newValue)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FakeAuditEntry() when $default != null:
return $default(_that.action,_that.analystId,_that.analystName,_that.createdAt,_that.transactionId,_that.oldValue,_that.newValue);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AuditAction action,  String analystId,  String analystName,  DateTime createdAt,  int transactionId,  Map<String, Object?>? oldValue,  Map<String, Object?> newValue)  $default,) {final _that = this;
switch (_that) {
case _FakeAuditEntry():
return $default(_that.action,_that.analystId,_that.analystName,_that.createdAt,_that.transactionId,_that.oldValue,_that.newValue);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AuditAction action,  String analystId,  String analystName,  DateTime createdAt,  int transactionId,  Map<String, Object?>? oldValue,  Map<String, Object?> newValue)?  $default,) {final _that = this;
switch (_that) {
case _FakeAuditEntry() when $default != null:
return $default(_that.action,_that.analystId,_that.analystName,_that.createdAt,_that.transactionId,_that.oldValue,_that.newValue);case _:
  return null;

}
}

}

/// @nodoc


class _FakeAuditEntry implements FakeAuditEntry {
  const _FakeAuditEntry({required this.action, required this.analystId, required this.analystName, required this.createdAt, required this.transactionId,  Map<String, Object?>? oldValue, required  Map<String, Object?> newValue}): _oldValue = oldValue,_newValue = newValue;
  

@override final  AuditAction action;
@override final  String analystId;
@override final  String analystName;
@override final  DateTime createdAt;
@override final  int transactionId;
/// Null when the label is created.
 final  Map<String, Object?>? _oldValue;
/// Null when the label is created.
@override Map<String, Object?>? get oldValue {
  final value = _oldValue;
  if (value == null) return null;
  if (_oldValue is EqualUnmodifiableMapView) return _oldValue;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}

 final  Map<String, Object?> _newValue;
@override Map<String, Object?> get newValue {
  if (_newValue is EqualUnmodifiableMapView) return _newValue;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_newValue);
}


/// Create a copy of FakeAuditEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FakeAuditEntryCopyWith<_FakeAuditEntry> get copyWith => __$FakeAuditEntryCopyWithImpl<_FakeAuditEntry>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FakeAuditEntry&&(identical(other.action, action) || other.action == action)&&(identical(other.analystId, analystId) || other.analystId == analystId)&&(identical(other.analystName, analystName) || other.analystName == analystName)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.transactionId, transactionId) || other.transactionId == transactionId)&&const DeepCollectionEquality().equals(other.oldValue, _oldValue)&&const DeepCollectionEquality().equals(other.newValue, _newValue));
}


@override
int get hashCode {
    return Object.hash(runtimeType,action,analystId,analystName,createdAt,transactionId,const DeepCollectionEquality().hash(_oldValue),const DeepCollectionEquality().hash(_newValue));
}

@override
String toString() {
    return 'FakeAuditEntry(action: $action, analystId: $analystId, analystName: $analystName, createdAt: $createdAt, transactionId: $transactionId, oldValue: $oldValue, newValue: $newValue)';
}


}

/// @nodoc
abstract mixin class _$FakeAuditEntryCopyWith<$Res> implements $FakeAuditEntryCopyWith<$Res> {
  factory _$FakeAuditEntryCopyWith(_FakeAuditEntry value, $Res Function(_FakeAuditEntry) _then) = __$FakeAuditEntryCopyWithImpl;
@override @useResult
$Res call({
 AuditAction action, String analystId, String analystName, DateTime createdAt, int transactionId, Map<String, Object?>? oldValue, Map<String, Object?> newValue
});




}
/// @nodoc
class __$FakeAuditEntryCopyWithImpl<$Res>
    implements _$FakeAuditEntryCopyWith<$Res> {
  __$FakeAuditEntryCopyWithImpl(this._self, this._then);

  final _FakeAuditEntry _self;
  final $Res Function(_FakeAuditEntry) _then;

/// Create a copy of FakeAuditEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? action = null,Object? analystId = null,Object? analystName = null,Object? createdAt = null,Object? transactionId = null,Object? oldValue = freezed,Object? newValue = null,}) {
  return _then(_FakeAuditEntry(
action: null == action ? _self.action : action // ignore: cast_nullable_to_non_nullable
as AuditAction,analystId: null == analystId ? _self.analystId : analystId // ignore: cast_nullable_to_non_nullable
as String,analystName: null == analystName ? _self.analystName : analystName // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,transactionId: null == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as int,oldValue: freezed == oldValue ? _self._oldValue : oldValue // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,newValue: null == newValue ? _self._newValue : newValue // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>,
  ));
}


}

// dart format on
