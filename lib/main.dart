import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'data/store.dart';
import 'services/prayer_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PrayerEngine.ensureTimezones();
  ErrorWidget.builder = wateeraErrorWidget;

  try {
    await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
    ]);
  } on Object {
    // على الويب و بعض الأجهزة مش مدعومة — مش مشكلة.
  }

  AppStore store;
  try {
    store = await PrefsStore.open();
  } on Object {
    // التخزين مش متاح: التطبيق بيشتغل في الذاكرة لحد ما يقفل.
    store = MemoryStore();
  }

  runApp(WateeraApp(store: store));
}
