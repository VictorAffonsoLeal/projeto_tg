import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:projeto_tg/services/auth_service.dart';
import 'package:projeto_tg/screens/tabs/home_tab.dart';
import 'package:projeto_tg/screens/tabs/contacts_tab.dart';
import 'package:projeto_tg/screens/tabs/profile_tab.dart';
import 'package:projeto_tg/utils/tutorial_utils.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    // Solicita as permissões e exibe a tela de boas-vindas/tutorial
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      Provider.of<AuthService>(context, listen: false).requestAppPermissions();

      final prefs = await SharedPreferences.getInstance();
      final bool hasSeenTutorial = prefs.getBool('has_seen_tutorial') ?? false;

      if (!hasSeenTutorial && mounted) {
        _showWelcomeDialog();
      }
    });
  }

  void _showWelcomeDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // Força o usuário a escolher uma opção
      builder: (context) {
        bool isChecked = false;
        
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: Colors.white,
              title: const Row(
                children: [
                  Icon(Icons.waving_hand, color: Color(0xFF3B82F6), size: 28),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Bem-vindo!',
                      style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF0F172A), fontSize: 22),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Você já sabe como o aplicativo funciona e como disparar os alertas de segurança em uma emergência?',
                      style: TextStyle(color: Color(0xFF475569), fontSize: 15, height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: CheckboxListTile(
                        value: isChecked,
                        activeColor: const Color(0xFF3B82F6),
                        onChanged: (val) {
                          setState(() {
                            isChecked = val ?? false;
                          });
                        },
                        title: const Text(
                          'Sim, já sei como funciona.',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4), 
                      ),
                    ),
                  ],
                ),
              ),
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actionsPadding: const EdgeInsets.only(left: 12, right: 12, bottom: 20, top: 10), 
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context); // Fecha esse dialog
                    TutorialUtils.showAppTutorial(context); // Abre o tutorial grande
                  },
                  child: const Text(
                    'Me leve ao tutorial',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF3B82F6), fontSize: 13), 
                  ),
                ),
                ElevatedButton(
                  onPressed: isChecked
                      ? () async {
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setBool('has_seen_tutorial', true);
                          if (context.mounted) Navigator.pop(context);
                        }
                      : null, // Desabilita o botão se não marcar a caixinha
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey[300],
                    disabledForegroundColor: Colors.grey[500],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Sim', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  final List<Widget> _tabs = [
    const HomeTab(),
    const ContactsTab(),
    const ProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    // Renderiza a tela normal do app
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _tabs,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        backgroundColor: Colors.white,
        elevation: 10,
        indicatorColor: const Color(0xFF3B82F6).withOpacity(0.2), // Fundo azul claro ao selecionar
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.shield_outlined, color: Color(0xFF64748B)),
            selectedIcon: Icon(Icons.shield, color: Color(0xFF3B82F6)),
            label: 'Alerta',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline, color: Color(0xFF64748B)),
            selectedIcon: Icon(Icons.people, color: Color(0xFF3B82F6)),
            label: 'Contatos',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline, color: Color(0xFF64748B)),
            selectedIcon: Icon(Icons.person, color: Color(0xFF3B82F6)),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
