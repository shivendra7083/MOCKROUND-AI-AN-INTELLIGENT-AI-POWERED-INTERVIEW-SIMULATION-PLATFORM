// Conditional export for voice service based on platform
export 'voice_service_stub.dart'
    if (dart.library.html) 'voice_service_web.dart';
