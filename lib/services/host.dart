import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

@visibleForTesting
bool? asAndroid;

bool get onAndroid => asAndroid ?? (!kIsWeb && Platform.isAndroid);

bool get onIOS => !kIsWeb && Platform.isIOS;

bool get onMobile => onAndroid || onIOS;
