import 'dart:async';

/// Broadcast stream that emits the current value on every new subscription
/// before later updates. Delivery happens inside [watch]'s listen call, and
/// the listener is registered before that snapshot, so an update cannot fall
/// between subscription and the current value.
class ValueStream<T> {
  ValueStream(this._value);

  T _value;
  final List<_ValueSubscription<T>> _listeners = <_ValueSubscription<T>>[];
  var _closed = false;

  T get value => _value;

  set value(T next) {
    _value = next;
    if (_closed) {
      return;
    }
    final listeners = List<_ValueSubscription<T>>.of(_listeners);
    for (final listener in listeners) {
      listener._emit(next);
    }
  }

  Stream<T> watch() => _ValueWatch<T>(this);

  void close() {
    if (_closed) {
      return;
    }
    _closed = true;
    final listeners = List<_ValueSubscription<T>>.of(_listeners);
    for (final listener in listeners) {
      listener._done();
    }
    _listeners.clear();
  }
}

class _ValueWatch<T> extends Stream<T> {
  _ValueWatch(this._source);

  final ValueStream<T> _source;

  @override
  bool get isBroadcast => true;

  @override
  StreamSubscription<T> listen(
    void Function(T event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final subscription = _ValueSubscription<T>(
      _source,
      onData,
      onError,
      onDone,
      cancelOnError ?? false,
    );
    _source._listeners.add(subscription);
    subscription._emit(_source._value);
    return subscription;
  }
}

class _ValueSubscription<T> implements StreamSubscription<T> {
  _ValueSubscription(
    this._source,
    this._onData,
    this._onError,
    this._onDone,
    this._cancelOnError,
  );

  final ValueStream<T> _source;
  void Function(T event)? _onData;
  Function? _onError;
  void Function()? _onDone;
  final bool _cancelOnError;
  var _paused = false;
  var _canceled = false;

  void _emit(T event) {
    if (_canceled || _paused) {
      return;
    }
    _onData?.call(event);
  }

  void _done() {
    if (_canceled) {
      return;
    }
    _canceled = true;
    _onDone?.call();
  }

  @override
  Future<void> cancel() {
    if (!_canceled) {
      _canceled = true;
      _source._listeners.remove(this);
    }
    return Future<void>.value();
  }

  @override
  void onData(void Function(T data)? handleData) {
    _onData = handleData;
  }

  @override
  void onError(Function? handleError) {
    _onError = handleError;
  }

  @override
  void onDone(void Function()? handleDone) {
    _onDone = handleDone;
  }

  @override
  void pause([Future<void>? resumeSignal]) {
    _paused = true;
    resumeSignal?.whenComplete(resume);
  }

  @override
  void resume() {
    _paused = false;
  }

  @override
  bool get isPaused => _paused;

  @override
  Future<E> asFuture<E>([E? futureValue]) {
    final result = Completer<E>();
    final previousError = _onError;
    onDone(() {
      if (!result.isCompleted) {
        result.complete(futureValue);
      }
    });
    onError((Object error, StackTrace stackTrace) {
      if (!result.isCompleted) {
        result.completeError(error, stackTrace);
      }
      if (_cancelOnError) {
        cancel();
      }
      if (previousError != null) {
        Function.apply(previousError, [error, stackTrace]);
      }
    });
    return result.future;
  }
}
