import 'package:flutter/material.dart';

/// Uygulama genelinde açık/koyu/sistem tema değişimini bildirir.
final ValueNotifier<ThemeMode> temaNotifier = ValueNotifier(ThemeMode.system);
