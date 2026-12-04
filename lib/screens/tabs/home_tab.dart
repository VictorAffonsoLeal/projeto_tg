import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:projeto_tg/services/auth_service.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:telephony/telephony.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:projeto_tg/utils/tutorial_utils.dart';
import 'package:volume_controller/volume_controller.dart';

import 'package:shared_preferences/shared_preferences.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Timer? _alertTimer;
  int _secondsRemaining = 10;
  bool _isAlertActive = false;
  bool _isFakeCanceled = false;
  final Telephony telephony = Telephony.instance;
  
  // Player de Áudio e Controle de Volume
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isSirenPlaying = false;
  double _previousVolume = 0.5; // Guarda o volume original do usuário

  void _startSirenInternal() async {
    if (_isSirenPlaying) return;
    
    try {
      // Força a UI do sistema para não aparecer e não travar a tela
      VolumeController.instance.showSystemUI = false;
      // Pega o volume atual do celular antes de mudar
      _previousVolume = await VolumeController.instance.getVolume();
      // Força o volume do celular (Mídia) para 100% (1.0)
      VolumeController.instance.setVolume(1.0);
    } catch (e) {
      debugPrint("Erro no volume controller: $e");
    }

    // Toca um áudio de sirene contínuo via web sem precisar de arquivo local baixado
    await _audioPlayer.play(UrlSource('https://actions.google.com/sounds/v1/alarms/spaceship_alarm.ogg'));
    await _audioPlayer.setReleaseMode(ReleaseMode.loop);
    setState(() => _isSirenPlaying = true);
  }

  void _toggleSiren() async {
    if (_isSirenPlaying) {
      _showSirenPasscodeDialog();
    } else {
      _startSirenInternal();
    }
  }

  Future<void> _showSirenPasscodeDialog() async {
    final prefs = await SharedPreferences.getInstance();
    final String savedPasscode = prefs.getString('disguise_passcode') ?? '999';
    final TextEditingController passController = TextEditingController();
    bool hasError = false;

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false, // Força a digitar a senha
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: Colors.white,
              title: const Row(
                children: [
                  Icon(Icons.lock_outline, color: Color(0xFF0F172A)),
                  SizedBox(width: 10),
                  Text('Desativar Sirene', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Digite a sua senha de 3 dígitos (Disfarce) para parar o alarme:', style: TextStyle(color: Color(0xFF475569))),
                  const SizedBox(height: 20),
                  TextField(
                    controller: passController,
                    keyboardType: TextInputType.number,
                    maxLength: 3,
                    obscureText: true,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, letterSpacing: 10, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      errorText: hasError ? 'Senha Incorreta!' : null,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context), // Deixa continuar tocando
                  child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC3545),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    if (passController.text == savedPasscode || passController.text == '999') {
                      await _audioPlayer.stop();
                      try {
                        VolumeController.instance.setVolume(_previousVolume);
                      } catch (e) {
                         // Fallback caso dê erro de API no volume anterior
                      }
                      if (mounted) {
                        setState(() => _isSirenPlaying = false);
                        Navigator.pop(context);
                      }
                    } else {
                      setDialogState(() {
                        hasError = true;
                        passController.clear();
                      });
                    }
                  },
                  child: const Text('Parar Sirene'),
                ),
              ],
            );
          }
        );
      }
    );
  }

  void _startPanicAlert(AuthService authService) {
    if (_isAlertActive) return;

    setState(() {
      _isAlertActive = true;
      _isFakeCanceled = false;
      _secondsRemaining = 10;
    });

    _showPanicModal(authService);

    _alertTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_secondsRemaining > 0) {
          _secondsRemaining--;
        } else {
          timer.cancel();
          _sendEmergencyAlert(authService);
          _stopAlert();
          // Fecha o modal automaticamente se ele estiver aberto
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          }
        }
      });
    });
  }

  void _stopAlert() async {
    _alertTimer?.cancel();
    if (_isSirenPlaying) {
      await _audioPlayer.stop();
    }
    setState(() {
      _isAlertActive = false;
      _isFakeCanceled = false;
      _secondsRemaining = 10;
      _isSirenPlaying = false;
    });

    // Registra o evento de Cancelamento Real no Firebase
    final user = Provider.of<AuthService>(context, listen: false).currentUser;
    if (user != null) {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final userName = userDoc.data()?['name'] ?? user.displayName ?? 'Cidadão';
      await FirebaseFirestore.instance.collection('alerts_history').add({
        'userId': user.uid,
        'userName': userName,
        'type': 'Cancelamento Real',
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _sendEmergencyEmail(List<String> emails, String message) async {
    const String googleScriptUrl = 'https://script.google.com/macros/s/AKfycbyVtcp3VAr_AoNTM2AlNiHzI_lvOrRKAhG3smOUXpPlyBJTNDtETkF6568f9b0TvnPB/exec';

    try {
      // O Google Apps Script retorna um redirecionamento (302) após um POST.
      // O http do Flutter tenta seguir o redirecionamento automaticamente.
      // Mudamos o envio para enviar como form-urlencoded, que o Apps Script aceita melhor sem dar 403.
      var request = http.Request('POST', Uri.parse(googleScriptUrl));
      
      // Enviando os dados exatamente como um formulário web
      request.bodyFields = {
        'emails': emails.join(','),
        'mensagem': message,
      };

      http.StreamedResponse response = await request.send();

      // Se a resposta inicial for 200, 302, ou 303, o envio foi acatado pelo Google
      if (response.statusCode == 200 || response.statusCode == 302 || response.statusCode == 303) {
        debugPrint("E-mails enviados com sucesso via Google Script! Status: ${response.statusCode}");
      } else {
        debugPrint("Erro ao enviar e-mail: ${response.statusCode}");
        final respStr = await response.stream.bytesToString();
        debugPrint("Detalhes do erro: $respStr");
      }
    } catch (e) {
      debugPrint("Erro crítico no envio de e-mail: $e");
    }
  }

  Future<void> _sendCloudSms(String toPhone, String message) async {
    // Configurações do serviço de SMS (Nuvem)
    // Atualmente configurado para API Genérica. Será substituído por Zenvia/Vonage futuramente.
    // ... Código da API será inserido aqui ...
    debugPrint("Serviço de SMS em nuvem aguardando configuração de provedor para o número: $toPhone");
    
    // Simulando o tempo de resposta da API para a interface
    await Future.delayed(const Duration(milliseconds: 500));
  }

  Future<String> _getLocationLink() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return " (Localização desativada)";

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return " (Localização negada)";
      }
      
      if (permission == LocationPermission.deniedForever) {
        return " (Localização permanentemente negada)";
      } 

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high, timeLimit: const Duration(seconds: 5));
      
      // Monta o link do Google Maps com as coordenadas
      return "\nLocalização: https://maps.google.com/?q=${position.latitude},${position.longitude}";
    } catch (e) {
      debugPrint("Erro ao obter localização: $e");
      return " (Não foi possível obter a localização)";
    }
  }

  Future<void> _sendEmergencyAlert(AuthService authService) async {
    try {
      debugPrint("--- INICIANDO ENVIO DE ALERTA ---");
      final userDoc = await authService.userDataStream.first;
      if (!userDoc.exists) return;

      final userData = userDoc.data() as Map<String, dynamic>;
      final List<dynamic> contacts = userData['contacts'] ?? [];
      final String userName = userData['name'] ?? 'Alguém';
      final String preferredMethod = userData['preferredMethod'] ?? 'WhatsApp';

      if (contacts.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(child: Text('Nenhum contato de emergência cadastrado!', style: TextStyle(fontWeight: FontWeight.w600))),
                ],
              ),
              backgroundColor: const Color(0xFFF59E0B), // Laranja/Warning
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
        return;
      }

      // Tenta pegar a localização atual
      String locationSuffix = await _getLocationLink();
      final String baseMessageText = "ALERTA DE PÂNICO! $userName está em perigo e solicitou ajuda emergencial.";

      // Cria a URL do Google Maps limpa para salvar no Firebase
      String mapsLink = '';
      if (locationSuffix.contains('https://maps.google.com')) {
          final regex = RegExp(r'q=([^&]*)');
          final match = regex.firstMatch(locationSuffix);
          if (match != null) {
              mapsLink = "https://maps.google.com/?q=${match.group(1)}";
          }
      }

      if (preferredMethod == 'SMS') {
        // MÉTODO SILENCIOSO: Envia via Telephony para todos os contatos
        debugPrint("Iniciando disparos silenciosos locais para ${contacts.length} contatos");
        
        // Registra o envio no histórico
        await FirebaseFirestore.instance.collection('alerts_history').add({
          'userId': userDoc.id,
          'userName': userName,
          'type': 'Alerta Emitido',
          'method': 'SMS Nativo',
          'timestamp': FieldValue.serverTimestamp(),
          'locationLink': mapsLink,
        });

        if (await Permission.sms.request().isGranted) {
          for (var contact in contacts) {
            String phone = contact['phone'] ?? '';
            if (phone.isNotEmpty) {
              phone = phone.replaceAll(RegExp(r'\D'), '');
              // Garante que o número sempre tenha o código do país (+55) para envio local ou internacional
              if (!phone.startsWith('55')) phone = '55$phone';
              if (!phone.startsWith('+')) phone = '+$phone';
              
              String messageWithLocation = "ALERTA! ${contact['name'] ?? 'Contato'}, $userName precisa de ajuda.$locationSuffix";
              
              try {
                // A biblioteca telephony gerencia o PendingIntent internamente de forma compatível
                await telephony.sendSms(
                  to: phone,
                  message: messageWithLocation,
                );
                debugPrint("Comando SMS Local disparado para: $phone");
              } catch (e) {
                debugPrint("Erro no envio local para $phone: $e");
              }
              // Atraso super longo para evitar bloqueio anti-spam (Flood Control) do Android
              await Future.delayed(const Duration(seconds: 5));
            }
          }
        } else {
           debugPrint("Sem permissão para SMS silencioso.");
        }
      } else if (preferredMethod == 'CloudSMS') {
        // MÉTODO NUVEM: Envia silenciosamente via API de SMS
        debugPrint("Iniciando disparos via nuvem (SMS) para ${contacts.length} contatos");
        
        // Registra o envio no histórico
        await FirebaseFirestore.instance.collection('alerts_history').add({
          'userId': userDoc.id,
          'userName': userName,
          'type': 'Alerta Emitido',
          'method': 'CloudSMS',
          'timestamp': FieldValue.serverTimestamp(),
          'locationLink': mapsLink,
        });

        for (var contact in contacts) {
          String phone = contact['phone'] ?? '';
          if (phone.isNotEmpty) {
            phone = phone.replaceAll(RegExp(r'\D'), '');
            if (!phone.startsWith('55')) phone = '55$phone';
            // Garante o + no início do número para o método de nuvem
            if (!phone.startsWith('+')) phone = '+$phone';
            
            // Adiciona o nome do contato para randomizar levemente e anexa o GPS
            String messageWithLocation = "ALERTA! ${contact['name'] ?? 'Contato'}, $userName precisa de ajuda.$locationSuffix";
            
            debugPrint("Tentando Nuvem (CloudSMS) para: $phone");
            await _sendCloudSms(phone, messageWithLocation);
            
            // Delay de segurança entre envios
            await Future.delayed(const Duration(seconds: 3));
          }
        }
      } else if (preferredMethod == 'Email') {
        // MÉTODO E-MAIL: Envia silenciosamente via Google Apps Script
        debugPrint("Iniciando disparos via E-mail para ${contacts.length} contatos");
        
        // Registra o envio no histórico
        await FirebaseFirestore.instance.collection('alerts_history').add({
          'userId': userDoc.id,
          'userName': userName,
          'type': 'Alerta Emitido',
          'method': 'E-mail',
          'timestamp': FieldValue.serverTimestamp(),
          'locationLink': mapsLink,
        });

        List<String> validEmails = [];
        
        for (var contact in contacts) {
          String email = contact['email'] ?? '';
          if (email.isNotEmpty && email.contains('@')) {
            validEmails.add(email);
          }
        }

        if (validEmails.isNotEmpty) {
          String messageWithLocation = "ALERTA DE EMERGÊNCIA!\n\n$userName está em perigo e acionou o botão de pânico.\n$locationSuffix";
          await _sendEmergencyEmail(validEmails, messageWithLocation);
        } else {
          debugPrint("Nenhum e-mail válido encontrado nos contatos.");
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.white),
                    SizedBox(width: 12),
                    Expanded(child: Text('Nenhum e-mail válido encontrado nos contatos!', style: TextStyle(fontWeight: FontWeight.w600))),
                  ],
                ),
                backgroundColor: const Color(0xFFF59E0B),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          }
        }
      } else {
        // MÉTODOS VISUAIS: Abre apenas para o 1º contato (WhatsApp ou RCS)
        final firstContact = contacts.first as Map<String, dynamic>;
        String phone = firstContact['phone'] ?? '';

        // Registra o envio no histórico
        await FirebaseFirestore.instance.collection('alerts_history').add({
          'userId': userDoc.id,
          'userName': userName,
          'type': 'Alerta Emitido',
          'method': preferredMethod,
          'timestamp': FieldValue.serverTimestamp(),
          'locationLink': mapsLink,
        });
        
        if (phone.isNotEmpty) {
          phone = phone.replaceAll(RegExp(r'\D'), '');
          if (!phone.startsWith('55')) phone = '55$phone';
          // Para o WhatsApp e RCS, o + na frente ajuda a forçar o formato internacional
          if (!phone.startsWith('+')) phone = '+$phone';

          String messageWithLocation = "$baseMessageText$locationSuffix";

          Uri? launchUri;
          if (preferredMethod == 'WhatsApp') {
            // O WhatsApp web/link geralmente aceita sem o +, mas com o + é mais seguro internacionalmente
            debugPrint("Abrindo WhatsApp para o 1º contato: $phone");
            launchUri = Uri.parse("https://wa.me/$phone?text=${Uri.encodeComponent(messageWithLocation)}");
          } else {
            // O aplicativo de mensagens padrão lida muito bem com o +55
            debugPrint("Abrindo app de Mensagens (SMS/RCS) para o 1º contato: $phone");
            launchUri = Uri.parse("sms:$phone?body=${Uri.encodeComponent(messageWithLocation)}");
          }

          if (await canLaunchUrl(launchUri)) {
            await launchUrl(
              launchUri, 
              mode: preferredMethod == 'WhatsApp' 
                  ? LaunchMode.externalApplication 
                  : LaunchMode.platformDefault
            );
          }
        }
      }

      if (mounted) {
        if (preferredMethod == 'WhatsApp' || preferredMethod == 'RCS') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(child: Text('Interface de Socorro Aberta!', style: TextStyle(fontWeight: FontWeight.bold))),
                ],
              ),
              backgroundColor: const Color(0xFFDC3545),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }

      // Verifica se o usuário habilitou a sirene automática nas configurações
      final prefs = await SharedPreferences.getInstance();
      final bool autoSiren = prefs.getBool('auto_siren_active') ?? false;
      
      // Toca a sirene APENAS SE o alerta não foi um "falso cancelamento" (que deve ser furtivo)
      if (autoSiren && mounted && !_isFakeCanceled) {
        _startSirenInternal();
      }

    } catch (e) {
      debugPrint("ERRO AO DISPARAR ALERTA: $e");
    }
  }

  void _showPanicModal(AuthService authService) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Timer.periodic(const Duration(milliseconds: 500), (t) {
              if (context.mounted) setModalState(() {});
              if (!_isAlertActive) t.cancel();
            });

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              backgroundColor: Colors.white,
              title: const Column(
                children: [
                  Icon(Icons.warning_rounded, color: Color(0xFFDC3545), size: 48),
                  SizedBox(height: 12),
                  Text(
                    'ALERTA ATIVADO',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF0F172A), 
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Sinal de emergência será disparado em:',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$_secondsRemaining',
                      style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold, color: Color(0xFFDC3545)),
                    ),
                  ),
                ],
              ),
              actionsAlignment: MainAxisAlignment.center,
              actions: [
                GestureDetector(
                  onTap: () async {
                    setState(() {
                      _isFakeCanceled = true;
                    });
                    Navigator.pop(context);
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Row(
                          children: [
                            Icon(Icons.check_circle_outline, color: Colors.white),
                            SizedBox(width: 12),
                            Expanded(child: Text('Alerta cancelado...', style: TextStyle(fontWeight: FontWeight.w500))),
                          ],
                        ),
                        backgroundColor: const Color(0xFF0F172A),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        duration: const Duration(seconds: 2),
                      ),
                    );

                    // Registra o evento de Falso Cancelar no Firebase
                    final user = Provider.of<AuthService>(context, listen: false).currentUser;
                    if (user != null) {
                      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                      final userName = userDoc.data()?['name'] ?? user.displayName ?? 'Cidadão';
                      await FirebaseFirestore.instance.collection('alerts_history').add({
                        'userId': user.uid,
                        'userName': userName,
                        'type': 'Falso Cancelar',
                        'timestamp': FieldValue.serverTimestamp(),
                      });
                    }
                  },
                  onLongPress: () {
                    _stopAlert();
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Row(
                          children: [
                            Icon(Icons.verified_user, color: Colors.white),
                            SizedBox(width: 12),
                            Expanded(child: Text('ALERTA INTERROMPIDO COM SUCESSO', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5))),
                          ],
                        ),
                        backgroundColor: const Color(0xFF10B981), // Verde Sucesso Moderno
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFCBD5E1), width: 2),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'CANCELAR',
                      style: TextStyle(color: Color(0xFF475569), fontWeight: FontWeight.bold, letterSpacing: 1),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _alertTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Central de Alerta'),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => TutorialUtils.showAppTutorial(context),
            tooltip: 'Como funciona?',
          ),
        ],
      ),
      backgroundColor: const Color(0xFFF0F4F8),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.security, size: 64, color: Color(0xFF94A3B8)),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'EM CASO DE EMERGÊNCIA, TOQUE NO BOTÃO ABAIXO PARA PEDIR AJUDA',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14, 
                  fontWeight: FontWeight.w600, 
                  color: Color(0xFF475569),
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 50),
            GestureDetector(
              onTap: () => _startPanicAlert(authService),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: (_isAlertActive && !_isFakeCanceled) ? 260 : 250,
                height: (_isAlertActive && !_isFakeCanceled) ? 260 : 250,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFDC3545),
                      const Color(0xFFB02A37).withOpacity(0.9),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFDC3545).withOpacity(0.4),
                      spreadRadius: (_isAlertActive && !_isFakeCanceled) ? 20 : 8,
                      blurRadius: (_isAlertActive && !_isFakeCanceled) ? 40 : 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        (_isAlertActive && !_isFakeCanceled) ? Icons.warning_amber_rounded : Icons.touch_app,
                        color: Colors.white.withOpacity(0.9),
                        size: 48,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        (_isAlertActive && !_isFakeCanceled) ? '$_secondsRemaining' : 'S O S',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: (_isAlertActive && !_isFakeCanceled) ? 64 : 48,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 60),
            const Text(
              'Sua localização será enviada.',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton(
        onPressed: _toggleSiren,
        backgroundColor: _isSirenPlaying ? Colors.amber : const Color(0xFFE2E8F0),
        foregroundColor: _isSirenPlaying ? Colors.black : const Color(0xFF475569),
        elevation: _isSirenPlaying ? 6 : 2,
        tooltip: 'Atrair Atenção (Sirene)',
        child: Icon(_isSirenPlaying ? Icons.volume_off : Icons.campaign),
      ),
    );
  }
}
