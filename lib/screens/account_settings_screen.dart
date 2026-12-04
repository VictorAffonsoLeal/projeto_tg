import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:projeto_tg/services/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:projeto_tg/utils/tutorial_utils.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  bool _isDisguiseEnabled = false;
  String _disguisePasscode = '999';
  bool _autoSirenEnabled = false; // Novo estado da Sirene
  String _preferredMethod = 'WhatsApp'; // Default

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDisguiseEnabled = prefs.getBool('disguise_active') ?? false;
      _disguisePasscode = prefs.getString('disguise_passcode') ?? '999';
      _autoSirenEnabled = prefs.getBool('auto_siren_active') ?? false;
    });
  }

  Future<void> _toggleAutoSiren(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_siren_active', value);
    setState(() {
      _autoSirenEnabled = value;
    });
  }

  Future<void> _updatePasscode(String newPasscode) async {
    if (newPasscode.length != 3) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('disguise_passcode', newPasscode);
    setState(() {
      _disguisePasscode = newPasscode;
    });
  }

  void _showPasscodeDialog() {
    final controller = TextEditingController(text: _disguisePasscode);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Senha do Disfarce'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Escolha uma senha de 3 dígitos para usar na calculadora.'),
              const SizedBox(height: 15),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                maxLength: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Senha (3 dígitos)',
                ),
              ),
              const Text(
                'Nota: O código 999 sempre funcionará como emergência.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                if (controller.text.length == 3) {
                  _updatePasscode(controller.text);
                  Navigator.pop(context);
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleDisguiseSwitch(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    final bool dontShowAgain = prefs.getBool('dont_show_disguise_restart_warning') ?? false;

    if (dontShowAgain) {
      await _applyDisguise(value);
      return;
    }

    if (!mounted) return;

    bool localDontShowAgain = false;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final String nextIconName = value ? 'Calculadora' : 'Botão de Pânico';
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  Icon(
                    value ? Icons.visibility_off : Icons.visibility,
                    color: const Color(0xFF0F172A),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Reinicialização do App',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Para alterar o ícone e o nome para "$nextIconName", o sistema operacional Android precisa reiniciar o aplicativo.\n\nO app será fechado agora para atualizar a tela inicial.',
                    style: const TextStyle(fontSize: 14, color: Color(0xFF334155), height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      setDialogState(() {
                        localDontShowAgain = !localDontShowAgain;
                      });
                    },
                    child: Row(
                      children: [
                        Checkbox(
                          value: localDontShowAgain,
                          onChanged: (bool? checked) {
                            setDialogState(() {
                              localDontShowAgain = checked ?? false;
                            });
                          },
                        ),
                        const Expanded(
                          child: Text(
                            'Não mostrar este aviso novamente',
                            style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancelar', style: TextStyle(color: Color(0xFF64748B))),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Confirmar e Mudar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      if (localDontShowAgain) {
        await prefs.setBool('dont_show_disguise_restart_warning', true);
      }
      await _applyDisguise(value);
    }
  }

  Future<void> _applyDisguise(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('disguise_active', value);

    setState(() {
      _isDisguiseEnabled = value;
    });

    try {
      const platform = MethodChannel('com.nivl.tg/disguise');
      await platform.invokeMethod('changeIcon', {'disguise': value});
    } on PlatformException catch (e) {
      debugPrint("Erro ao trocar ícone: '${e.message}'.");
    }

    // Fecha a aplicação de forma graciosa pelo Flutter
    SystemChannels.platform.invokeMethod('SystemNavigator.pop');
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurações da Conta'),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: authService.userDataStream,
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data!.exists) {
            final data = snapshot.data!.data() as Map<String, dynamic>;
            _preferredMethod = data['preferredMethod'] ?? 'WhatsApp';
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Segurança e Aparência',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.menu_book, color: Color(0xFF3B82F6)),
                      title: const Text('Como o aplicativo funciona?'),
                      subtitle: const Text('Veja o tutorial de emergência e disfarce.'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => TutorialUtils.showAppTutorial(context),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('Modo Disfarce (Calculadora)'),
                      subtitle: const Text('Oculta o app e muda o ícone para uma calculadora.'),
                      secondary: const Icon(Icons.calculate_outlined),
                      value: _isDisguiseEnabled,
                      onChanged: _handleDisguiseSwitch,
                    ),
                    if (_isDisguiseEnabled) ...[
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Alterar Senha do Disfarce'),
                        subtitle: Text('Senha atual: $_disguisePasscode'),
                        leading: const Icon(Icons.password),
                        trailing: const Icon(Icons.edit, size: 20),
                        onTap: _showPasscodeDialog,
                      ),
                    ],
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('Disparo Automático da Sirene'),
                      subtitle: const Text('Toca o alarme no volume máximo assim que o SOS for enviado com sucesso.'),
                      secondary: const Icon(Icons.campaign, color: Color(0xFF6366F1)),
                      value: _autoSirenEnabled,
                      onChanged: _toggleAutoSiren,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              const Text(
                'Método de Alerta Preferencial',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    RadioListTile<String>(
                      title: const Text('WhatsApp'),
                      subtitle: const Text('Abre o WhatsApp com a mensagem pronta.'),
                      value: 'WhatsApp',
                      groupValue: _preferredMethod,
                      onChanged: (val) => authService.updatePreferredMethod(val!),
                    ),
                    const Divider(height: 1),
                    RadioListTile<String>(
                      title: const Text('Google Mensagens (RCS/SMS)'),
                      subtitle: const Text('Abre o app de mensagens com o texto pronto.'),
                      value: 'RCS',
                      groupValue: _preferredMethod,
                      onChanged: (val) => authService.updatePreferredMethod(val!),
                    ),
                    const Divider(height: 1),
                    RadioListTile<String>(
                      title: const Text('SMS Nativo (Silencioso - Experimental)'),
                      subtitle: const Text('Tenta enviar o SMS pelo seu chip, mas pode ser bloqueado pela operadora.'),
                      value: 'SMS',
                      groupValue: _preferredMethod,
                      onChanged: (val) => authService.updatePreferredMethod(val!),
                    ),
                    const Divider(height: 1),
                    RadioListTile<String>(
                      title: const Text('E-mail Silencioso (SOS)'),
                      subtitle: const Text('Dispara um e-mail oculto para os contatos (Requer internet).'),
                      value: 'Email',
                      groupValue: _preferredMethod,
                      onChanged: (val) => authService.updatePreferredMethod(val!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'Atenção: Ao ativar o disfarce, o ícone e o nome do aplicativo mudarão na tela inicial do seu celular.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ],
          );
        }
      ),
    );
  }
}
