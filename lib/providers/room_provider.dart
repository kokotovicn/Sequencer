import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:sequencer/providers/connection_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/services/audio_engine.dart';
import 'package:sequencer/services/clock_sync.dart';
import 'package:sequencer/models/pattern.dart';

const _timeout = Duration(seconds: 8);
const int _graceMs = 60000;
const _checkEvery = Duration(seconds: 5);

typedef RoomMember = ({
  String uid,
  int slot,
  String name,
  bool online,
  int? offlineAt,
});

enum JoinResult { joined, full, failed }

class RoomProvider extends ChangeNotifier {
  RoomProvider(this._sequencer, this._connection, this._clock, this._uid) {
    _wasOnline = _connection.online;
    _connection.addListener(_onConnection);
  }

  final SequencerProvider _sequencer;
  final ConnectionProvider _connection;
  final ClockSync? _clock;
  final String? _uid;

  final _db = FirebaseDatabase.instance;

  int? _room;
  int? _slot;
  String _name = '';
  DatabaseReference? _memberRef;
  String? _base;
  StreamSubscription<DatabaseEvent>? _membersSub;
  StreamSubscription<DatabaseEvent>? _slotSub;
  StreamSubscription<DatabaseEvent>? _workspaceSub;
  List<RoomMember> _members = [];
  Pattern? _saved;
  bool _wasOnline = false;

  int? get room => _room;
  int? get mySlot => _slot;
  List<RoomMember> get members => _members;

  Map<String, Object> get _offline => {
    'online': false,
    'offlineAt': ServerValue.timestamp,
  };

  Timer? _evictTimer;

  void Function()? onEvicted;

  Future<JoinResult> joinRoom(String code, int room, String name) async {
    final base = 'classrooms/$code/rooms/$room';
    final memberRef = _db.ref('$base/members/$_uid');

    int? slot;

    try {
      final existing = await _db.ref('$base/members').get().timeout(_timeout);
      for (final member in _parseMembers(existing.value)) {
        if (isStale(member)) await _evict(base, member);
      }

      slot = await _claimSlot(base);

      if (slot == null) return JoinResult.full;

      await clearLayer(base, slot);

      await memberRef.onDisconnect().update(_offline).timeout(_timeout);
      await memberRef
          .set({'name': name, 'online': true, 'slot': slot})
          .timeout(_timeout);
    } catch (e) {
      freeSlot(base, slot);
      return JoinResult.failed;
    }

    _sequencer.stop();

    _saved = _sequencer.snapshot('');
    _sequencer.mySlot = slot;
    _sequencer.roomScale = room - 1;
    _sequencer.load(Pattern.empty(''));

    _room = room;
    _slot = slot;
    _name = name;
    _base = base;
    _memberRef = memberRef;

    _membersSub = _db.ref('$base/members').onValue.listen(_onMembers);
    _slotSub = _db.ref('$base/slots/$_slot').onValue.listen(_onSlot);
    _workspaceSub = _db
        .ref('$base/workspace')
        .onValue
        .listen((event) => _sequencer.applyWorkspace(event.snapshot.value));
    _evictTimer = Timer.periodic(_checkEvery, (_) => _evictStale());

    _sequencer.onEdit = _write;

    notifyListeners();
    return JoinResult.joined;
  }

  Future<int?> _claimSlot(String base) async {
    final slots = await _db.ref('$base/slots').get().timeout(_timeout);
    for (int k = 0; k < layers; k++) {
      if (slots.child('$k').value == _uid) return k;
    }

    for (int k = 0; k < layers; k++) {
      final result = await _db
          .ref('$base/slots/$k')
          .runTransaction((value) {
            if (value == null || value == _uid) {
              return Transaction.success(_uid);
            }
            return Transaction.abort();
          })
          .timeout(_timeout);
      if (result.committed) return k;
    }
    return null;
  }

  void leave() {
    if (_memberRef == null) return;

    _slotSub?.cancel();
    _memberRef?.onDisconnect().cancel();
    _db.ref('$_base').update({
      'members/$_uid': null,
      'slots/$_slot': null,
      'workspace/layers/l$_slot': null,
    });
    _leaveLocally();
  }

  void _leaveLocally() {
    _sequencer.onEdit = null;
    _slotSub?.cancel();
    _membersSub?.cancel();
    _evictTimer?.cancel();
    _workspaceSub?.cancel();
    _memberRef?.onDisconnect().cancel();
    _sequencer.stop();
    _sequencer.mySlot = 0;
    _sequencer.roomScale = null;
    _sequencer.resetLayerMix(0);
    _sequencer.resetLayerMix(1);
    _sequencer.resetLayerMix(2);
    _sequencer.resetLayerMix(3);
    if (_saved != null) {
      _sequencer.load(_saved!);
    }
    _saved = null;
    _memberRef = null;
    _slot = null;
    _room = null;
    _base = null;
    _members.clear();
    _membersSub = null;
    _workspaceSub = null;
    _slotSub = null;
    _evictTimer = null;
    notifyListeners();
  }

  void _onMembers(DatabaseEvent event) {
    _members = _parseMembers(event.snapshot.value);
    for (int layer = 0; layer < layers; layer++) {
      if (!_members.any((member) => member.slot == layer)) {
        _sequencer.resetLayerMix(layer);
      }
    }
    notifyListeners();
  }

  List<RoomMember> _parseMembers(Object? value) {
    final members = <RoomMember>[];
    if (value is! Map) return members;

    for (final entry in value.entries) {
      final member = entry.value;
      if (member is! Map) continue;
      final slot = member['slot'];
      if (slot is! int) continue;
      final offlineAt = member['offlineAt'];
      members.add((
        uid: '${entry.key}',
        slot: slot,
        name: member['name'] as String? ?? '',
        online: member['online'] == true,
        offlineAt: offlineAt is int ? offlineAt : null,
      ));
    }

    members.sort((a, b) => a.slot.compareTo(b.slot));
    return members;
  }

  void _onSlot(DatabaseEvent event) {
    final slotValue = event.snapshot.value;
    if (slotValue != _uid) {
      _onEvicted();
    }
  }

  void _onEvicted() {
    final memberRef = _memberRef;
    if (memberRef == null) return;

    memberRef.onDisconnect().cancel();
    memberRef.remove();
    _leaveLocally();
    onEvicted?.call();
  }

  Future<void> _onConnection() async {
    final online = _connection.online;
    if (online == _wasOnline) return;
    _wasOnline = online;

    final memberRef = _memberRef;
    final base = _base;
    if (memberRef == null || base == null) return;
    if (!online) return;

    try {
      final slot = (await _db.ref('$base/slots/$_slot').get().timeout(_timeout))
          .value;
      if (_memberRef != memberRef) return;
      if (slot != _uid) {
        _onEvicted();
        return;
      }

      await memberRef.onDisconnect().update(_offline).timeout(_timeout);
      await memberRef
          .set({'name': _name, 'online': true, 'slot': _slot})
          .timeout(_timeout);

      final workspace = await _db
          .ref('$base/workspace')
          .get()
          .timeout(_timeout);
      if (_memberRef != memberRef) return;
      _sequencer.applyWorkspace(workspace.value);
    } catch (e) {
      debugPrint('reconnect failed: $e');
    }
  }

  bool isStale(RoomMember member) {
    final now = _clock?.serverNowMicros;
    if (now == null || member.offlineAt == null) return false;
    if (member.uid == _uid || member.online) return false;

    return now ~/ 1000 - member.offlineAt! > _graceMs;
  }

  void _evictStale() {
    final base = _base;
    if (base == null) return;
    for (final member in _members) {
      if (isStale(member)) _evict(base, member);
    }
  }

  Future<void> _evict(String base, RoomMember member) async {
    final serverNow = _clock?.serverNowMicros;
    if (serverNow == null) return;
    final cutoff = serverNow ~/ 1000 - _graceMs;

    try {
      final gone = await _db
          .ref('$base/members/${member.uid}')
          .runTransaction((value) {
            if (value == null) return Transaction.success(null);
            if (value is! Map || value['online'] != false) {
              return Transaction.abort();
            }
            final offlineAt = value['offlineAt'];
            if (offlineAt is! int || offlineAt > cutoff) {
              return Transaction.abort();
            }
            return Transaction.success(null);
          })
          .timeout(_timeout);
      if (!gone.committed) return;

      final freed = await _db
          .ref('$base/slots/${member.slot}')
          .runTransaction((value) {
            if (value == null || value == member.uid) {
              return Transaction.success(null);
            }
            return Transaction.abort();
          })
          .timeout(_timeout);
      if (!freed.committed) return;

      await _db
          .ref('$base/workspace/layers/l${member.slot}')
          .remove()
          .timeout(_timeout);
    } catch (e) {
      debugPrint('evict failed: $e');
    }
  }

  Future<void> clearLayer(String base, int slot) async {
    await _db.ref('$base/workspace/layers/l$slot').remove().timeout(_timeout);
  }

  void freeSlot(String base, int? slot) {
    if (slot != null) {
      _db.ref('$base/slots/$slot').remove();
    }
  }

  void _write(Map<String, Object?> changes) {
    if (!_connection.online) return;
    _db.ref('$_base/workspace').update(changes);
  }
}
