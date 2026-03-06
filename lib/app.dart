import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'di/service_locator.dart';
import 'presentation/blocs/monitor/monitor_bloc.dart';
import 'presentation/blocs/scanner/scanner_bloc.dart';
import 'presentation/pages/home_page.dart';
import 'presentation/theme/app_theme.dart';

class NetPulseApp extends StatelessWidget {
  const NetPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // BLoC instances live for the entire app lifetime.
        BlocProvider<ScannerBloc>(create: (_) => sl<ScannerBloc>()),
        BlocProvider<MonitorBloc>(create: (_) => sl<MonitorBloc>()),
      ],
      child: MaterialApp(
        title: 'NetPulse',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const HomePage(),
      ),
    );
  }
}
