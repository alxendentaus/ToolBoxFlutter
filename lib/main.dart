import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:provider/provider.dart';

import 'screens/countdown_list_screen.dart';
import 'screens/file_manager_screen.dart';
import 'services/countdown_store.dart';
import 'services/file_store.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 本地通知
  await NotificationService.instance.init();

  // Widget 数据桥接：用与主 App 相同的 App Group
  await HomeWidget.setAppGroupId('group.com.example.toolbox');

  runApp(const ToolBoxApp());
}

class ToolBoxApp extends StatelessWidget {
  const ToolBoxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CountdownStore()..load()),
        ChangeNotifierProvider(create: (_) => FileStore()..init()),
      ],
      child: MaterialApp(
        title: '工具箱',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5B84FF)),
          appBarTheme: const AppBarTheme(centerTitle: true),
        ),
        home: const HomeShell(),
      ),
    );
  }
}

/// 底部导航壳
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _pages = const [
    CountdownListScreen(),
    FileManagerScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.timer), label: '倒计时'),
          NavigationDestination(icon: Icon(Icons.folder), label: '文件'),
        ],
      ),
    );
  }
}
