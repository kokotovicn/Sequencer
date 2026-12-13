import 'package:ffi/ffi.dart';

import 'dart:ffi';

const _clockMonotonic = 1;

final class _Timespec extends Struct {
  @Long()
  external int seconds;
  @Long()
  external int nanoseconds;
}

final _clockGettime = DynamicLibrary.open('libc.so')
    .lookupFunction<
      Int32 Function(Int32, Pointer<_Timespec>),
      int Function(int, Pointer<_Timespec>)
    >('clock_gettime');
final _timespec = calloc<_Timespec>();

int hostNanos() {
  _clockGettime(_clockMonotonic, _timespec);
  return _timespec.ref.seconds * 1000000000 + _timespec.ref.nanoseconds;
}
