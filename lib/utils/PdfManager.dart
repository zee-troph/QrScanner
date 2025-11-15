
class PdfManager {
  static final PdfManager _instance = PdfManager._internal();
  factory PdfManager() => _instance;
  PdfManager._internal();

  final Map<String, void Function(Map<String, dynamic>)> _handlers = {};

  void register(String fileId, void Function(Map<String, dynamic>) handler) {
    print("Pdf handler registered for $fileId");
    _handlers[fileId] = handler;
  }

  void unregister(String fileId) {
    _handlers.remove(fileId);
  }

  void handleMessage(Map<String, dynamic> msg) {
    final fileId = msg['file_id'];
    print("Got data... potential $fileId");
    if (fileId != null && _handlers.containsKey(fileId)) {
      print("Got data for fileId: $fileId");
      _handlers[fileId]!(msg);
    }
  }
}
