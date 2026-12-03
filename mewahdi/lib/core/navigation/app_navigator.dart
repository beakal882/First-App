import 'package:flutter/material.dart';

/// Single global navigator key shared across the app.
/// Import this wherever you need to navigate outside of a BuildContext.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
