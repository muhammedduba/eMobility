import 'dart:async';

import 'package:scooter_app/presentation/common/state_renderer/state_renderer_implementer.dart';

abstract class BaseViewModle extends BaseViewModleInputs
    with BaseViewModleOutputs {
  final StreamController _inputStreamController =
      StreamController<FlowState>.broadcast();
  @override
  Sink get inputtState => _inputStreamController.sink;
  @override
  // TODO: implement outputState
  Stream<FlowState> get outputState =>
      _inputStreamController.stream.map((flowState) => flowState);

  @override
  void dispose() {
    _inputStreamController.close();
  }
}

abstract class BaseViewModleInputs {
  void start();
  void dispose();
  Sink get inputtState;
}

abstract class BaseViewModleOutputs {
  Stream<FlowState> get outputState;
}
