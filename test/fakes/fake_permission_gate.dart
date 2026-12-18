import 'package:blue_chat/platform/permission_gate.dart';

/// [PermissionGate] with a scripted answer.
class FakePermissionGate implements PermissionGate {
  FakePermissionGate({this.granted = true, this.grantOnRequest = true});

  bool granted;
  bool grantOnRequest;
  int requests = 0;

  @override
  Future<bool> isGranted() async => granted;

  @override
  Future<bool> request() async {
    requests++;
    granted = grantOnRequest;
    return granted;
  }
}
