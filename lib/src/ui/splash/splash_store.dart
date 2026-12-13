import 'package:flutter/cupertino.dart';

class SplashStore extends ChangeNotifier {
  SplashStoreState _state = SplashStoreState.initial();

  SplashStoreState get state => _state;

  set state(SplashStoreState value) {
    _state = value;
    notifyListeners();
  }
}

sealed class SplashStoreState {
  const SplashStoreState();

  factory SplashStoreState.initial() = SplashStoreInitialState;

  factory SplashStoreState.loading() = SplashStoreLoadingState;
}

class SplashStoreInitialState extends SplashStoreState {
  const SplashStoreInitialState();
}

class SplashStoreLoadingState extends SplashStoreState {
  const SplashStoreLoadingState();
}
